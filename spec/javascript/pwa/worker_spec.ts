import { describe, expect, it, vi } from "vitest";
import { setUpWorker, type WorkerConfig } from "javascript/pwa/worker";
import { FakeCacheStorage } from "support/fake_caches";

const config: WorkerConfig = {
  assetPaths: ["/assets/application-abc.js", "/assets/offline-abc.html"],
  offlinePath: "/assets/offline-abc.html",
  precachePaths: ["/assets/application-abc.js"],
};

function url(path: string): string {
  return new URL(path, location.href).href;
}

function stubBrowser(): {
  cacheStorage: FakeCacheStorage;
  fetchMock: ReturnType<typeof vi.fn<typeof fetch>>;
  scope: EventTarget;
} {
  const cacheStorage = new FakeCacheStorage();
  const fetchMock = vi.fn<typeof fetch>(async (input) => {
    return Promise.resolve(new Response(`network ${new Request(input).url}`));
  });
  const scope = new EventTarget();

  vi.stubGlobal("caches", cacheStorage);
  vi.stubGlobal("fetch", fetchMock);
  setUpWorker(scope, config);

  return { cacheStorage, fetchMock, scope };
}

async function dispatchExtendable(
  scope: EventTarget,
  type: string,
): Promise<void> {
  const promises: Promise<unknown>[] = [];
  const event = Object.assign(new Event(type), {
    waitUntil: (promise: Promise<unknown>): void => {
      promises.push(promise);
    },
  });

  scope.dispatchEvent(event);
  await Promise.all(promises);
}

function dispatchFetch(
  scope: EventTarget,
  request: Request,
): Promise<Response> | undefined {
  let response: Promise<Response> | undefined;
  const event = Object.assign(new Event("fetch"), {
    request,
    respondWith: (value: Promise<Response>): void => {
      response = value;
    },
  });

  scope.dispatchEvent(event);

  return response;
}

async function fetchText(
  scope: EventTarget,
  request: Request,
): Promise<string> {
  const response = await dispatchFetch(scope, request);

  if (!response) {
    throw new Error("fetch was not handled");
  }

  return response.text();
}

function navigation(path: string): Request {
  const request = new Request(url(path));

  Object.defineProperty(request, "mode", { value: "navigate" });

  return request;
}

async function cachedText(
  cacheStorage: FakeCacheStorage,
  path: string,
): Promise<string | undefined> {
  const cache = await cacheStorage.open("assets");

  return cache.entries.get(url(path))?.text();
}

const assetPath = "/assets/application-abc.js";

describe("install", () => {
  it("caches the offline page and the precache paths", async () => {
    const { cacheStorage, scope } = stubBrowser();

    await dispatchExtendable(scope, "install");

    await expect(cachedText(cacheStorage, "/assets/offline-abc.html"))
      .resolves.toBe(`network ${url("/assets/offline-abc.html")}`);
    await expect(cachedText(cacheStorage, assetPath))
      .resolves.toBe(`network ${url(assetPath)}`);
  });
});

describe("activate", () => {
  it("removes cached assets that are no longer current", async () => {
    const { cacheStorage, scope } = stubBrowser();
    const cache = await cacheStorage.open("assets");

    cache.entries.set(url("/assets/application-old.js"), new Response("old"));
    cache.entries.set(url(assetPath), new Response("new"));

    await dispatchExtendable(scope, "activate");

    expect([...cache.entries.keys()]).toStrictEqual([url(assetPath)]);
  });
});

describe("fetching a current asset", () => {
  it("returns the cached copy when there is one", async () => {
    const { cacheStorage, fetchMock, scope } = stubBrowser();
    const cache = await cacheStorage.open("assets");

    cache.entries.set(url(assetPath), new Response("cached"));

    await expect(fetchText(scope, new Request(url(assetPath))))
      .resolves.toBe("cached");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("fetches and caches the asset when it is not cached", async () => {
    const { cacheStorage, scope } = stubBrowser();

    await expect(fetchText(scope, new Request(url(assetPath))))
      .resolves.toBe(`network ${url(assetPath)}`);
    await expect(cachedText(cacheStorage, assetPath))
      .resolves.toBe(`network ${url(assetPath)}`);
  });

  it("does not cache a failed response", async () => {
    const { cacheStorage, fetchMock, scope } = stubBrowser();

    fetchMock.mockResolvedValue(new Response("missing", { status: 404 }));

    await expect(fetchText(scope, new Request(url(assetPath))))
      .resolves.toBe("missing");
    await expect(cachedText(cacheStorage, assetPath)).resolves.toBeUndefined();
  });
});

describe("fetching other requests", () => {
  it("does not handle assets that are not current", () => {
    const { scope } = stubBrowser();
    const request = new Request(url("/assets/application-old.js"));

    expect(dispatchFetch(scope, request)).toBeUndefined();
  });

  it("does not handle non-GET requests for assets", () => {
    const { scope } = stubBrowser();
    const request = new Request(url(assetPath), { method: "POST" });

    expect(dispatchFetch(scope, request)).toBeUndefined();
  });
});

describe("fetching a page", () => {
  it("returns the network response", async () => {
    const { scope } = stubBrowser();

    await expect(fetchText(scope, navigation("/account")))
      .resolves.toBe(`network ${url("/account")}`);
  });

  it("returns the offline page when the network fails", async () => {
    const { fetchMock, scope } = stubBrowser();

    await dispatchExtendable(scope, "install");
    fetchMock.mockRejectedValue(new TypeError("Failed to fetch"));

    await expect(fetchText(scope, navigation("/account")))
      .resolves.toBe(`network ${url("/assets/offline-abc.html")}`);
  });

  it("rethrows the error when the offline page is not cached", async () => {
    const { fetchMock, scope } = stubBrowser();

    fetchMock.mockRejectedValue(new TypeError("Failed to fetch"));

    await expect(fetchText(scope, navigation("/account")))
      .rejects.toThrow("Failed to fetch");
  });
});

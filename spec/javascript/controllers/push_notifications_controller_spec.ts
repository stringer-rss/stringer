import { bootStimulus, getController } from "support/stimulus";
import { describe, expect, it, vi } from "vitest";
import { ensure } from "helpers/ensure";
import PushNotificationsController
  from "controllers/push_notifications_controller";

const endpoint = "https://push.example.com/abc";
const keys = { auth: "a", p256dh: "p" };

function fakeSubscription(): {
  endpoint: string;
  toJSON: () => object;
  unsubscribe: ReturnType<typeof vi.fn<() => Promise<boolean>>>;
} {
  return {
    endpoint,
    toJSON: (): object => {
      return { endpoint, expirationTime: null, keys };
    },
    unsubscribe: vi.fn<() => Promise<boolean>>(),
  };
}

interface Browser {
  fetchMock: ReturnType<typeof vi.fn<typeof fetch>>;
  pushManager: {
    getSubscription: ReturnType<typeof vi.fn<() => Promise<object | null>>>;
    subscribe: ReturnType<typeof vi.fn<(options: object) => Promise<object>>>;
  };
  requestPermission: ReturnType<typeof vi.fn<() => Promise<string>>>;
  subscription: ReturnType<typeof fakeSubscription>;
}

function fakePushManager(
  subscription: ReturnType<typeof fakeSubscription>,
  subscribed: boolean,
): Browser["pushManager"] {
  const getSubscription = vi.fn<() => Promise<object | null>>()
    .mockResolvedValue(null);
  const subscribe = vi.fn<(options: object) => Promise<object>>(async () => {
    getSubscription.mockResolvedValue(subscription);
    return Promise.resolve(subscription);
  });

  if (subscribed) {
    getSubscription.mockResolvedValue(subscription);
  }

  return { getSubscription, subscribe };
}

function stubBrowser(permission: string, subscribed: boolean): Browser {
  const subscription = fakeSubscription();
  const pushManager = fakePushManager(subscription, subscribed);
  const requestPermission =
    vi.fn<() => Promise<string>>().mockResolvedValue("granted");
  const fetchMock = vi.fn<typeof fetch>(async () => {
    return Promise.resolve(new Response(null, { status: 201 }));
  });

  vi.stubGlobal("PushManager", {});
  vi.stubGlobal("Notification", { permission, requestPermission });
  vi.stubGlobal("fetch", fetchMock);
  Object.defineProperty(navigator, "serviceWorker", {
    configurable: true,
    value: { ready: Promise.resolve({ pushManager }) },
  });

  return { fetchMock, pushManager, requestPermission, subscription };
}

async function flush(): Promise<void> {
  await new Promise((resolve) => {
    setTimeout(resolve, 0);
  });
}

async function boot(): Promise<void> {
  document.head.innerHTML = "<meta name='csrf-token' content='token'>";
  document.body.innerHTML = `
    <div data-controller="push-notifications"
         data-push-notifications-public-key-value="AQID-_8"
         data-push-notifications-url-value="/push_subscription">
      <input type="checkbox" disabled
             data-push-notifications-target="checkbox"
             data-action="change->push-notifications#toggle">
      <p hidden data-push-notifications-target="unsupported"></p>
      <p hidden data-push-notifications-target="blocked"></p>
    </div>
  `;

  await bootStimulus("push-notifications", PushNotificationsController);
  await flush();
}

async function setUp(
  { permission = "default", subscribed = false } = {},
): Promise<Browser> {
  const browser = stubBrowser(permission, subscribed);

  await boot();

  return browser;
}

function controller(): PushNotificationsController {
  const element = ensure(document.querySelector<HTMLElement>(
    "[data-controller='push-notifications']",
  ));

  return getController(
    element,
    "push-notifications",
    PushNotificationsController,
  );
}

function checkbox(): HTMLInputElement {
  return ensure(document.querySelector<HTMLInputElement>("input"));
}

function message(target: string): HTMLElement {
  return ensure(document.querySelector<HTMLElement>(
    `[data-push-notifications-target='${target}']`,
  ));
}

async function toggleTo(checked: boolean): Promise<void> {
  checkbox().checked = checked;
  await controller().toggle();
}

function sentRequest(browser: Browser): {
  body: unknown;
  init: RequestInit | undefined;
  url: unknown;
} {
  const [url, init] = ensure(browser.fetchMock.mock.calls[0]);
  const body = init?.body;

  if (typeof body !== "string") {
    throw new TypeError("expected a string body");
  }

  return { body: JSON.parse(body), init, url };
}

describe("connect", () => {
  it("shows a message when the browser has no PushManager", async () => {
    stubBrowser("default", false);
    Reflect.deleteProperty(window, "PushManager");

    await boot();

    expect(message("unsupported").hidden).toBe(false);
    expect(checkbox().disabled).toBe(true);
  });

  it("shows a message when the browser has no Notification", async () => {
    stubBrowser("default", false);
    Reflect.deleteProperty(window, "Notification");

    await boot();

    expect(message("unsupported").hidden).toBe(false);
  });

  it("shows a message when notifications are blocked", async () => {
    await setUp({ permission: "denied" });

    expect(message("blocked").hidden).toBe(false);
    expect(checkbox().disabled).toBe(true);
  });

  it("checks the box when this browser is subscribed", async () => {
    await setUp({ subscribed: true });

    expect(checkbox().checked).toBe(true);
    expect(checkbox().disabled).toBe(false);
  });

  it("leaves the box unchecked when not subscribed", async () => {
    await setUp();

    expect(checkbox().checked).toBe(false);
    expect(checkbox().disabled).toBe(false);
  });
});

describe("turning notifications on", () => {
  it("subscribes with the decoded public key", async () => {
    const browser = await setUp();

    await toggleTo(true);

    expect(browser.pushManager.subscribe).toHaveBeenCalledWith({
      applicationServerKey: Uint8Array.from([1, 2, 3, 251, 255]),
      userVisibleOnly: true,
    });
  });

  it("sends the subscription to the server", async () => {
    const browser = await setUp();

    await toggleTo(true);

    const { body, init, url } = sentRequest(browser);

    expect(url).toBe("/push_subscription");
    expect(init?.method).toBe("POST");
    expect(init?.headers).toStrictEqual({
      "Content-Type": "application/json",
      "X-CSRF-Token": "token",
    });
    expect(body).toStrictEqual({ subscription: { endpoint, keys } });
    expect(checkbox().checked).toBe(true);
  });

  it("does nothing when permission is not granted", async () => {
    const browser = await setUp();
    browser.requestPermission.mockResolvedValue("default");

    await toggleTo(true);

    expect(browser.pushManager.subscribe).not.toHaveBeenCalled();
    expect(checkbox().checked).toBe(false);
  });

  it("unsubscribes the browser when the server fails", async () => {
    const browser = await setUp();
    browser.fetchMock.mockResolvedValue(new Response(null, { status: 500 }));

    await expect(toggleTo(true)).rejects.toThrow("request failed: 500");
    expect(browser.subscription.unsubscribe).toHaveBeenCalledWith();
    expect(checkbox().disabled).toBe(false);
  });
});

describe("turning notifications off", () => {
  it("removes the subscription from the server and browser", async () => {
    const browser = await setUp({ subscribed: true });

    await toggleTo(false);

    const { body, init } = sentRequest(browser);

    expect(init?.method).toBe("DELETE");
    expect(body).toStrictEqual({ endpoint });
    expect(browser.subscription.unsubscribe).toHaveBeenCalledWith();
  });

  it("does nothing when the browser is not subscribed", async () => {
    const browser = await setUp();

    await toggleTo(false);

    expect(browser.fetchMock).not.toHaveBeenCalled();
  });
});

it("toggles when the checkbox changes", async () => {
  const browser = await setUp();

  checkbox().checked = true;
  checkbox().dispatchEvent(new Event("change"));
  await flush();

  expect(browser.pushManager.subscribe).toHaveBeenCalledExactlyOnceWith({
    applicationServerKey: Uint8Array.from([1, 2, 3, 251, 255]),
    userVisibleOnly: true,
  });
});

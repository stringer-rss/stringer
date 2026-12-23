import { bootStimulus, getController } from "support/stimulus";
import { describe, expect, it } from "vitest";
import { ensure } from "helpers/ensure";
import {
  type Browser,
  type BrowserOptions,
  endpoint,
  keys,
  publicKey,
  publicKeyBytes,
  stubBrowser,
  syncUrl,
  url,
} from "support/fake_push_browser";
import PushNotificationsController
  from "controllers/push_notifications_controller";

async function flush(): Promise<void> {
  await new Promise((resolve) => {
    setTimeout(resolve, 0);
  });
}

async function boot(): Promise<void> {
  document.head.innerHTML = "<meta name='csrf-token' content='token'>";
  document.body.innerHTML = `
    <div data-controller="push-notifications"
         data-push-notifications-public-key-value="${publicKey}"
         data-push-notifications-url-value="${url}"
         data-push-notifications-sync-url-value="${syncUrl}">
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

async function setUp(options: BrowserOptions = {}): Promise<Browser> {
  const browser = stubBrowser(options);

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

function sentRequests(browser: Browser, method: string): RequestInit[] {
  return browser.fetchMock.mock.calls
    .filter(([requestUrl, init]) => {
      return requestUrl === url && init?.method === method;
    })
    .map(([, init]) => {
      return ensure(init);
    });
}

function sentRequest(browser: Browser, method: string): {
  body: unknown;
  init: RequestInit;
} {
  const [init] = sentRequests(browser, method);
  const body = init?.body;

  if (typeof body !== "string") {
    throw new TypeError("expected a string body");
  }

  return { body: JSON.parse(body), init: ensure(init) };
}

describe("connect", () => {
  it("shows a message when the browser has no PushManager", async () => {
    stubBrowser();
    Reflect.deleteProperty(window, "PushManager");

    await boot();

    expect(message("unsupported").hidden).toBe(false);
    expect(checkbox().disabled).toBe(true);
  });

  it("shows a message when the browser has no Notification", async () => {
    stubBrowser();
    Reflect.deleteProperty(window, "Notification");

    await boot();

    expect(message("unsupported").hidden).toBe(false);
  });

  it("shows a message when notifications are blocked", async () => {
    await setUp({ permission: "denied" });

    expect(message("blocked").hidden).toBe(false);
    expect(checkbox().disabled).toBe(true);
  });
});

describe("connect when push is supported", () => {
  it("checks the box when the user's subscription is on", async () => {
    const browser = await setUp({ subscribed: true });

    expect(browser.fetchMock).toHaveBeenCalledWith(
      syncUrl,
      expect.objectContaining({ body: JSON.stringify({ endpoint }) }),
    );
    expect(checkbox().checked).toBe(true);
    expect(checkbox().disabled).toBe(false);
  });

  it("leaves the box unchecked for another user's subscription", async () => {
    await setUp({ active: false, subscribed: true });

    expect(checkbox().checked).toBe(false);
    expect(checkbox().disabled).toBe(false);
  });

  it("leaves the box unchecked after the public key changed", async () => {
    await setUp({ active: true, subscribed: true, subscribedKey: [9, 9, 9] });

    expect(checkbox().checked).toBe(false);
    expect(checkbox().disabled).toBe(false);
  });

  it("leaves the box unchecked when not subscribed", async () => {
    const browser = await setUp();

    expect(browser.fetchMock).not.toHaveBeenCalled();
    expect(checkbox().checked).toBe(false);
    expect(checkbox().disabled).toBe(false);
  });
});

describe("turning notifications on", () => {
  it("subscribes with the decoded public key", async () => {
    const browser = await setUp();

    await toggleTo(true);

    expect(browser.pushManager.subscribe).toHaveBeenCalledWith({
      applicationServerKey: Uint8Array.from(publicKeyBytes),
      userVisibleOnly: true,
    });
  });

  it("sends the subscription to the server", async () => {
    const browser = await setUp();

    await toggleTo(true);

    const { body, init } = sentRequest(browser, "POST");

    expect(init.headers).toStrictEqual({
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

  it("reuses the browser's subscription from another user", async () => {
    const browser = await setUp({ active: false, subscribed: true });

    await toggleTo(true);

    expect(browser.pushManager.subscribe).not.toHaveBeenCalled();
    expect(sentRequest(browser, "POST").body)
      .toStrictEqual({ subscription: { endpoint, keys } });
    expect(checkbox().checked).toBe(true);
  });
});

describe("turning notifications on after the public key changed", () => {
  it("replaces the browser's subscription", async () => {
    const browser = await setUp({
      active: false,
      subscribed: true,
      subscribedKey: [9, 9, 9],
    });

    await toggleTo(true);

    expect(browser.subscription.unsubscribe).toHaveBeenCalledWith();
    expect(browser.pushManager.subscribe).toHaveBeenCalledExactlyOnceWith({
      applicationServerKey: Uint8Array.from(publicKeyBytes),
      userVisibleOnly: true,
    });
    expect(checkbox().checked).toBe(true);
  });
});

describe("turning notifications on when the server fails", () => {
  it("unsubscribes a new subscription", async () => {
    const browser = await setUp();
    browser.fetchMock.mockResolvedValueOnce(
      new Response(null, { status: 500 }),
    );

    await expect(toggleTo(true)).rejects.toThrow("failed: 500");
    expect(browser.subscription.unsubscribe).toHaveBeenCalledWith();
    expect(checkbox().disabled).toBe(false);
  });

  it("keeps an older subscription", async () => {
    const browser = await setUp({ active: false, subscribed: true });
    browser.fetchMock.mockResolvedValueOnce(
      new Response(null, { status: 500 }),
    );

    await expect(toggleTo(true)).rejects.toThrow("failed: 500");
    expect(browser.subscription.unsubscribe).not.toHaveBeenCalled();
  });
});

describe("turning notifications off", () => {
  it("removes the user's subscription from the server", async () => {
    const browser = await setUp({ subscribed: true });

    await toggleTo(false);

    expect(sentRequest(browser, "DELETE").body).toStrictEqual({ endpoint });
    expect(checkbox().checked).toBe(false);
  });

  it("leaves the browser subscribed for other users", async () => {
    const browser = await setUp({ subscribed: true });

    await toggleTo(false);

    expect(browser.subscription.unsubscribe).not.toHaveBeenCalled();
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
    applicationServerKey: Uint8Array.from(publicKeyBytes),
    userVisibleOnly: true,
  });
});

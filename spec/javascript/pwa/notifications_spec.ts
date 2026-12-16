import { describe, expect, it, vi } from "vitest";
import { setUpNotifications } from "javascript/pwa/notifications";

interface FakeWindow {
  focus: ReturnType<typeof vi.fn<() => Promise<unknown>>>;
  url: string;
}

function stubScope(windows: FakeWindow[] = []): {
  matchAll: ReturnType<typeof vi.fn<() => Promise<FakeWindow[]>>>;
  openWindow: ReturnType<typeof vi.fn<(url: string) => Promise<unknown>>>;
  scope: EventTarget;
  showNotification: ReturnType<
    typeof vi.fn<(title: string, options: NotificationOptions) => Promise<void>>
  >;
} {
  const matchAll = vi.fn<() => Promise<FakeWindow[]>>(async () => {
    return Promise.resolve(windows);
  });
  const openWindow = vi.fn<(url: string) => Promise<unknown>>();
  const showNotification =
    vi.fn<(title: string, options: NotificationOptions) => Promise<void>>();
  const scope = Object.assign(new EventTarget(), {
    clients: { matchAll, openWindow },
    registration: { showNotification },
  });

  setUpNotifications(scope);

  return { matchAll, openWindow, scope, showNotification };
}

async function dispatch(
  scope: EventTarget,
  type: string,
  fields: object,
): Promise<void> {
  const promises: Promise<unknown>[] = [];
  const event = Object.assign(new Event(type), fields, {
    waitUntil: (promise: Promise<unknown>): void => {
      promises.push(promise);
    },
  });

  scope.dispatchEvent(event);
  await Promise.all(promises);
}

function url(path: string): string {
  return new URL(path, location.href).href;
}

describe("push", () => {
  it("shows a notification from the payload", async () => {
    const { scope, showNotification } = stubScope();
    const payload = { body: "Hello", path: "/account", title: "Hi" };

    const data = {
      json: (): object => {
        return payload;
      },
    };

    await dispatch(scope, "push", { data });

    expect(showNotification).toHaveBeenCalledWith("Hi", {
      body: "Hello",
      data: { path: "/account" },
      icon: "/icon.png",
    });
  });

  it("falls back to defaults when the push has no data", async () => {
    const { scope, showNotification } = stubScope();

    await dispatch(scope, "push", { data: null });

    expect(showNotification).toHaveBeenCalledWith("", {
      body: "",
      data: { path: "/" },
      icon: "/icon.png",
    });
  });
});

describe("notificationclick", () => {
  function clickEvent(data: unknown, close = vi.fn<() => void>()): object {
    return { notification: { close, data } };
  }

  function accountClick(): object {
    return clickEvent({ path: "/account" });
  }

  it("closes the notification", async () => {
    const { scope } = stubScope();
    const close = vi.fn<() => void>();

    await dispatch(scope, "notificationclick", clickEvent({}, close));

    expect(close).toHaveBeenCalledWith();
  });

  it("focuses a window already showing the page", async () => {
    const focus = vi.fn<() => Promise<unknown>>();
    const { openWindow, scope } =
      stubScope([{ focus, url: url("/account") }]);

    await dispatch(scope, "notificationclick", accountClick());

    expect(focus).toHaveBeenCalledWith();
    expect(openWindow).not.toHaveBeenCalled();
  });

  it("opens a new window when the page is not open", async () => {
    const focus = vi.fn<() => Promise<unknown>>();
    const { openWindow, scope } = stubScope([{ focus, url: url("/other") }]);

    await dispatch(scope, "notificationclick", accountClick());

    expect(openWindow).toHaveBeenCalledWith(url("/account"));
    expect(focus).not.toHaveBeenCalled();
  });

  it("opens the home page when the notification has no path", async () => {
    const { openWindow, scope } = stubScope();

    await dispatch(scope, "notificationclick", clickEvent(undefined));

    expect(openWindow).toHaveBeenCalledWith(url("/"));
  });
});

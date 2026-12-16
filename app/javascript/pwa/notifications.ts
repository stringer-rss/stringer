/// <reference lib="webworker" />

interface WindowLike {
  focus: () => Promise<unknown>;
  url: string;
}

interface NotificationScope {
  addEventListener: ServiceWorkerGlobalScope["addEventListener"];
  clients: {
    matchAll: (options: {
      includeUncontrolled: boolean;
      type: "window";
    }) => Promise<readonly WindowLike[]>;
    openWindow: (url: string) => Promise<unknown>;
  };
  registration: {
    showNotification: (
      title: string,
      options: NotificationOptions,
    ) => Promise<void>;
  };
}

function stringField(value: unknown, key: string, fallback: string): string {
  const field: unknown = Reflect.get(Object(value), key);

  if (typeof field === "string") {
    return field;
  }

  return fallback;
}

async function openPath(
  clients: NotificationScope["clients"],
  path: string,
): Promise<void> {
  const url = new URL(path, location.href).href;
  const windows = await clients.matchAll({
    includeUncontrolled: true,
    type: "window",
  });
  const existing = windows.find((client) => {
    return client.url === url;
  });

  if (existing) {
    await existing.focus();
    return;
  }

  await clients.openWindow(url);
}

/*
 * Shows push notifications sent by `User#notify`, and opens their page when
 * they're clicked. A tab already showing that page is focused instead.
 */
function setUpNotifications(scope: NotificationScope): void {
  scope.addEventListener("push", (event) => {
    const payload: unknown = event.data?.json();
    const title = stringField(payload, "title", "");
    const options = {
      body: stringField(payload, "body", ""),
      data: { path: stringField(payload, "path", "/") },
      icon: "/icon.png",
    };

    event.waitUntil(scope.registration.showNotification(title, options));
  });

  scope.addEventListener("notificationclick", (event) => {
    const path = stringField(event.notification.data, "path", "/");

    event.notification.close();
    event.waitUntil(openPath(scope.clients, path));
  });
}

export { setUpNotifications };

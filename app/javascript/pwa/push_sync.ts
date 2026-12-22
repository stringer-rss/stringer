import { sendJson } from "helpers/send_json";

const storageKey = "pushSyncedUser";

async function sendEndpoint(url: string): Promise<void> {
  const registration = await navigator.serviceWorker.ready;
  const subscription = await registration.pushManager.getSubscription();

  if (subscription) {
    await sendJson(url, "POST", { endpoint: subscription.endpoint });
  }
}

/*
 * Tells the server who's logged in on this browser, so it only sends push
 * notifications to them. Runs on page load, but only calls the server when
 * the logged-in user has changed since the last sync, such as after logging
 * in or out. The layout's `push-sync` meta tag is only rendered when push
 * notifications are on.
 */
async function syncPushSubscription(): Promise<void> {
  const meta = document.querySelector<HTMLMetaElement>(
    "meta[name='push-sync']",
  );

  if (!meta || !("PushManager" in window)) {
    return;
  }

  const user = meta.dataset.user ?? "";

  if (localStorage.getItem(storageKey) === user) {
    return;
  }

  await sendEndpoint(meta.content);
  localStorage.setItem(storageKey, user);
}

export { syncPushSubscription };

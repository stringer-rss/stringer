import {
  type Browser,
  endpoint,
  stubBrowser,
  syncUrl,
} from "support/fake_push_browser";
import { expect, it } from "vitest";
import { syncPushSubscription } from "javascript/pwa/push_sync";

// Stubs the browser, and forgets which user was synced last.
function setUp({ subscribed = true } = {}): Browser["fetchMock"] {
  localStorage.clear();

  return stubBrowser({ subscribed }).fetchMock;
}

function renderMeta(user: string): void {
  document.head.innerHTML = `
    <meta name="csrf-token" content="token">
    <meta name="push-sync" content="${syncUrl}"
          data-user="${user}">
  `;
}

it("sends the browser's endpoint when the user has changed", async () => {
  const fetchMock = setUp();
  renderMeta("1");

  await syncPushSubscription();

  expect(fetchMock).toHaveBeenCalledExactlyOnceWith(
    syncUrl,
    expect.objectContaining({
      body: JSON.stringify({ endpoint }),
      method: "POST",
    }),
  );
});

it("syncs after logging out", async () => {
  const fetchMock = setUp();
  renderMeta("1");
  await syncPushSubscription();
  renderMeta("");

  await syncPushSubscription();

  expect(fetchMock).toHaveBeenCalledTimes(2);
});

it("skips the server when the user is unchanged", async () => {
  const fetchMock = setUp();
  renderMeta("1");
  await syncPushSubscription();

  await syncPushSubscription();

  expect(fetchMock).toHaveBeenCalledTimes(1);
});

it("skips the server when the browser is not subscribed", async () => {
  const fetchMock = setUp({ subscribed: false });
  renderMeta("1");

  await syncPushSubscription();

  expect(fetchMock).not.toHaveBeenCalled();
});

it("tries again on the next page load when the server fails", async () => {
  const fetchMock = setUp();
  fetchMock.mockResolvedValueOnce(new Response(null, { status: 500 }));
  renderMeta("1");

  await expect(syncPushSubscription()).rejects.toThrow("failed: 500");

  await syncPushSubscription();

  expect(fetchMock).toHaveBeenCalledTimes(2);
});

it("treats a meta tag without a user as logged out", async () => {
  setUp();
  document.head.innerHTML = `
    <meta name="csrf-token" content="token">
    <meta name="push-sync" content="${syncUrl}">
  `;

  await syncPushSubscription();

  expect(localStorage.getItem("pushSyncedUser")).toBe("");
});

it("does nothing without the meta tag", async () => {
  const fetchMock = setUp();
  document.head.innerHTML = "";

  await syncPushSubscription();

  expect(fetchMock).not.toHaveBeenCalled();
});

it("does nothing when the browser has no PushManager", async () => {
  const fetchMock = setUp();
  Reflect.deleteProperty(window, "PushManager");
  renderMeta("1");

  await syncPushSubscription();

  expect(fetchMock).not.toHaveBeenCalled();
});

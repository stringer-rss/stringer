import { Controller } from "@hotwired/stimulus";

import { sendJson } from "helpers/send_json";

function pushSupported(): boolean {
  return "PushManager" in window && "Notification" in window;
}

// Turns a base64url VAPID key into the bytes `pushManager.subscribe` expects.
function decodeKey(key: string): Uint8Array<ArrayBuffer> {
  const base64 = key.replace(/-/gu, "+").replace(/_/gu, "/");

  return Uint8Array.from(atob(base64), (char) => {
    return char.charCodeAt(0);
  });
}

function usesKey(subscription: PushSubscription, key: Uint8Array): boolean {
  const { applicationServerKey } = subscription.options;

  return applicationServerKey !== null &&
    new Uint8Array(applicationServerKey).join() === key.join();
}

async function currentSubscription(): Promise<PushSubscription | null> {
  const registration = await navigator.serviceWorker.ready;

  return registration.pushManager.getSubscription();
}

/*
 * Turns push notifications on or off for the current user on this browser.
 * Users who share a browser share its push subscription, so turning them off
 * only tells the server to stop, and leaves the browser subscribed for
 * everyone else.
 */
export default class extends Controller {
  static override targets = ["blocked", "checkbox", "unsupported"];

  static override values = {
    publicKey: String,
    syncUrl: String,
    url: String,
  };

  blockedTarget!: HTMLElement;

  checkboxTarget!: HTMLInputElement;

  unsupportedTarget!: HTMLElement;

  publicKeyValue!: string;

  syncUrlValue!: string;

  urlValue!: string;

  override connect(): void {
    void this.showState();
  }

  async toggle(): Promise<void> {
    this.checkboxTarget.disabled = true;

    try {
      if (this.checkboxTarget.checked) {
        await this.subscribe();
      } else {
        await this.unsubscribe();
      }
    } finally {
      await this.showState();
    }
  }

  async showState(): Promise<void> {
    if (!pushSupported()) {
      this.unsupportedTarget.hidden = false;
      return;
    }

    if (Notification.permission === "denied") {
      this.checkboxTarget.checked = false;
      this.blockedTarget.hidden = false;
      return;
    }

    const subscription = await currentSubscription();

    this.checkboxTarget.checked =
      subscription !== null && await this.isActive(subscription);
    this.checkboxTarget.disabled = false;
  }

  /*
   * Asks the server whether the current user gets notifications here. They
   * don't if the subscription was made with an older public key, whatever the
   * server says.
   */
  async isActive(subscription: PushSubscription): Promise<boolean> {
    if (!usesKey(subscription, decodeKey(this.publicKeyValue))) {
      return false;
    }

    const response = await sendJson(this.syncUrlValue, "POST", {
      endpoint: subscription.endpoint,
    });
    const data: unknown = await response.json();

    return Reflect.get(Object(data), "active") === true;
  }

  /*
   * Reuses the browser's subscription when it has one, since it may be in use
   * by other users. If the server fails, only a subscription made just now is
   * undone.
   */
  async subscribe(): Promise<void> {
    if (await Notification.requestPermission() !== "granted") {
      return;
    }

    const existing = await this.reusableSubscription();
    const subscription = existing ?? await this.newSubscription();
    const { endpoint, keys } = subscription.toJSON();

    try {
      await sendJson(this.urlValue, "POST", {
        subscription: { endpoint, keys },
      });
    } catch (error) {
      if (!existing) {
        await subscription.unsubscribe();
      }
      throw error;
    }
  }

  /*
   * The browser's subscription, if it was made with the current public key.
   * The server can't send to one made with an older key, so that's removed to
   * make way for a new one.
   */
  async reusableSubscription(): Promise<PushSubscription | null> {
    const subscription = await currentSubscription();
    const key = decodeKey(this.publicKeyValue);

    if (!subscription || usesKey(subscription, key)) {
      return subscription;
    }

    await subscription.unsubscribe();

    return null;
  }

  async newSubscription(): Promise<PushSubscription> {
    const registration = await navigator.serviceWorker.ready;

    return registration.pushManager.subscribe({
      applicationServerKey: decodeKey(this.publicKeyValue),
      userVisibleOnly: true,
    });
  }

  async unsubscribe(): Promise<void> {
    const subscription = await currentSubscription();

    if (!subscription) {
      return;
    }

    await sendJson(this.urlValue, "DELETE", {
      endpoint: subscription.endpoint,
    });
  }
}

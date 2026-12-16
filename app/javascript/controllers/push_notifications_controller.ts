import { Controller } from "@hotwired/stimulus";

import { ensure } from "helpers/ensure";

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

async function currentSubscription(): Promise<PushSubscription | null> {
  const registration = await navigator.serviceWorker.ready;

  return registration.pushManager.getSubscription();
}

/*
 * Subscribes or unsubscribes this browser from push notifications, and tells
 * the server so it knows where to send them.
 */
export default class extends Controller {
  static override targets = ["blocked", "checkbox", "unsupported"];

  static override values = { publicKey: String, url: String };

  blockedTarget!: HTMLElement;

  checkboxTarget!: HTMLInputElement;

  unsupportedTarget!: HTMLElement;

  publicKeyValue!: string;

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

    this.checkboxTarget.checked = await currentSubscription() !== null;
    this.checkboxTarget.disabled = false;
  }

  async subscribe(): Promise<void> {
    if (await Notification.requestPermission() !== "granted") {
      return;
    }

    const registration = await navigator.serviceWorker.ready;
    const subscription = await registration.pushManager.subscribe({
      applicationServerKey: decodeKey(this.publicKeyValue),
      userVisibleOnly: true,
    });
    const { endpoint, keys } = subscription.toJSON();

    try {
      await this.send("POST", { subscription: { endpoint, keys } });
    } catch (error) {
      await subscription.unsubscribe();
      throw error;
    }
  }

  async unsubscribe(): Promise<void> {
    const subscription = await currentSubscription();

    if (!subscription) {
      return;
    }

    await this.send("DELETE", { endpoint: subscription.endpoint });
    await subscription.unsubscribe();
  }

  async send(method: string, body: object): Promise<void> {
    const token = ensure(
      document.querySelector<HTMLMetaElement>("meta[name='csrf-token']"),
    ).content;
    const response = await fetch(this.urlValue, {
      body: JSON.stringify(body),
      headers: { "Content-Type": "application/json", "X-CSRF-Token": token },
      method,
    });

    if (!response.ok) {
      throw new Error(`Push subscription request failed: ${response.status}`);
    }
  }
}

import { vi } from "vitest";

const endpoint = "https://push.example.com/abc";
const keys = { auth: "a", p256dh: "p" };
const publicKey = "AQID-_8";
const publicKeyBytes = [1, 2, 3, 251, 255];
const url = "/push_subscription";
const syncUrl = "/push_subscription/sync";

function fakeSubscription(keyBytes: number[]): {
  endpoint: string;
  options: { applicationServerKey: ArrayBuffer };
  toJSON: () => object;
  unsubscribe: ReturnType<typeof vi.fn<() => Promise<boolean>>>;
} {
  return {
    endpoint,
    options: { applicationServerKey: Uint8Array.from(keyBytes).buffer },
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

interface BrowserOptions {
  // Whether the server has the current user's subscription turned on.
  active?: boolean;
  permission?: string;
  // The public key the browser's subscription was made with.
  subscribedKey?: number[];
  subscribed?: boolean;
}

function fakePushManager(
  subscription: ReturnType<typeof fakeSubscription>,
  subscribed: boolean,
): Browser["pushManager"] {
  const getSubscription = vi.fn<() => Promise<object | null>>()
    .mockResolvedValue(null);
  const { options } = fakeSubscription(publicKeyBytes);
  const subscribe = vi.fn<(options: object) => Promise<object>>(async () => {
    const renewed = { ...subscription, options };

    getSubscription.mockResolvedValue(renewed);
    return Promise.resolve(renewed);
  });

  if (subscribed) {
    getSubscription.mockResolvedValue(subscription);
  }

  return { getSubscription, subscribe };
}

// Acts like the server: tracks whether the current user's subscription is on.
function fakeServer(active: boolean): Browser["fetchMock"] {
  let on = active;

  return vi.fn<typeof fetch>(async (requestUrl, init) => {
    if (requestUrl === syncUrl) {
      return Promise.resolve(Response.json({ active: on }));
    }

    on = init?.method === "POST";

    if (on) {
      return Promise.resolve(new Response(null, { status: 201 }));
    }

    return Promise.resolve(new Response(null, { status: 204 }));
  });
}

/*
 * Stubs the browser APIs the push notifications controller uses, along with a
 * server that remembers whether notifications are on.
 */
function stubBrowser(options: BrowserOptions = {}): Browser {
  const { permission = "default", subscribed = false } = options;
  const subscription = fakeSubscription(
    options.subscribedKey ?? publicKeyBytes,
  );
  const pushManager = fakePushManager(subscription, subscribed);
  const requestPermission =
    vi.fn<() => Promise<string>>().mockResolvedValue("granted");
  const fetchMock = fakeServer(options.active ?? subscribed);

  vi.stubGlobal("PushManager", {});
  vi.stubGlobal("Notification", { permission, requestPermission });
  vi.stubGlobal("fetch", fetchMock);
  Object.defineProperty(navigator, "serviceWorker", {
    configurable: true,
    value: { ready: Promise.resolve({ pushManager }) },
  });

  return { fetchMock, pushManager, requestPermission, subscription };
}

export {
  endpoint,
  keys,
  publicKey,
  publicKeyBytes,
  stubBrowser,
  syncUrl,
  url,
};
export type { Browser, BrowserOptions };

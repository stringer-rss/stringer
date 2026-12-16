/// <reference lib="webworker" />

const CACHE_NAME = "assets";

type WorkerScope = Pick<ServiceWorkerGlobalScope, "addEventListener">;

interface WorkerConfig {
  assetPaths: string[];
  offlinePath: string;
  precachePaths: string[];
}

function toUrl(path: string): string {
  return new URL(path, location.href).href;
}

async function precache(config: WorkerConfig): Promise<void> {
  const cache = await caches.open(CACHE_NAME);

  await cache.addAll([config.offlinePath, ...config.precachePaths]);
}

async function removeStaleAssets(currentUrls: Set<string>): Promise<void> {
  const cache = await caches.open(CACHE_NAME);
  const requests = await cache.keys();
  const staleRequests = requests.filter((request) => {
    return !currentUrls.has(request.url);
  });

  await Promise.all(staleRequests.map(async (request) => {
    return cache.delete(request);
  }));
}

async function cacheFirst(request: Request): Promise<Response> {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(request);

  if (cached) {
    return cached;
  }

  const response = await fetch(request);

  if (response.ok) {
    await cache.put(request, response.clone());
  }

  return response;
}

async function networkOrOffline(
  request: Request,
  offlinePath: string,
): Promise<Response> {
  try {
    return await fetch(request);
  } catch (error) {
    const cache = await caches.open(CACHE_NAME);
    const offline = await cache.match(offlinePath);

    if (!offline) {
      throw error;
    }

    return offline;
  }
}

function respond(
  request: Request,
  config: WorkerConfig,
  currentUrls: Set<string>,
): Promise<Response> | undefined {
  if (request.mode === "navigate") {
    return networkOrOffline(request, config.offlinePath);
  }

  if (request.method === "GET" && currentUrls.has(request.url)) {
    return cacheFirst(request);
  }

  return undefined;
}

/*
 * Caches fingerprinted assets as they are used, and shows an offline page when
 * a page fails to load. `config` is set in app/views/pwa/service-worker.js.erb.
 */
function setUpWorker(scope: WorkerScope, config: WorkerConfig): void {
  const currentUrls = new Set(config.assetPaths.map(toUrl));

  scope.addEventListener("install", (event) => {
    event.waitUntil(precache(config));
  });

  scope.addEventListener("activate", (event) => {
    event.waitUntil(removeStaleAssets(currentUrls));
  });

  scope.addEventListener("fetch", (event) => {
    const response = respond(event.request, config, currentUrls);

    if (response) {
      event.respondWith(response);
    }
  });
}

export type { WorkerConfig };
export { setUpWorker };

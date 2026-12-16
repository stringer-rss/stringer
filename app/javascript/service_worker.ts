/*
 * Entry point for the service worker. app/views/pwa/service-worker.js.erb sets
 * `serviceWorkerConfig` and then loads this file.
 */
import { setUpWorker, type WorkerConfig } from "./pwa/worker";

declare const self: ServiceWorkerGlobalScope;
declare const serviceWorkerConfig: WorkerConfig;

setUpWorker(self, serviceWorkerConfig);

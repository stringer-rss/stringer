import { expect, it, vi } from "vitest";
import type { WorkerConfig } from "javascript/pwa/worker";

it("sets up the worker with the config from the page", async () => {
  const config: WorkerConfig = {
    assetPaths: [],
    offlinePath: "/assets/offline-abc.html",
    precachePaths: [],
  };
  const addEventListener = vi.spyOn(self, "addEventListener");

  vi.stubGlobal("serviceWorkerConfig", config);
  await import("javascript/service_worker");

  expect(addEventListener).toHaveBeenCalledWith("fetch", expect.any(Function));
});

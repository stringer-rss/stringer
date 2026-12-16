import { expect, it, vi } from "vitest";
import { registerServiceWorker } from "javascript/pwa/register";

it("registers the service worker from the meta tag", () => {
  const register = vi.spyOn(navigator.serviceWorker, "register");

  document.head.innerHTML =
    "<meta name='service-worker' content='/service-worker.js'>";

  registerServiceWorker();

  expect(register).toHaveBeenCalledWith("/service-worker.js");
});

it("does not register a service worker without the meta tag", () => {
  const register = vi.spyOn(navigator.serviceWorker, "register");

  document.head.innerHTML = "";

  registerServiceWorker();

  expect(register).not.toHaveBeenCalled();
});

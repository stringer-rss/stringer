/*
 * Registers the service worker when the layout includes its meta tag. The tag
 * is only rendered when `config.x.service_worker` is enabled.
 */
function registerServiceWorker(): void {
  const meta = document.querySelector<HTMLMetaElement>(
    "meta[name='service-worker']",
  );

  if (meta) {
    void navigator.serviceWorker.register(meta.content);
  }
}

export { registerServiceWorker };

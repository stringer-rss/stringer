/// <reference types="vitest/globals" />

beforeEach(() => {
  expect.hasAssertions();

  Object.defineProperty(navigator, "serviceWorker", {
    configurable: true,
    value: { register: vi.fn<() => Promise<void>>() },
  });
});

// Specs that call vi.useFakeTimers() get real timers back afterward.
afterEach(() => {
  vi.useRealTimers();
});

// jsdom doesn't implement scrolling; story controllers scroll stories into view.
window.HTMLElement.prototype.scrollIntoView = (): void => {
  // noop
};

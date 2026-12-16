import { FakeCache } from "support/fake_cache";

// A minimal in-memory stand-in for the browser's `caches` global.
class FakeCacheStorage {
  stores = new Map<string, FakeCache>();

  async open(name: string): Promise<FakeCache> {
    const cache = this.stores.get(name) ?? new FakeCache();

    this.stores.set(name, cache);

    return Promise.resolve(cache);
  }
}

export { FakeCacheStorage };

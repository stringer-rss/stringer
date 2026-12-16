function toUrl(request: Request | string): string {
  if (typeof request === "string") {
    return new URL(request, location.href).href;
  }

  return request.url;
}

/*
 * A minimal in-memory stand-in for the browser's `Cache`, which jsdom does not
 * provide. Only covers the parts the service worker uses.
 */
class FakeCache {
  entries = new Map<string, Response>();

  async addAll(requests: string[]): Promise<void> {
    await Promise.all(requests.map(async (request) => {
      const url = toUrl(request);

      this.entries.set(url, await fetch(url));
    }));
  }

  async delete(request: Request): Promise<boolean> {
    return Promise.resolve(this.entries.delete(request.url));
  }

  async keys(): Promise<Request[]> {
    const requests = [...this.entries.keys()].map((url) => {
      return new Request(url);
    });

    return Promise.resolve(requests);
  }

  async match(request: Request | string): Promise<Response | undefined> {
    return Promise.resolve(this.entries.get(toUrl(request)));
  }

  async put(request: Request, response: Response): Promise<void> {
    this.entries.set(request.url, response);

    return Promise.resolve();
  }
}

export { FakeCache };

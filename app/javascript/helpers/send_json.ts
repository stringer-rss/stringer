import { ensure } from "helpers/ensure";

// Sends JSON to the app with its CSRF token, and throws when it fails.
async function sendJson(
  url: string,
  method: string,
  body: object,
): Promise<Response> {
  const token = ensure(
    document.querySelector<HTMLMetaElement>("meta[name='csrf-token']"),
  ).content;
  const response = await fetch(url, {
    body: JSON.stringify(body),
    headers: { "Content-Type": "application/json", "X-CSRF-Token": token },
    method,
  });

  if (!response.ok) {
    throw new Error(`${method} ${url} failed: ${response.status}`);
  }

  return response;
}

export { sendJson };

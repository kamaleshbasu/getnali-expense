// Cloudflare R2 over its S3 API, signed with aws4fetch. Credentials stay here,
// never in the app. Secrets: R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY, R2_BUCKET.
// Set the bucket's default storage class to Infrequent Access in the Cloudflare dashboard.
import { AwsClient } from "npm:aws4fetch@1";

function env(name: string) {
  const v = Deno.env.get(name);
  if (!v) throw new Error(`Archive storage is not configured (${name}).`);
  return v;
}

let client: AwsClient | null = null;
function r2() {
  client ??= new AwsClient({
    accessKeyId: env("R2_ACCESS_KEY_ID"),
    secretAccessKey: env("R2_SECRET_ACCESS_KEY"),
    service: "s3",
    region: "auto",
  });
  return client;
}

function objectUrl(key: string) {
  const path = key.split("/").map(encodeURIComponent).join("/");
  return new URL(`https://${env("R2_ACCOUNT_ID")}.r2.cloudflarestorage.com/${env("R2_BUCKET")}/${path}`);
}

/** Presigned URL for one exact key and method, valid for [seconds]. */
export async function presign(key: string, method: "PUT" | "GET", seconds = 900): Promise<string> {
  const url = objectUrl(key);
  url.searchParams.set("X-Amz-Expires", String(seconds));
  const signed = await r2().sign(new Request(url, { method }), { aws: { signQuery: true } });
  return signed.url;
}

/** Size in bytes, or null if the object doesn't exist. */
export async function headSize(key: string): Promise<number | null> {
  const res = await r2().fetch(objectUrl(key), { method: "HEAD" });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`R2 HEAD ${res.status}`);
  return Number(res.headers.get("content-length") ?? "0");
}

export async function remove(key: string): Promise<void> {
  const res = await r2().fetch(objectUrl(key), { method: "DELETE" });
  if (!res.ok && res.status !== 404) throw new Error(`R2 DELETE ${res.status}`);
}

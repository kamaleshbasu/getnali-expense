// Cloud archive for receipt images. One endpoint, four actions:
//   upload   -> presigned PUT URLs (needs an active entitlement)
//   confirm  -> checks each object landed in R2, then records it
//   download -> presigned GET URLs for the caller's own archived images
//   delete   -> removes objects and records
//   delete_all -> removes the caller's whole cloud copy (switching back to
//                 "On this phone"): every image and every synced record
// Images count towards the plan's storage quota (5 GB or 20 GB); uploads that
// would go over it are refused with 413.
// Every key is <caller id>/<yyyy-mm>/<receipt id>.<ext>; callers can only touch their own prefix.
import { admin, caller, cors, json } from "../_shared/util.ts";
import { headSize, presign, remove } from "../_shared/r2.ts";

const MAX_ITEMS = 200;
const MAX_BYTES = 20 * 1024 * 1024;
const EXT: Record<string, string> = {
  "image/jpeg": "jpg",
  "image/png": "png",
  "image/webp": "webp",
  "image/gif": "gif",
  "application/pdf": "pdf",
};
const ID_RE = /^[A-Za-z0-9-]{1,64}$/;
const MONTH_RE = /^\d{4}-\d{2}$/;

type Item = { receiptId: string; month?: string; mime?: string; size?: number; key?: string };

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await caller(req);
  if (!user) return json({ error: "Sign in first." }, 401);
  const db = admin();
  const body = await req.json().catch(() => ({}));
  const action = String(body.action ?? "");
  const prefix = `${user.id}/`;

  try {
    if (action === "status") {
      const q = await quota(db, user.id);
      return json({ entitled: q.entitled, usedBytes: q.used, quotaBytes: q.quota, tier: q.tier });
    }

    if (action === "delete_all") {
      const { data } = await db.from("archived_images").select("object_key").eq("user_id", user.id);
      for (const r of data ?? []) await remove(r.object_key);
      await db.from("archived_images").delete().eq("user_id", user.id);
      await db.from("cloud_receipts").delete().eq("user_id", user.id);
      return json({ deleted: (data ?? []).length });
    }

    if (action === "upload") {
      const q = await quota(db, user.id);
      if (!q.entitled) {
        return json({ error: "Cloud storage is a paid feature. It isn't active on this account." }, 402);
      }
      const items = list(body.items);
      if (!items) return json({ error: `Send 1 to ${MAX_ITEMS} items.` }, 400);
      // Replacing an image that's already stored doesn't add to the total.
      const { data: existing } = await db.from("archived_images").select("receipt_id, size_bytes")
        .eq("user_id", user.id).in("receipt_id", items.map((i) => i.receiptId));
      const had = new Map((existing ?? []).map((r) => [r.receipt_id, Number(r.size_bytes)]));
      const adding = items.reduce((s, i) => s + Math.max(0, (Number(i.size) || 0) - (had.get(i.receiptId) ?? 0)), 0);
      if (q.used + adding > q.quota) {
        return json({ error: "Your cloud storage is full.", usedBytes: q.used, quotaBytes: q.quota, tier: q.tier }, 413);
      }
      const out = [];
      for (const it of items) {
        const ext = EXT[it.mime ?? ""];
        if (!ID_RE.test(it.receiptId) || !MONTH_RE.test(it.month ?? "") || !ext) {
          return json({ error: "Bad item." }, 400);
        }
        if (!it.size || it.size > MAX_BYTES) return json({ error: "Each file must be under 20 MB." }, 400);
        const key = `${prefix}${it.month}/${it.receiptId}.${ext}`;
        out.push({ receiptId: it.receiptId, key, url: await presign(key, "PUT") });
      }
      return json({ items: out });
    }

    if (action === "confirm") {
      const items = list(body.items);
      if (!items) return json({ error: `Send 1 to ${MAX_ITEMS} items.` }, 400);
      const confirmed: string[] = [];
      const q = await quota(db, user.id);
      let used = q.used;
      const { data: prior } = await db.from("archived_images").select("receipt_id, size_bytes")
        .eq("user_id", user.id).in("receipt_id", items.map((i) => i.receiptId));
      const before = new Map((prior ?? []).map((r) => [r.receipt_id, Number(r.size_bytes)]));
      for (const it of items) {
        if (!it.key?.startsWith(prefix) || !ID_RE.test(it.receiptId) || !EXT[it.mime ?? ""]) continue;
        const size = await headSize(it.key);
        if (size === null) continue;
        // The client said one size and uploaded more: hold it to the quota.
        const grow = size - (before.get(it.receiptId) ?? 0);
        if (used + grow > q.quota) {
          await remove(it.key);
          continue;
        }
        used += grow;
        const { error } = await db.from("archived_images").upsert(
          { user_id: user.id, receipt_id: it.receiptId, object_key: it.key, mime_type: it.mime, size_bytes: size },
          { onConflict: "user_id,receipt_id" },
        );
        if (!error) confirmed.push(it.receiptId);
      }
      return json({ confirmed });
    }

    if (action === "download" || action === "delete") {
      const ids: string[] = Array.isArray(body.receiptIds)
        ? body.receiptIds.filter((x: unknown) => typeof x === "string" && ID_RE.test(x)).slice(0, MAX_ITEMS)
        : [];
      if (!ids.length) return json({ error: "No receipts given." }, 400);
      const { data, error } = await db
        .from("archived_images")
        .select("receipt_id, object_key, mime_type")
        .eq("user_id", user.id)
        .in("receipt_id", ids);
      if (error) throw error;

      if (action === "download") {
        // Restoring your own images stays allowed after a subscription lapses.
        const items = [];
        for (const r of data ?? []) {
          items.push({ receiptId: r.receipt_id, mime: r.mime_type, url: await presign(r.object_key, "GET") });
        }
        return json({ items });
      }

      for (const r of data ?? []) {
        await remove(r.object_key);
      }
      await db.from("archived_images").delete().eq("user_id", user.id).in("receipt_id", ids);
      return json({ deleted: (data ?? []).map((r) => r.receipt_id) });
    }

    return json({ error: "Unknown action." }, 400);
  } catch (e) {
    console.error("[archive]", action, e);
    return json({ error: (e as Error).message.startsWith("Archive storage") ? (e as Error).message : "Archive request failed." }, 500);
  }
});

function list(v: unknown): Item[] | null {
  if (!Array.isArray(v) || v.length === 0 || v.length > MAX_ITEMS) return null;
  return v.filter((x) => x && typeof x.receiptId === "string") as Item[];
}

const DEFAULT_QUOTA = 5 * 1024 ** 3;

/** Whether the plan is active, bytes stored, and the plan's limit. */
async function quota(db: ReturnType<typeof admin>, userId: string) {
  const [ent, { data: rows }] = await Promise.all([
    db.from("archive_entitlements").select("quota_bytes, tier").eq("user_id", userId).maybeSingle(),
    db.from("archived_images").select("size_bytes").eq("user_id", userId),
  ]);
  return {
    entitled: await entitled(db, userId),
    used: (rows ?? []).reduce((s, r) => s + Number(r.size_bytes), 0),
    quota: Number(ent.data?.quota_bytes ?? DEFAULT_QUOTA),
    tier: (ent.data?.tier as string | null) ?? null,
  };
}

async function entitled(db: ReturnType<typeof admin>, userId: string) {
  const { data } = await db
    .from("archive_entitlements")
    .select("active, expires_at")
    .eq("user_id", userId)
    .maybeSingle();
  return !!data?.active && (!data.expires_at || new Date(data.expires_at) > new Date());
}

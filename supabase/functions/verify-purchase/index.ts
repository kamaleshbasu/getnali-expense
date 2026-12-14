// Called by the app after an App Store or Google Play purchase (and on
// "Restore purchases"). Re-reads the subscription from the store, links it to
// the caller, and sets their Cloud entitlement.
//   body: { store: "app_store", transactionId } | { store: "play", purchaseToken }
import { admin, caller, cors, json } from "../_shared/util.ts";
import { fetchSub, isLive, playAcknowledge, recomputeEntitlement, recordPurchase } from "../_shared/stores.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);
  const user = await caller(req);
  if (!user) return json({ error: "Sign in first." }, 401);
  const body = await req.json().catch(() => ({}));
  const store = body.store === "app_store" || body.store === "play" ? body.store : null;
  const id = String(store === "app_store" ? body.transactionId ?? "" : body.purchaseToken ?? "");
  if (!store || !id) return json({ error: "Missing purchase details." }, 400);

  const db = admin();
  try {
    const sub = await fetchSub(store, id);
    if (!sub) return json({ error: "The store doesn't know this purchase." }, 404);
    const { data: plan } = await db.from("cloud_plans").select("product_id").eq("product_id", sub.productId).maybeSingle();
    if (!plan) return json({ error: "Unknown product." }, 400);
    if (!(await recordPurchase(db, user.id, sub))) {
      return json({ error: "This purchase is linked to another account. Sign in with that account to use it." }, 409);
    }
    if (store === "play" && sub.status !== "pending") await playAcknowledge(sub.productId, sub.purchaseId);
    await recomputeEntitlement(db, user.id);
    const { data: ent } = await db.from("archive_entitlements").select("active, tier, quota_bytes, expires_at")
      .eq("user_id", user.id).maybeSingle();
    return json({ live: isLive(sub), status: sub.status, entitlement: ent });
  } catch (e) {
    console.error("[verify-purchase]", store, e);
    return json({ error: "Couldn't check the purchase with the store. Try again shortly." }, 502);
  }
});

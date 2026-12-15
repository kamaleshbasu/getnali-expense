// Renewals, cancellations, refunds and plan changes from the stores.
//   Apple:  App Store Server Notifications v2 -> POST { signedPayload }
//   Google: Real-time developer notifications via a Pub/Sub push
//           subscription -> POST { message: { data: base64 } }
// Both point at  .../functions/v1/store-notifications?key=<STORE_WEBHOOK_KEY>
// Deploy with --no-verify-jwt. A notification is only a hint: the
// subscription is re-read from the store before anything changes.
import { admin, json } from "../_shared/util.ts";
import {
  appleNotificationTransaction,
  fetchSub,
  recomputeEntitlement,
  recordPurchase,
  type Store,
} from "../_shared/stores.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);
  const key = new URL(req.url).searchParams.get("key");
  if (!key || key !== Deno.env.get("STORE_WEBHOOK_KEY")) return json({ error: "Forbidden." }, 403);
  const body = await req.json().catch(() => ({}));

  let store: Store | null = null;
  let id: string | null = null;
  if (typeof body.signedPayload === "string") {
    store = "app_store";
    id = appleNotificationTransaction(body.signedPayload);
  } else if (body.message?.data) {
    try {
      const n = JSON.parse(atob(body.message.data));
      if (n.subscriptionNotification?.purchaseToken) {
        store = "play";
        id = n.subscriptionNotification.purchaseToken;
      }
    } catch { /* not ours */ }
  }
  // Test pings and one-time products: acknowledge and move on.
  if (!store || !id) return json({ ok: true });

  const db = admin();
  try {
    const sub = await fetchSub(store, id);
    if (!sub) return json({ ok: true });
    const ids = [sub.purchaseId, sub.linkedPurchaseId].filter(Boolean) as string[];
    const { data: owners } = await db.from("store_purchases").select("user_id")
      .eq("store", store).in("purchase_id", ids);
    const owner = owners?.[0]?.user_id;
    // Not linked yet: the app links it when it calls verify-purchase.
    if (!owner) return json({ ok: true });
    await recordPurchase(db, owner, sub);
    await recomputeEntitlement(db, owner);
    return json({ ok: true });
  } catch (e) {
    console.error("[store-notifications]", store, e);
    // 5xx makes the store retry later.
    return json({ error: "Try again." }, 500);
  }
});

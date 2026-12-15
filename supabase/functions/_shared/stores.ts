// App Store and Google Play subscription checks. The stores are the source of
// truth: every purchase and every store notification is re-read from the
// store's own server API before the entitlement changes.
//
// Secrets:
//   APPLE_ISSUER_ID, APPLE_KEY_ID, APPLE_PRIVATE_KEY (the .p8 contents),
//   APPLE_BUNDLE_ID
//   GOOGLE_SERVICE_ACCOUNT_JSON (service account with Play Console access),
//   ANDROID_PACKAGE_NAME
import { importPKCS8, SignJWT, decodeJwt } from "npm:jose@5";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

export type Store = "app_store" | "play";

/** One subscription as the store reports it. */
export type StoreSub = {
  store: Store;
  /** Apple original transaction id, or the Play purchase token. */
  purchaseId: string;
  productId: string;
  expiresAt: Date | null;
  /** active | grace | billing_retry | expired | revoked | pending */
  status: string;
  autoRenew: boolean | null;
  /** Play: the token this one replaced (upgrade or downgrade). */
  linkedPurchaseId?: string | null;
  raw: unknown;
};

const env = (k: string) => {
  const v = Deno.env.get(k);
  if (!v) throw new Error(`Store checks aren't set up (${k} missing).`);
  return v;
};

// ---------------------------------------------------------------- Apple

async function appleToken(): Promise<string> {
  const key = await importPKCS8(env("APPLE_PRIVATE_KEY").replace(/\\n/g, "\n"), "ES256");
  return await new SignJWT({ bid: env("APPLE_BUNDLE_ID") })
    .setProtectedHeader({ alg: "ES256", kid: env("APPLE_KEY_ID"), typ: "JWT" })
    .setIssuer(env("APPLE_ISSUER_ID"))
    .setIssuedAt()
    .setExpirationTime("10m")
    .setAudience("appstoreconnect-v1")
    .sign(key);
}

const APPLE_HOSTS = ["https://api.storekit.itunes.apple.com", "https://api.storekit-sandbox.itunes.apple.com"];

const APPLE_STATUS: Record<number, string> = {
  1: "active",
  2: "expired",
  3: "billing_retry",
  4: "grace",
  5: "revoked",
};

/** Looks a transaction up in production, then in the sandbox (TestFlight). */
export async function appleSubscription(transactionId: string): Promise<StoreSub | null> {
  if (!/^\d{1,32}$/.test(transactionId)) return null;
  const token = await appleToken();
  for (const host of APPLE_HOSTS) {
    const res = await fetch(`${host}/inApps/v1/subscriptions/${transactionId}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    if (res.status === 404 || res.status === 400) continue;
    if (!res.ok) throw new Error(`App Store API ${res.status}`);
    const body = await res.json();
    if (body.bundleId && body.bundleId !== env("APPLE_BUNDLE_ID")) return null;
    // Latest transaction per subscription; take the one that runs longest.
    let best: StoreSub | null = null;
    for (const group of body.data ?? []) {
      for (const last of group.lastTransactions ?? []) {
        // Fetched straight from Apple over TLS with our key, so the JWS
        // payloads are trusted without re-checking their certificate chain.
        const tx = decodeJwt(last.signedTransactionInfo) as Record<string, unknown>;
        const renewal = last.signedRenewalInfo ? decodeJwt(last.signedRenewalInfo) as Record<string, unknown> : {};
        const sub: StoreSub = {
          store: "app_store",
          purchaseId: String(last.originalTransactionId ?? tx.originalTransactionId),
          productId: String(tx.productId),
          expiresAt: tx.expiresDate ? new Date(Number(tx.expiresDate)) : null,
          status: tx.revocationDate ? "revoked" : APPLE_STATUS[Number(last.status)] ?? "expired",
          autoRenew: renewal.autoRenewStatus === undefined ? null : Number(renewal.autoRenewStatus) === 1,
          raw: { status: last.status, tx, renewal },
        };
        if (!best || (sub.expiresAt?.getTime() ?? 0) > (best.expiresAt?.getTime() ?? 0)) best = sub;
      }
    }
    return best;
  }
  return null;
}

/** originalTransactionId from an App Store Server Notification (v2). Only a
 *  hint: the caller re-reads the subscription from Apple before acting. */
export function appleNotificationTransaction(signedPayload: string): string | null {
  try {
    const p = decodeJwt(signedPayload) as { data?: { signedTransactionInfo?: string } };
    const s = p.data?.signedTransactionInfo;
    if (!s) return null;
    const tx = decodeJwt(s) as { originalTransactionId?: string };
    return tx.originalTransactionId ?? null;
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------- Google

let googleCache: { token: string; until: number } | null = null;

async function googleToken(): Promise<string> {
  if (googleCache && googleCache.until > Date.now() + 60_000) return googleCache.token;
  const sa = JSON.parse(env("GOOGLE_SERVICE_ACCOUNT_JSON"));
  const key = await importPKCS8(sa.private_key, "RS256");
  const assertion = await new SignJWT({ scope: "https://www.googleapis.com/auth/androidpublisher" })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(sa.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(key);
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }),
  });
  if (!res.ok) throw new Error(`Google auth ${res.status}`);
  const j = await res.json();
  googleCache = { token: j.access_token, until: Date.now() + Number(j.expires_in ?? 3600) * 1000 };
  return j.access_token;
}

const PLAY_STATUS: Record<string, string> = {
  SUBSCRIPTION_STATE_ACTIVE: "active",
  SUBSCRIPTION_STATE_IN_GRACE_PERIOD: "grace",
  SUBSCRIPTION_STATE_ON_HOLD: "billing_retry",
  SUBSCRIPTION_STATE_PAUSED: "expired",
  // Cancelled still runs to the end of the paid period.
  SUBSCRIPTION_STATE_CANCELED: "active",
  SUBSCRIPTION_STATE_EXPIRED: "expired",
  SUBSCRIPTION_STATE_PENDING: "pending",
  SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED: "expired",
};

export async function playSubscription(purchaseToken: string): Promise<StoreSub | null> {
  if (!/^[A-Za-z0-9._\-:]{10,512}$/.test(purchaseToken)) return null;
  const pkg = env("ANDROID_PACKAGE_NAME");
  const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${pkg}` +
    `/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`;
  const res = await fetch(url, { headers: { Authorization: `Bearer ${await googleToken()}` } });
  if (res.status === 404 || res.status === 400 || res.status === 410) return null;
  if (!res.ok) throw new Error(`Play API ${res.status}`);
  const s = await res.json();
  const item = (s.lineItems ?? [])[0] ?? {};
  return {
    store: "play",
    purchaseId: purchaseToken,
    productId: String(item.productId ?? ""),
    expiresAt: item.expiryTime ? new Date(item.expiryTime) : null,
    status: PLAY_STATUS[s.subscriptionState] ?? "expired",
    autoRenew: item.autoRenewingPlan ? !!item.autoRenewingPlan.autoRenewEnabled : null,
    linkedPurchaseId: s.linkedPurchaseToken ?? null,
    raw: s,
  };
}

/** Play wants subscriptions acknowledged within 3 days or it refunds them. */
export async function playAcknowledge(productId: string, purchaseToken: string): Promise<void> {
  const pkg = env("ANDROID_PACKAGE_NAME");
  const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${pkg}` +
    `/purchases/subscriptions/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}:acknowledge`;
  const res = await fetch(url, {
    method: "POST",
    headers: { Authorization: `Bearer ${await googleToken()}`, "Content-Type": "application/json" },
    body: "{}",
  });
  // 400 here usually means "already acknowledged".
  if (!res.ok && res.status !== 400) console.error("[play ack]", res.status, await res.text());
}

// ---------------------------------------------------------------- shared

export function fetchSub(store: Store, purchaseId: string): Promise<StoreSub | null> {
  return store === "app_store" ? appleSubscription(purchaseId) : playSubscription(purchaseId);
}

const LIVE = new Set(["active", "grace", "billing_retry"]);

export function isLive(s: { status: string; expiresAt: Date | null }, now = new Date()): boolean {
  if (!LIVE.has(s.status)) return false;
  // Billing retry and grace can run past the paid date; trust the store's state.
  if (s.status !== "active") return true;
  return !s.expiresAt || s.expiresAt > now;
}

/** Records [sub] for [userId]. Returns false if the purchase already
 *  belongs to someone else. */
export async function recordPurchase(db: SupabaseClient, userId: string, sub: StoreSub): Promise<boolean> {
  const ids = [sub.purchaseId, sub.linkedPurchaseId].filter(Boolean) as string[];
  const { data: owners } = await db
    .from("store_purchases")
    .select("user_id")
    .eq("store", sub.store)
    .in("purchase_id", ids);
  if ((owners ?? []).some((o) => o.user_id !== userId)) return false;
  const { error } = await db.from("store_purchases").upsert({
    store: sub.store,
    purchase_id: sub.purchaseId,
    user_id: userId,
    product_id: sub.productId,
    expires_at: sub.expiresAt?.toISOString() ?? null,
    status: sub.status,
    raw: sub.raw,
    updated_at: new Date().toISOString(),
  });
  if (error) throw error;
  // A Play upgrade or downgrade replaces the old token: retire it.
  if (sub.linkedPurchaseId) {
    await db.from("store_purchases").update({ status: "replaced" })
      .eq("store", sub.store).eq("purchase_id", sub.linkedPurchaseId).eq("user_id", userId);
  }
  return true;
}

/** Sets the user's entitlement from their best live purchase. */
export async function recomputeEntitlement(db: SupabaseClient, userId: string): Promise<void> {
  const [{ data: rows }, { data: plans }, { data: current }] = await Promise.all([
    db.from("store_purchases").select("*").eq("user_id", userId),
    db.from("cloud_plans").select("*"),
    db.from("archive_entitlements").select("*").eq("user_id", userId).maybeSingle(),
  ]);
  const planOf = new Map((plans ?? []).map((p) => [p.product_id, p]));
  const live = (rows ?? [])
    .map((r) => ({ ...r, expiresAt: r.expires_at ? new Date(r.expires_at) : null }))
    .filter((r) => planOf.has(r.product_id) && isLive(r))
    // Biggest quota wins; then the one that runs longest.
    .sort((a, b) =>
      planOf.get(b.product_id).quota_bytes - planOf.get(a.product_id).quota_bytes ||
      (b.expiresAt?.getTime() ?? 0) - (a.expiresAt?.getTime() ?? 0)
    );
  // A plan granted by hand (beta testers) is left alone.
  if (current?.store === "manual" || (current?.active && !current?.store && !live.length)) return;
  const now = new Date().toISOString();
  if (live.length) {
    const best = live[0];
    const plan = planOf.get(best.product_id);
    await db.from("archive_entitlements").upsert({
      user_id: userId,
      active: true,
      plan: plan.tier,
      tier: plan.tier,
      quota_bytes: plan.quota_bytes,
      store: best.store,
      product_id: best.product_id,
      expires_at: best.status === "active" ? best.expires_at : null,
      auto_renew: (best.raw as { renewal?: { autoRenewStatus?: number } })?.renewal?.autoRenewStatus === undefined
        ? null
        : Number((best.raw as { renewal: { autoRenewStatus: number } }).renewal.autoRenewStatus) === 1,
      lapsed_at: null,
      lapse_warned_at: null,
      updated_at: now,
    });
  } else if (current?.active) {
    await db.from("archive_entitlements").update({
      active: false,
      lapsed_at: current.lapsed_at ?? now,
      updated_at: now,
    }).eq("user_id", userId);
  }
}

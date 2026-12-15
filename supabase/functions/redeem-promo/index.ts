// Redeems a Cloud promo code.
//   From the Android app (signed in):   { code }
//   From the website redeem page:       { code, email }  (no sign-in; the
//     account with that email gets the plan, so it must exist already)
// The iOS app has no code box: App Store rule 3.1.1 doesn't allow apps to
// unlock features with their own codes. iPhone users redeem on the website.
import { admin, caller, cors, EMAIL_RE, json } from "../_shared/util.ts";
import { recomputeEntitlement } from "../_shared/stores.ts";

const ERRORS: Record<string, [string, number]> = {
  "promo:invalid": ["That code isn't valid.", 404],
  "promo:expired": ["That code has expired.", 410],
  "promo:used": ["That code has already been used.", 409],
  "promo:repeat": ["You've already used this code.", 409],
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);
  const body = await req.json().catch(() => ({}));
  const code = String(body.code ?? "").trim().toUpperCase();
  if (!/^[A-Z0-9-]{6,40}$/.test(code)) return json({ error: "That code isn't valid." }, 400);

  const db = admin();
  let userId: string | null = (await caller(req))?.id ?? null;
  if (!userId) {
    const email = String(body.email ?? "").trim().toLowerCase();
    if (!EMAIL_RE.test(email)) return json({ error: "Enter the email you use in the app." }, 400);
    const { data } = await db.from("profiles").select("id").eq("email", email).maybeSingle();
    if (!data) {
      return json({ error: "No account uses that email yet. Install the app and sign in with it first." }, 404);
    }
    userId = data.id;
  }

  const { data: until, error } = await db.rpc("redeem_promo_admin", { p_code: code, p_user: userId });
  if (error) {
    const known = Object.entries(ERRORS).find(([k]) => error.message.includes(k));
    if (known) return json({ error: known[1][0] }, known[1][1]);
    console.error("[redeem-promo]", error);
    return json({ error: "Couldn't redeem the code. Try again shortly." }, 500);
  }
  await recomputeEntitlement(db, userId!);
  const { data: ent } = await db.from("archive_entitlements").select("tier, quota_bytes, expires_at")
    .eq("user_id", userId).maybeSingle();
  return json({ ok: true, until, entitlement: ent });
});

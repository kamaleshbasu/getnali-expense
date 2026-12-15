// Admin backend for Cloud promo codes. Deploy with --no-verify-jwt.
// Every call needs the header  x-admin-key: <PROMO_ADMIN_KEY>.
//   { action: "create", productId, count?, durationDays?, maxRedemptions?, validUntil?, note?, prefix? }
//   { action: "list", limit? }
//   { action: "disable", code }
import { admin, json } from "../_shared/util.ts";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "x-admin-key, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const reply = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

// No 0/O or 1/I/L, so codes survive being read aloud or retyped.
const ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";

export function makeCode(prefix = "NALI"): string {
  const bytes = crypto.getRandomValues(new Uint8Array(8));
  const chars = [...bytes].map((b) => ALPHABET[b % ALPHABET.length]).join("");
  return `${prefix}-${chars.slice(0, 4)}-${chars.slice(4)}`;
}

function safeEqual(a: string, b: string) {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply({ error: "Use POST." }, 405);
  const key = Deno.env.get("PROMO_ADMIN_KEY") ?? "";
  if (key.length < 24 || !safeEqual(req.headers.get("x-admin-key") ?? "", key)) {
    return reply({ error: "Forbidden." }, 403);
  }
  const db = admin();
  const body = await req.json().catch(() => ({}));

  try {
    if (body.action === "create") {
      const { data: plan } = await db.from("cloud_plans").select("product_id").eq("product_id", String(body.productId)).maybeSingle();
      if (!plan) return reply({ error: "Unknown product." }, 400);
      const count = Math.min(Math.max(Number(body.count) || 1, 1), 1000);
      const prefix = String(body.prefix ?? "NALI").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 12) || "NALI";
      const rows = Array.from({ length: count }, () => ({
        code: makeCode(prefix),
        product_id: plan.product_id,
        duration_days: Math.min(Math.max(Number(body.durationDays) || 365, 1), 1830),
        max_redemptions: Math.max(Number(body.maxRedemptions) || 1, 1),
        valid_until: body.validUntil ? new Date(body.validUntil).toISOString() : null,
        note: body.note ? String(body.note).slice(0, 200) : null,
      }));
      const { data, error } = await db.from("promo_codes").insert(rows).select();
      if (error) throw error;
      return reply({ codes: data });
    }
    if (body.action === "list") {
      const { data, error } = await db.from("promo_codes").select("*")
        .order("created_at", { ascending: false }).limit(Math.min(Number(body.limit) || 200, 1000));
      if (error) throw error;
      return reply({ codes: data });
    }
    if (body.action === "disable") {
      const { error } = await db.from("promo_codes").update({ disabled: true }).eq("code", String(body.code).toUpperCase());
      if (error) throw error;
      return reply({ ok: true });
    }
    return reply({ error: "Unknown action." }, 400);
  } catch (e) {
    console.error("[promo-admin]", e);
    return reply({ error: (e as Error).message }, 500);
  }
});

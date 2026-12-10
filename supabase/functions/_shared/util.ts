import { createClient, type SupabaseClient, type User } from "npm:@supabase/supabase-js@2";

export const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

export function admin(): SupabaseClient {
  return createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });
}

/** The signed-in caller, from the request's JWT. */
export async function caller(req: Request): Promise<User | null> {
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return null;
  const { data, error } = await admin().auth.getUser(token);
  return error ? null : data.user;
}

/** True if the user is under [max] sends of [kind] in the last 24 hours; logs this one. */
export async function withinLimit(db: SupabaseClient, userId: string, kind: string, max: number) {
  const since = new Date(Date.now() - 24 * 3600 * 1000).toISOString();
  const { count } = await db
    .from("email_log")
    .select("id", { count: "exact", head: true })
    .eq("user_id", userId)
    .eq("kind", kind)
    .gte("sent_at", since);
  if ((count ?? 0) >= max) return false;
  await db.from("email_log").insert({ user_id: userId, kind });
  return true;
}

export const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

export { escapeHtml } from "./email.ts";

export async function sendEmail(msg: {
  to: string;
  subject: string;
  html: string;
  text: string;
  attachments?: { filename: string; content: string }[];
}) {
  const key = Deno.env.get("RESEND_API_KEY");
  if (!key) throw new Error("Email is not configured.");
  const from = Deno.env.get("RESEND_FROM") ?? "nali expenses <no-reply@expenses.getnali.com>";
  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from, to: [msg.to], ...msg }),
  });
  if (!res.ok) {
    console.error("resend", res.status, await res.text());
    throw new Error("The email service refused the message.");
  }
}

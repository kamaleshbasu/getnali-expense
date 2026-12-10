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

export function escapeHtml(s: string) {
  return s.replace(/[&<>"']/g, (c) =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!
  );
}

export async function sendEmail(msg: {
  to: string;
  subject: string;
  html: string;
  text: string;
  attachments?: { filename: string; content: string }[];
}) {
  const key = Deno.env.get("RESEND_API_KEY");
  if (!key) throw new Error("Email is not configured.");
  const from = Deno.env.get("RESEND_FROM") ?? "nali expenses <no-reply@getnali.com>";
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

/** samipe-styled email shell: paper ground, ink text, one green-700 action. */
export function emailHtml(title: string, bodyHtml: string, action?: { label: string; url: string }) {
  const button = action
    ? `<p style="margin:28px 0"><a href="${action.url}" style="background:#2f7a68;color:#fff;text-decoration:none;padding:12px 20px;border-radius:10px;font-weight:600;display:inline-block">${escapeHtml(action.label)}</a></p>`
    : "";
  return `<!doctype html><html><body style="margin:0;background:#f5f8f6;font-family:'Hanken Grotesk',Helvetica,Arial,sans-serif;color:#1b2b27">
<div style="max-width:520px;margin:0 auto;padding:32px 24px">
<p style="font-family:'DM Mono',Menlo,monospace;font-size:12px;letter-spacing:.08em;color:#8a9a94;margin:0 0 16px">NALI EXPENSES</p>
<h1 style="font-family:Outfit,Helvetica,Arial,sans-serif;font-weight:300;font-size:30px;line-height:1.1;margin:0 0 16px">${escapeHtml(title)}</h1>
<div style="font-size:16px;line-height:26px">${bodyHtml}</div>${button}
<hr style="border:0;border-top:1px solid #dce6e1;margin:32px 0 12px">
<p style="font-size:12.5px;color:#6b7c76;margin:0">You got this because someone used nali expenses with your address.</p>
</div></body></html>`;
}

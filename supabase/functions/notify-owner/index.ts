// Emails a ledger owner that a receipt is waiting for their approval.
// Called by the invitee's app right after it submits a receipt that landed as 'pending'.
// At most one email per owner every 30 minutes, so a batch of uploads sends one email.
import { admin, caller, cors, escapeHtml, json, sendEmail } from "../_shared/util.ts";
import { renderEmail } from "../_shared/email.ts";

const QUIET_MINUTES = 30;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await caller(req);
  if (!user?.email) return json({ error: "Sign in first." }, 401);

  const { submission_id } = await req.json().catch(() => ({}));
  if (typeof submission_id !== "string") return json({ error: "Missing submission_id." }, 400);

  const db = admin();
  const { data: sub } = await db
    .from("submissions")
    .select("id, ledger_id, uploaded_by, status")
    .eq("id", submission_id)
    .maybeSingle();
  // Only the uploader can trigger this, and only for a receipt that is waiting.
  if (!sub || sub.uploaded_by !== user.id) return json({ error: "Not found." }, 404);
  if (sub.status !== "pending") return json({ ok: true, sent: false });

  const { data: ledger } = await db.from("ledgers").select("owner_id, owner_email").eq("id", sub.ledger_id).single();
  if (!ledger) return json({ error: "Not found." }, 404);

  const since = new Date(Date.now() - QUIET_MINUTES * 60 * 1000).toISOString();
  const { count: recent } = await db
    .from("email_log")
    .select("id", { count: "exact", head: true })
    .eq("user_id", ledger.owner_id)
    .eq("kind", "pending")
    .gte("sent_at", since);
  if ((recent ?? 0) > 0) return json({ ok: true, sent: false });

  const { count: waiting } = await db
    .from("submissions")
    .select("id", { count: "exact", head: true })
    .eq("ledger_id", sub.ledger_id)
    .eq("status", "pending");
  const n = waiting ?? 1;
  await db.from("email_log").insert({ user_id: ledger.owner_id, kind: "pending" });

  const who = escapeHtml(user.email);
  const what = n === 1 ? "1 receipt is" : `${n} receipts are`;
  try {
    await sendEmail({
      to: ledger.owner_email,
      subject: `${what} waiting for your approval`,
      ...renderEmail({
        theme: "purple",
        preheader: `${user.email} added a receipt. It won't count until you approve it.`,
        heading: "Receipts waiting for approval",
        intro: `<b>${who}</b> added a receipt to your nali expenses account. ${what} waiting for you.`,
        bodyParagraphs: [
          "They don't count towards your totals until you approve them.",
          "Open the app and go to <i>Sharing → Review</i> to approve or reject.",
        ],
        meta: [
          { label: "Added by", value: user.email },
          { label: "Waiting", value: String(n) },
        ],
      }),
    });
  } catch (e) {
    return json({ error: (e as Error).message }, 502);
  }
  return json({ ok: true, sent: true });
});

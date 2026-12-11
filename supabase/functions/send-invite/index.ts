// Owner invites someone by email to submit receipts to their ledger.
import { admin, caller, cors, EMAIL_RE, escapeHtml, json, sendEmail, withinLimit } from "../_shared/util.ts";
import { renderEmail } from "../_shared/email.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await caller(req);
  if (!user?.email) return json({ error: "Sign in first." }, 401);

  const { email } = await req.json().catch(() => ({}));
  const invitee = String(email ?? "").trim().toLowerCase();
  if (!EMAIL_RE.test(invitee)) return json({ error: "Enter a valid email address." }, 400);
  if (invitee === user.email.toLowerCase()) return json({ error: "You can't invite yourself." }, 400);

  const db = admin();

  // Only primary users invite: anyone invited into someone else's account can't.
  const memberOf = (col: "user_id" | "email", val: string) =>
    db
      .from("ledger_members")
      .select("id, ledgers!inner(owner_id)")
      .eq(col, val)
      .in("status", ["invited", "active"])
      .neq("ledgers.owner_id", user.id)
      .limit(1);
  const [byId, byEmail] = await Promise.all([memberOf("user_id", user.id), memberOf("email", user.email.toLowerCase())]);
  if (byId.error || byEmail.error) {
    console.error(byId.error ?? byEmail.error);
    return json({ error: "Couldn't check your account. Try again." }, 500);
  }
  const memberships = [...(byId.data ?? []), ...(byEmail.data ?? [])];
  if (memberships.length) {
    return json({ error: "Only the account owner can invite people. You were invited into someone else's account." }, 403);
  }

  let { data: ledger } = await db.from("ledgers").select("id").eq("owner_id", user.id).maybeSingle();
  if (!ledger) {
    const ins = await db.from("ledgers").insert({ owner_id: user.id, owner_email: user.email }).select("id").single();
    ledger = ins.data;
  }
  if (!ledger) return json({ error: "Couldn't find your account." }, 500);

  if (!(await withinLimit(db, user.id, "invite", 20))) {
    return json({ error: "That's 20 invites today. Try again tomorrow." }, 429);
  }

  // If they already have an account, link them now; otherwise claim_invites() links on sign-in.
  const { data: existing } = await db.from("profiles").select("id").eq("email", invitee).maybeSingle();

  const { error } = await db.from("ledger_members").upsert(
    {
      ledger_id: ledger.id,
      email: invitee,
      user_id: existing?.id ?? null,
      status: existing ? "active" : "invited",
      joined_at: existing ? new Date().toISOString() : null,
    },
    { onConflict: "ledger_id,email" },
  );
  if (error) {
    console.error(error);
    return json({ error: "Couldn't save the invite." }, 500);
  }

  const appLink = Deno.env.get("APP_LINK") ?? "https://expenses.getnali.com";
  const owner = escapeHtml(user.email);
  try {
    await sendEmail({
      to: invitee,
      subject: `${user.email} invited you to add receipts`,
      ...renderEmail({
        theme: "purple",
        preheader: `${user.email} would like you to add receipts to their nali expenses account.`,
        heading: "You're invited to add receipts",
        intro: `<b>${owner}</b> would like you to add receipts to their nali expenses account.`,
        bodyParagraphs: [
          `Install the app and sign in with this address: <b>${escapeHtml(invitee)}</b>. Use this exact address, or the receipts won't reach ${owner}.`,
          `Then tap <i>Add receipt</i> and choose ${owner}'s receipts.`,
        ],
        meta: [
          { label: "Invited by", value: user.email },
          { label: "Sign in as", value: invitee, mono: true },
        ],
        cta: { label: "Get the app", url: appLink },
      }),
    });
  } catch (e) {
    return json({ error: (e as Error).message, saved: true }, 502);
  }
  return json({ ok: true, linked: !!existing });
});

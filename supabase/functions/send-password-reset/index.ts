// Emails a password-reset code (6 digits; OTP length is set in Auth > Email) via Resend, not Supabase's mailer.
// admin.generateLink({ type: "recovery" }) mints the OTP without sending it.
// The app calls auth.verifyOTP(email, token, type: recovery), then updateUser(password).
// Public endpoint (deploy with verify_jwt off); throttled per email and per IP.
// Always answers ok for a well-formed email, so it can't be used to probe for accounts.
import { admin, cors, EMAIL_RE, json, sendEmail } from "../_shared/util.ts";
import { renderEmail } from "../_shared/email.ts";

const PER_EMAIL_PER_HOUR = 5;
const PER_IP_PER_HOUR = 30;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const { email } = await req.json().catch(() => ({}));
  const addr = String(email ?? "").trim().toLowerCase();
  if (!EMAIL_RE.test(addr) || addr.length > 254) return json({ error: "Enter a valid email address." }, 400);

  const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim() || "unknown";
  const db = admin();
  const since = new Date(Date.now() - 3600 * 1000).toISOString();
  const [byEmail, byIp] = await Promise.all([
    db.from("auth_code_log").select("id", { count: "exact", head: true }).eq("email", addr).gte("sent_at", since),
    db.from("auth_code_log").select("id", { count: "exact", head: true }).eq("ip", ip).gte("sent_at", since),
  ]);
  if ((byEmail.count ?? 0) >= PER_EMAIL_PER_HOUR || (byIp.count ?? 0) >= PER_IP_PER_HOUR) {
    return json({ error: "Too many codes requested. Wait a few minutes and try again." }, 429);
  }
  await db.from("auth_code_log").insert({ email: addr, ip });

  // Fails for unknown emails; answer ok anyway so accounts can't be probed.
  const link = await db.auth.admin.generateLink({ type: "recovery", email: addr });
  const code = link.data?.properties?.email_otp;
  if (link.error || !code) {
    if (link.error) console.warn("[reset] generateLink", link.error.message);
    return json({ ok: true });
  }

  try {
    await sendEmail({
      to: addr,
      subject: `${code} is your nali expenses reset code`,
      ...renderEmail({
        theme: "crimson",
        preheader: `Your password reset code is ${code}.`,
        heading: "Reset your password",
        intro: "Enter this code in nali expenses, then choose a new password.",
        code: { value: code, label: "Reset code", expiresLabel: "Works once. Expires within an hour." },
        footerLines: ["If you didn't ask to reset your password, you can ignore this email. Your password stays the same."],
      }),
    });
  } catch (e) {
    console.error("[reset] send", e);
    return json({ error: "Couldn't send the code. Try again." }, 502);
  }
  return json({ ok: true });
});

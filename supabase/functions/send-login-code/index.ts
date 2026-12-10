// Emails a sign-in code without Supabase's mailer (and its rate cap). Code length comes from Auth > Email OTP length (set to 6).
// admin.generateLink mints the OTP without sending; we send it via Resend.
// The app then calls auth.verifyOTP(email, token, type: email) as before.
// Public endpoint (deploy with verify_jwt off); throttled per email and per IP.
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

  // Mint the code. magiclink needs an existing user, so create one on first sign-in.
  let link = await db.auth.admin.generateLink({ type: "magiclink", email: addr });
  if (link.error) {
    const created = await db.auth.admin.createUser({ email: addr, email_confirm: true });
    if (created.error && !/already/i.test(created.error.message)) {
      console.error("[login-code] create", created.error);
      return json({ error: "Couldn't send the code. Try again." }, 500);
    }
    link = await db.auth.admin.generateLink({ type: "magiclink", email: addr });
  }
  const code = link.data?.properties?.email_otp;
  if (link.error || !code) {
    console.error("[login-code] generateLink", link.error);
    return json({ error: "Couldn't send the code. Try again." }, 500);
  }

  try {
    await sendEmail({
      to: addr,
      subject: `${code} is your nali expenses code`,
      ...renderEmail({
        theme: "primary",
        preheader: `Your sign-in code is ${code}.`,
        heading: "Your sign-in code",
        intro: "Enter this code in nali expenses to sign in.",
        code: { value: code, label: "Sign-in code", expiresLabel: "Works once. Expires within an hour." },
        footerLines: ["If you didn't ask for this code, you can ignore this email."],
      }),
    });
  } catch (e) {
    console.error("[login-code] send", e);
    return json({ error: "Couldn't send the code. Try again." }, 502);
  }
  return json({ ok: true });
});

// Emails an .xlsx export to an address the user chose.
import { caller, admin, cors, EMAIL_RE, emailHtml, escapeHtml, json, sendEmail, withinLimit } from "../_shared/util.ts";

const MAX_BASE64 = 14_000_000; // about 10 MB of file

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await caller(req);
  if (!user?.email) return json({ error: "Sign in first." }, 401);

  const body = await req.json().catch(() => ({}));
  const to = String(body.to ?? "").trim();
  const filename = String(body.filename ?? "receipts.xlsx").replace(/[^\w.\-]/g, "_");
  const content = String(body.content ?? "");
  const summary = String(body.summary ?? "").slice(0, 200);

  if (!EMAIL_RE.test(to)) return json({ error: "Enter a valid email address." }, 400);
  if (!filename.endsWith(".xlsx")) return json({ error: "Only .xlsx exports can be sent." }, 400);
  if (!content || content.length > MAX_BASE64) return json({ error: "The file is empty or over 10 MB." }, 400);

  if (!(await withinLimit(admin(), user.id, "export", 10))) {
    return json({ error: "That's 10 emails today. Try again tomorrow, or use Share." }, 429);
  }

  try {
    await sendEmail({
      to,
      subject: `Your receipts export: ${filename}`,
      html: emailHtml(
        "Your receipts export",
        `<p>${escapeHtml(summary)} from ${escapeHtml(user.email)}, attached as <b>${escapeHtml(filename)}</b>.</p>
         <p>Open it in Excel, Numbers or Google Sheets.</p>`,
      ),
      text: `${summary} from ${user.email}, attached as ${filename}.`,
      attachments: [{ filename, content }],
    });
  } catch (e) {
    return json({ error: (e as Error).message }, 502);
  }
  return json({ ok: true });
});

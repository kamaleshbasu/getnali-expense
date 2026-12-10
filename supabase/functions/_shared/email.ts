// One renderer for every email: table layout, inline CSS, HTML + plain-text twin.
// Follows bootstrap-spec docs/notification.md "Email template system", with samipe colours.

const T = {
  heading: "#12332B", // green900
  ink: "#1B2B27",
  gray: "#6B7C76",
  muted: "#8A9A94",
  border: "#DCE6E1",
  surface: "#F5F8F6", // paper
  surfaceAlt: "#E9F1ED", // panel
  white: "#FFFFFF",
};

// Pick by name, never by hex.
const PALETTE = {
  primary: { accent: "#2F7A68", soft: "#E3F4EE" }, // login, generic
  success: { accent: "#50AC95", soft: "#DDF3EA" }, // confirmations
  crimson: { accent: "#C94F3D", soft: "#F8E1DC" }, // sensitive, destructive
  purple: { accent: "#9A7A1E", soft: "#FBF3D9" }, // access: invites (samipe yellow stands in for purple)
};
export type Theme = keyof typeof PALETTE;

export type RenderEmailInput = {
  theme?: Theme;
  preheader: string;
  heading: string;
  intro: string;
  bodyParagraphs?: string[]; // trusted HTML allowed (escape user input before passing)
  meta?: { label: string; value: string; mono?: boolean }[];
  cta?: { label: string; url: string };
  code?: { value: string; label?: string; expiresLabel?: string }; // replaces cta
  footerLines?: string[];
};

const FONT = "'Hanken Grotesk',Helvetica,Arial,sans-serif";
const MONO = "'DM Mono',Menlo,Consolas,monospace";

export function escapeHtml(s: string) {
  return s.replace(/[&<>"']/g, (c) =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!
  );
}

const stripTags = (s: string) => s.replace(/<[^>]+>/g, "").replace(/&amp;/g, "&").replace(/&lt;/g, "<")
  .replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'");

export function renderEmail(input: RenderEmailInput): { html: string; text: string } {
  const p = PALETTE[input.theme ?? "primary"];
  const year = new Date().getFullYear();
  const footer = input.footerLines ?? ["You got this because someone used nali expenses with your address."];

  const body = (input.bodyParagraphs ?? [])
    .map((b) => `<p style="margin:0 0 16px;font-family:${FONT};font-size:15px;line-height:1.55;color:${T.ink}">${b}</p>`)
    .join("");

  const meta = input.meta?.length
    ? `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:8px 0 24px;background:${T.surfaceAlt};border:1px solid ${T.border};border-radius:8px">
${input.meta.map((m) => `<tr><td style="padding:10px 16px;font-family:${FONT};font-size:13px;color:${T.gray}">${escapeHtml(m.label)}</td><td align="right" style="padding:10px 16px;font-family:${m.mono ? MONO : FONT};font-size:14px;color:${T.ink}">${escapeHtml(m.value)}</td></tr>`).join("")}
</table>`
    : "";

  let action = "";
  if (input.code) {
    action = `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:8px 0 24px">
<tr><td align="center" bgcolor="${p.soft}" style="background:${p.soft};border-radius:8px;padding:22px 16px">
${input.code.label ? `<div style="font-family:${MONO};font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:${T.gray};margin:0 0 10px">${escapeHtml(input.code.label)}</div>` : ""}
<div style="font-family:${MONO};font-size:32px;font-weight:600;letter-spacing:.32em;color:${T.heading}">${escapeHtml(input.code.value)}</div>
${input.code.expiresLabel ? `<div style="font-family:${FONT};font-size:12px;color:${T.gray};margin:10px 0 0">${escapeHtml(input.code.expiresLabel)}</div>` : ""}
</td></tr></table>`;
  } else if (input.cta) {
    const url = escapeHtml(input.cta.url);
    action = `<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:8px 0 20px">
<tr><td bgcolor="${p.accent}" style="background:${p.accent};border-radius:8px">
<a href="${url}" style="display:inline-block;padding:14px 28px;font-family:${FONT};font-size:15px;font-weight:600;color:${T.white};text-decoration:none;border-radius:8px">${escapeHtml(input.cta.label)}</a>
</td></tr></table>
<p style="margin:0 0 6px;font-family:${FONT};font-size:12px;color:${T.gray}">Button not working? Paste this link into your browser:</p>
<p style="margin:0 0 24px;font-family:${MONO};font-size:12px;word-break:break-all"><a href="${url}" style="color:${p.accent};text-decoration:underline">${url}</a></p>`;
  }

  const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="x-apple-disable-message-reformatting"><meta name="color-scheme" content="light"><meta name="supported-color-schemes" content="light">
<title>${escapeHtml(input.heading)}</title>
<style>@media (max-width:620px){.container{width:100% !important}.pad{padding-left:20px !important;padding-right:20px !important}}</style>
</head>
<body style="margin:0;padding:0;background:${T.surface};color-scheme:light">
<span style="display:none !important;visibility:hidden;opacity:0;color:transparent;height:0;width:0;max-height:0;max-width:0;overflow:hidden;mso-hide:all">${escapeHtml(input.preheader)}</span>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="${T.surface}" style="background:${T.surface}">
<tr><td align="center" style="padding:32px 12px">
<table role="presentation" class="container" width="560" cellpadding="0" cellspacing="0" border="0" bgcolor="${T.white}" style="width:560px;max-width:560px;background:${T.white};border:1px solid ${T.border};border-radius:12px;overflow:hidden">
<tr><td height="6" bgcolor="${p.accent}" style="height:6px;line-height:6px;font-size:0;background:${p.accent}">&nbsp;</td></tr>
<tr><td align="center" class="pad" style="padding:28px 40px 8px;font-family:${MONO};font-size:13px;letter-spacing:.12em;color:${p.accent}">NALI EXPENSES</td></tr>
<tr><td class="pad" style="padding:16px 40px 8px">
<h1 style="margin:0 0 12px;font-family:Outfit,${FONT};font-size:28px;line-height:1.2;font-weight:600;color:${T.heading}">${escapeHtml(input.heading)}</h1>
<p style="margin:0 0 20px;font-family:${FONT};font-size:16px;line-height:1.55;color:${T.ink}">${input.intro}</p>
${body}${meta}${action}
</td></tr>
<tr><td class="pad" style="padding:0 40px"><div style="border-top:1px solid ${T.border};height:1px;line-height:1px;font-size:0">&nbsp;</div></td></tr>
<tr><td class="pad" style="padding:16px 40px 28px;font-family:${FONT};font-size:12px;line-height:1.6;color:${T.muted}">
${footer.map((l) => `${escapeHtml(l)}<br>`).join("")}&copy; ${year} nali expenses.
</td></tr>
</table></td></tr></table>
</body></html>`;

  const lines = [input.heading, "", stripTags(input.intro), ""];
  for (const b of input.bodyParagraphs ?? []) lines.push(stripTags(b), "");
  for (const m of input.meta ?? []) lines.push(`${m.label.toUpperCase()}: ${m.value}`);
  if (input.meta?.length) lines.push("");
  if (input.code) {
    lines.push(`${(input.code.label ?? "Code").toUpperCase()}: ${input.code.value}`);
    if (input.code.expiresLabel) lines.push(input.code.expiresLabel);
    lines.push("");
  } else if (input.cta) {
    lines.push(`${input.cta.label}: ${input.cta.url}`, "");
  }
  lines.push("--", ...footer, `© ${year} nali expenses.`);
  return { html, text: lines.join("\n") };
}

"use client";
import { useState } from "react";
import { callFn } from "../fn";

/** Redeem a Cloud promo code with the email used in the app. Works for
 *  iPhone users, whose app can't take codes (App Store rule 3.1.1). */
export default function Redeem() {
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setMsg(null);
    try {
      const r = await callFn<{ until: string; entitlement?: { tier?: string } }>("redeem-promo", { email, code });
      const until = new Date(r.until).toLocaleDateString(undefined, { dateStyle: "long" });
      const size = r.entitlement?.tier === "cloud_20gb" ? "20 GB" : "5 GB";
      setMsg({ ok: true, text: `Done. Cloud ${size} is active until ${until}. Open the app and turn on Cloud in Settings → Storage.` });
      setCode("");
    } catch (err) {
      setMsg({ ok: false, text: (err as Error).message });
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="wrap" style={{ maxWidth: 480, padding: "48px 20px" }}>
      <h1>Redeem a promo code</h1>
      <p className="lede">Enter the email you sign in to nali expenses with, and your code.</p>
      <form onSubmit={submit} className="card" style={{ display: "grid", gap: 12, padding: 20 }}>
        <label className="label">
          Email
          <input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" style={input} />
        </label>
        <label className="label">
          Promo code
          <input required value={code} onChange={(e) => setCode(e.target.value.toUpperCase())} placeholder="NALI-XXXX-XXXX" style={input} />
        </label>
        <button className="btn" disabled={busy} type="submit">{busy ? "Redeeming…" : "Redeem"}</button>
        {msg && <p style={{ color: msg.ok ? "#2F7A68" : "#C94F3D", margin: 0 }}>{msg.text}</p>}
      </form>
    </main>
  );
}

const input: React.CSSProperties = { display: "block", width: "100%", marginTop: 6, padding: "10px 12px", fontSize: 16, borderRadius: 8, border: "1px solid #D5DED9" };

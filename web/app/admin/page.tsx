"use client";
import { useEffect, useState } from "react";
import { callFn } from "../fn";

type Code = {
  code: string;
  product_id: string;
  duration_days: number;
  max_redemptions: number;
  redeemed_count: number;
  valid_until: string | null;
  disabled: boolean;
  note: string | null;
  created_at: string;
};

const PRODUCTS = [
  { id: "cloud_5gb_monthly", label: "Cloud 5 GB" },
  { id: "cloud_20gb_monthly", label: "Cloud 20 GB" },
];

/** Promo code admin. The admin key stays in this browser tab only. */
export default function Admin() {
  const [key, setKey] = useState("");
  const [codes, setCodes] = useState<Code[]>([]);
  const [fresh, setFresh] = useState<Code[]>([]);
  const [form, setForm] = useState({ productId: PRODUCTS[0].id, count: 10, durationDays: 365, maxRedemptions: 1, validUntil: "", note: "", prefix: "NALI" });
  const [err, setErr] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => setKey(sessionStorage.getItem("promoAdminKey") ?? ""), []);
  const admin = <T,>(body: unknown) => callFn<T>("promo-admin", body, { "x-admin-key": key });

  async function run(f: () => Promise<void>) {
    setBusy(true);
    setErr("");
    try {
      sessionStorage.setItem("promoAdminKey", key);
      await f();
    } catch (e) {
      setErr((e as Error).message);
    } finally {
      setBusy(false);
    }
  }

  const load = () => run(async () => setCodes((await admin<{ codes: Code[] }>({ action: "list" })).codes));
  const create = () =>
    run(async () => {
      const r = await admin<{ codes: Code[] }>({ action: "create", ...form, validUntil: form.validUntil || null });
      setFresh(r.codes);
      setCodes((await admin<{ codes: Code[] }>({ action: "list" })).codes);
    });
  const disable = (code: string) =>
    run(async () => {
      await admin({ action: "disable", code });
      setCodes((await admin<{ codes: Code[] }>({ action: "list" })).codes);
    });
  const csv = (rows: Code[]) =>
    ["code,product,days,max_uses,used,valid_until,note", ...rows.map((c) =>
      [c.code, c.product_id, c.duration_days, c.max_redemptions, c.redeemed_count, c.valid_until ?? "", (c.note ?? "").replace(/,/g, " ")].join(","))].join("\n");
  const download = (rows: Code[]) => {
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([csv(rows)], { type: "text/csv" }));
    a.download = `promo-codes-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
  };
  const set = (k: keyof typeof form) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement>) =>
    setForm({ ...form, [k]: e.target.type === "number" ? Number(e.target.value) : e.target.value });

  return (
    <main className="wrap" style={{ padding: "32px 20px", maxWidth: 960 }}>
      <h1>Promo codes</h1>
      <div className="card" style={box}>
        <label className="label">Admin key
          <input type="password" value={key} onChange={(e) => setKey(e.target.value)} style={inp} />
        </label>
        <button className="btn" onClick={load} disabled={busy || !key}>Load codes</button>
      </div>

      <h2>Create codes</h2>
      <div className="card" style={{ ...box, gridTemplateColumns: "repeat(auto-fit, minmax(180px, 1fr))" }}>
        <label className="label">Plan
          <select value={form.productId} onChange={set("productId")} style={inp}>
            {PRODUCTS.map((p) => <option key={p.id} value={p.id}>{p.label}</option>)}
          </select>
        </label>
        <label className="label">How many codes<input type="number" min={1} max={1000} value={form.count} onChange={set("count")} style={inp} /></label>
        <label className="label">Plan length (days)<input type="number" min={1} max={1830} value={form.durationDays} onChange={set("durationDays")} style={inp} /></label>
        <label className="label">Uses per code<input type="number" min={1} value={form.maxRedemptions} onChange={set("maxRedemptions")} style={inp} /></label>
        <label className="label">Redeem by (optional)<input type="date" value={form.validUntil} onChange={set("validUntil")} style={inp} /></label>
        <label className="label">Prefix<input value={form.prefix} onChange={set("prefix")} style={inp} /></label>
        <label className="label" style={{ gridColumn: "1 / -1" }}>Note<input value={form.note} onChange={set("note")} placeholder="e.g. launch partners" style={inp} /></label>
        <button className="btn" onClick={create} disabled={busy || !key}>Create</button>
      </div>
      {err && <p style={{ color: "#C94F3D" }}>{err}</p>}

      {fresh.length > 0 && (
        <div className="card" style={box}>
          <strong>{fresh.length} new codes</strong>
          <textarea readOnly value={fresh.map((c) => c.code).join("\n")} rows={Math.min(fresh.length, 12)} style={{ ...inp, fontFamily: "var(--font-mono)" }} />
          <button className="btn" onClick={() => download(fresh)}>Download CSV</button>
        </div>
      )}

      {codes.length > 0 && (
        <>
          <h2>All codes <button className="btn" onClick={() => download(codes)} style={{ marginLeft: 12 }}>CSV</button></h2>
          <table style={{ width: "100%", borderCollapse: "collapse", fontSize: 14 }}>
            <thead><tr>{["Code", "Plan", "Days", "Used", "Redeem by", "Note", ""].map((h) => <th key={h} style={cell}>{h}</th>)}</tr></thead>
            <tbody>
              {codes.map((c) => (
                <tr key={c.code} style={{ opacity: c.disabled ? 0.5 : 1 }}>
                  <td style={{ ...cell, fontFamily: "var(--font-mono)" }}>{c.code}</td>
                  <td style={cell}>{c.product_id === "cloud_20gb_monthly" ? "20 GB" : "5 GB"}</td>
                  <td style={cell}>{c.duration_days}</td>
                  <td style={cell}>{c.redeemed_count} / {c.max_redemptions}</td>
                  <td style={cell}>{c.valid_until ? c.valid_until.slice(0, 10) : "—"}</td>
                  <td style={cell}>{c.note ?? ""}</td>
                  <td style={cell}>{c.disabled ? "Disabled" : <button onClick={() => disable(c.code)} disabled={busy}>Disable</button>}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </>
      )}
    </main>
  );
}

const box: React.CSSProperties = { display: "grid", gap: 12, padding: 20, margin: "12px 0 24px" };
const inp: React.CSSProperties = { display: "block", width: "100%", marginTop: 6, padding: "8px 10px", fontSize: 15, borderRadius: 8, border: "1px solid #D5DED9" };
const cell: React.CSSProperties = { textAlign: "left", padding: "8px 6px", borderBottom: "1px solid #E3EAE6" };

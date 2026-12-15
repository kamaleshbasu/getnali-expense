#!/usr/bin/env node
// Cloud promo codes, from your own machine only (Node 18+, no installs).
// There is no public endpoint for this: the script talks to the database
// with your service-role key, which never leaves your computer.
//
//   export SUPABASE_URL=https://<project>.supabase.co
//   export SUPABASE_SERVICE_ROLE_KEY=<Dashboard → Project Settings → API keys → secret/service_role>
//
//   node scripts/promo-codes.mjs create --plan 20gb --count 25 --note "launch partners"
//   node scripts/promo-codes.mjs create --plan 5gb --count 1 --days 365 --uses 100 --until 2027-03-31
//   node scripts/promo-codes.mjs list
//   node scripts/promo-codes.mjs disable NALI-ABCD-EFGH
//
// create prints the codes and saves them to promo-codes-<time>.csv.
import { randomBytes } from "node:crypto";
import { writeFileSync } from "node:fs";

const PLANS = { "5gb": "cloud_5gb_monthly", "20gb": "cloud_20gb_monthly" };
// No 0/O or 1/I/L, so codes survive being read aloud or retyped.
const ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";

const [cmd, ...rest] = process.argv.slice(2);
const opts = {};
for (let i = 0; i < rest.length; i++) {
  if (rest[i].startsWith("--")) opts[rest[i].slice(2)] = rest[i + 1]?.startsWith("--") ? true : rest[++i];
  else opts._ = rest[i];
}

const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!url || !key) {
  console.error("Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY first.");
  process.exit(1);
}

async function rest_(method, path, body) {
  const res = await fetch(`${url}/rest/v1/${path}`, {
    method,
    headers: {
      apikey: key,
      Authorization: `Bearer ${key}`,
      "Content-Type": "application/json",
      Prefer: "return=representation",
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => null);
  if (!res.ok) throw new Error(data?.message ?? `HTTP ${res.status}`);
  return data;
}

function makeCode(prefix) {
  const chars = [...randomBytes(8)].map((b) => ALPHABET[b % ALPHABET.length]).join("");
  return `${prefix}-${chars.slice(0, 4)}-${chars.slice(4)}`;
}

const csv = (rows) =>
  ["code,plan,days,uses,used,valid_until,note", ...rows.map((c) =>
    [c.code, c.product_id, c.duration_days, c.max_redemptions, c.redeemed_count, c.valid_until ?? "", (c.note ?? "").replace(/,/g, " ")].join(","))].join("\n") + "\n";

try {
  if (cmd === "create") {
    const productId = PLANS[String(opts.plan ?? "").toLowerCase()];
    if (!productId) throw new Error("--plan must be 5gb or 20gb");
    const count = Math.min(Math.max(Number(opts.count ?? 1), 1), 1000);
    const prefix = String(opts.prefix ?? "NALI").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 12) || "NALI";
    const rows = Array.from({ length: count }, () => ({
      code: makeCode(prefix),
      product_id: productId,
      duration_days: Math.min(Math.max(Number(opts.days ?? 365), 1), 1830),
      max_redemptions: Math.max(Number(opts.uses ?? 1), 1),
      valid_until: opts.until ? new Date(opts.until).toISOString() : null,
      note: opts.note ? String(opts.note).slice(0, 200) : null,
    }));
    const codes = await rest_("POST", "promo_codes", rows);
    const file = `promo-codes-${new Date().toISOString().slice(0, 19).replace(/:/g, "")}.csv`;
    writeFileSync(file, csv(codes));
    codes.forEach((c) => console.log(c.code));
    console.error(`\n${codes.length} codes saved to ${file}`);
  } else if (cmd === "list") {
    const codes = await rest_("GET", `promo_codes?select=*&order=created_at.desc&limit=${Number(opts.limit ?? 500)}`);
    console.table(codes.map((c) => ({
      code: c.code,
      plan: c.product_id === PLANS["20gb"] ? "20 GB" : "5 GB",
      days: c.duration_days,
      used: `${c.redeemed_count}/${c.max_redemptions}`,
      until: c.valid_until?.slice(0, 10) ?? "",
      disabled: c.disabled,
      note: c.note ?? "",
    })));
    if (opts.csv) {
      writeFileSync(String(opts.csv), csv(codes));
      console.error(`Saved to ${opts.csv}`);
    }
  } else if (cmd === "disable" && opts._) {
    const code = String(opts._).toUpperCase();
    const out = await rest_("PATCH", `promo_codes?code=eq.${encodeURIComponent(code)}`, { disabled: true });
    console.log(out.length ? `Disabled ${code}` : `No code ${code}`);
  } else {
    console.error("Usage: create --plan 5gb|20gb [--count N] [--days 365] [--uses 1] [--until YYYY-MM-DD] [--note text] | list [--csv file] | disable CODE");
    process.exit(1);
  }
} catch (e) {
  console.error(`Error: ${e.message}`);
  process.exit(1);
}

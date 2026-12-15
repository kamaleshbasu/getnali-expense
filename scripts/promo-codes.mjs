#!/usr/bin/env node
// Cloud promo codes from your own machine (Node 18+, no installs).
//
//   export SUPABASE_URL=https://<project>.supabase.co
//   export PROMO_ADMIN_KEY=<the same value as the Supabase secret>
//
//   node scripts/promo-codes.mjs create --plan 20gb --count 25 --note "launch partners"
//   node scripts/promo-codes.mjs create --plan 5gb --count 1 --days 365 --uses 100 --until 2027-03-31
//   node scripts/promo-codes.mjs list
//   node scripts/promo-codes.mjs disable NALI-ABCD-EFGH
//
// create prints the codes and saves them to promo-codes-<date>.csv.
import { writeFileSync } from "node:fs";

const PLANS = { "5gb": "cloud_5gb_monthly", "20gb": "cloud_20gb_monthly" };
const [cmd, ...rest] = process.argv.slice(2);
const opts = {};
for (let i = 0; i < rest.length; i++) {
  if (rest[i].startsWith("--")) opts[rest[i].slice(2)] = rest[i + 1]?.startsWith("--") ? true : rest[++i];
  else opts._ = rest[i];
}

const url = process.env.SUPABASE_URL;
const key = process.env.PROMO_ADMIN_KEY;
if (!url || !key) {
  console.error("Set SUPABASE_URL and PROMO_ADMIN_KEY first.");
  process.exit(1);
}

async function call(body) {
  const res = await fetch(`${url}/functions/v1/promo-admin`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "x-admin-key": key },
    body: JSON.stringify(body),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error ?? `HTTP ${res.status}`);
  return data;
}

const csv = (rows) =>
  ["code,plan,days,uses,used,valid_until,note", ...rows.map((c) =>
    [c.code, c.product_id, c.duration_days, c.max_redemptions, c.redeemed_count, c.valid_until ?? "", (c.note ?? "").replace(/,/g, " ")].join(","))].join("\n") + "\n";

try {
  if (cmd === "create") {
    const productId = PLANS[String(opts.plan ?? "").toLowerCase()];
    if (!productId) throw new Error("--plan must be 5gb or 20gb");
    const { codes } = await call({
      action: "create",
      productId,
      count: Number(opts.count ?? 1),
      durationDays: Number(opts.days ?? 365),
      maxRedemptions: Number(opts.uses ?? 1),
      validUntil: opts.until ?? null,
      note: opts.note ?? null,
      prefix: opts.prefix ?? "NALI",
    });
    const file = `promo-codes-${new Date().toISOString().slice(0, 19).replace(/:/g, "")}.csv`;
    writeFileSync(file, csv(codes));
    codes.forEach((c) => console.log(c.code));
    console.error(`\n${codes.length} codes saved to ${file}`);
  } else if (cmd === "list") {
    const { codes } = await call({ action: "list", limit: Number(opts.limit ?? 500) });
    console.table(codes.map((c) => ({
      code: c.code,
      plan: c.product_id === PLANS["20gb"] ? "20 GB" : "5 GB",
      days: c.duration_days,
      used: `${c.redeemed_count}/${c.max_redemptions}`,
      until: c.valid_until?.slice(0, 10) ?? "",
      disabled: c.disabled,
      note: c.note ?? "",
    })));
  } else if (cmd === "disable" && opts._) {
    await call({ action: "disable", code: opts._ });
    console.log(`Disabled ${opts._.toUpperCase()}`);
  } else {
    console.error("Usage: create --plan 5gb|20gb [--count N] [--days 365] [--uses 1] [--until YYYY-MM-DD] [--note text] | list | disable CODE");
    process.exit(1);
  }
} catch (e) {
  console.error(`Error: ${e.message}`);
  process.exit(1);
}

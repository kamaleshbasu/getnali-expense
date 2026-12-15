// Daily housekeeping for the Cloud plan. pg_cron calls it every day (see
// migration 20261215100000_cloud_maintenance_cron.sql) with the header
// x-cron-secret, which must match the secret kept in Vault.
// Deploy with --no-verify-jwt.
//   1. Re-checks plans that passed their end date (a missed renewal
//      notification must not switch off a paying user; a promo year that
//      ended moves to the next live plan, or lapses).
//   2. Emails people whose plan ended 23 days ago: their cloud copy is
//      deleted in 7 days.
//   3. Deletes the cloud copy (R2 images + synced records) 30 days after a
//      plan ended. Receipts on their phones are not touched.
import { admin, json, sendEmail } from "../_shared/util.ts";
import { renderEmail } from "../_shared/email.ts";
import { remove } from "../_shared/r2.ts";
import { fetchSub, recomputeEntitlement, recordPurchase, type Store } from "../_shared/stores.ts";

const DAY = 24 * 3600 * 1000;

Deno.serve(async (req) => {
  const db = admin();
  const { data: ok } = await db.rpc("cron_secret_ok", { p_secret: req.headers.get("x-cron-secret") ?? "" });
  if (ok !== true) return json({ error: "Forbidden." }, 403);
  const now = Date.now();
  const out = { rechecked: 0, warned: 0, purged: 0, errors: 0 };

  // 1. Plans past their end date that still look active.
  const { data: stale } = await db.from("archive_entitlements").select("user_id")
    .eq("active", true).in("store", ["app_store", "play", "promo"]).lt("expires_at", new Date(now).toISOString());
  for (const e of stale ?? []) {
    try {
      const { data: buys } = await db.from("store_purchases").select("store, purchase_id")
        .eq("user_id", e.user_id).neq("status", "replaced").in("store", ["app_store", "play"]);
      for (const b of buys ?? []) {
        const sub = await fetchSub(b.store as Store, b.purchase_id);
        if (sub) await recordPurchase(db, e.user_id, sub);
      }
      await recomputeEntitlement(db, e.user_id);
      out.rechecked++;
    } catch (err) {
      console.error("[cloud-maintenance] recheck", e.user_id, err);
      out.errors++;
    }
  }

  // 2. Warn 7 days before deletion.
  const { data: toWarn } = await db.from("archive_entitlements").select("user_id, lapsed_at")
    .eq("active", false).is("lapse_warned_at", null).lte("lapsed_at", new Date(now - 23 * DAY).toISOString());
  for (const e of toWarn ?? []) {
    try {
      const { data: u } = await db.auth.admin.getUserById(e.user_id);
      const email = u.user?.email;
      if (email) {
        const when = new Date(new Date(e.lapsed_at).getTime() + 30 * DAY).toDateString();
        await sendEmail({
          to: email,
          subject: "Your cloud copy of receipts will be deleted in 7 days",
          ...renderEmail({
            preheader: "Renew your Cloud plan, or make sure your receipts are on your phone.",
            heading: "Your Cloud plan has ended",
            intro: `Your receipts' cloud copy will be deleted on <b>${when}</b>.`,
            bodyParagraphs: [
              "Receipts already on your phone stay there. Images you archived to the cloud, and receipts that are only on another phone, will be lost.",
              "To keep them, renew Cloud in <i>Settings → Storage</i>, or open the app on each phone and use <i>Settings → Data → Back up</i>.",
            ],
            footerLines: ["You got this because your nali expenses Cloud plan ended."],
          }),
        });
      }
      await db.from("archive_entitlements").update({ lapse_warned_at: new Date().toISOString() }).eq("user_id", e.user_id);
      out.warned++;
    } catch (err) {
      console.error("[cloud-maintenance] warn", e.user_id, err);
      out.errors++;
    }
  }

  // 3. Delete 30 days after the plan ended (and at least 7 days after the warning).
  const { data: toPurge } = await db.from("archive_entitlements").select("user_id")
    .eq("active", false).lte("lapsed_at", new Date(now - 30 * DAY).toISOString())
    .lte("lapse_warned_at", new Date(now - 7 * DAY).toISOString());
  for (const e of toPurge ?? []) {
    try {
      const { data: imgs } = await db.from("archived_images").select("object_key").eq("user_id", e.user_id);
      for (const i of imgs ?? []) await remove(i.object_key);
      await db.from("archived_images").delete().eq("user_id", e.user_id);
      await db.from("cloud_receipts").delete().eq("user_id", e.user_id);
      await db.from("archive_entitlements").update({ lapsed_at: null, lapse_warned_at: null }).eq("user_id", e.user_id);
      out.purged++;
    } catch (err) {
      console.error("[cloud-maintenance] purge", e.user_id, err);
      out.errors++;
    }
  }
  return json(out);
});

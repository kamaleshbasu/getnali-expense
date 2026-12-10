// Deletes the caller's account and every file they own or uploaded.
import { admin, caller, cors, json } from "../_shared/util.ts";
import { remove as removeArchived } from "../_shared/r2.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Use POST." }, 405);

  const user = await caller(req);
  if (!user) return json({ error: "Sign in first." }, 401);
  const db = admin();

  const paths = new Set<string>();
  const { data: ledger } = await db.from("ledgers").select("id").eq("owner_id", user.id).maybeSingle();
  if (ledger) {
    const { data } = await db.from("submissions").select("storage_path").eq("ledger_id", ledger.id);
    data?.forEach((r) => paths.add(r.storage_path));
  }
  const { data: mine } = await db.from("submissions").select("storage_path").eq("uploaded_by", user.id);
  mine?.forEach((r) => paths.add(r.storage_path));

  const list = [...paths];
  for (let i = 0; i < list.length; i += 100) {
    const { error } = await db.storage.from("submissions").remove(list.slice(i, i + 100));
    if (error) console.error("storage remove", error);
  }

  // Cloud archive objects in R2.
  const { data: archived } = await db.from("archived_images").select("object_key").eq("user_id", user.id);
  for (const r of archived ?? []) {
    try {
      await removeArchived(r.object_key);
    } catch (e) {
      console.error("r2 remove", e);
    }
  }

  // Cascades to profiles, ledgers, members, submissions and email_log.
  const { error } = await db.auth.admin.deleteUser(user.id);
  if (error) {
    console.error(error);
    return json({ error: "Could not delete the account." }, 500);
  }
  return json({ ok: true });
});

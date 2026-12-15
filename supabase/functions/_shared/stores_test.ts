// deno test supabase/functions/_shared/stores_test.ts
import { assertEquals } from "jsr:@std/assert@1";
import { appleNotificationTransaction, isLive } from "./stores.ts";

const future = new Date(Date.now() + 86_400_000);
const past = new Date(Date.now() - 86_400_000);

Deno.test("active until the paid period ends", () => {
  assertEquals(isLive({ status: "active", expiresAt: future }), true);
  assertEquals(isLive({ status: "active", expiresAt: past }), false);
});

Deno.test("grace and billing retry keep access; expired, revoked and pending don't", () => {
  assertEquals(isLive({ status: "grace", expiresAt: past }), true);
  assertEquals(isLive({ status: "billing_retry", expiresAt: past }), true);
  for (const s of ["expired", "revoked", "pending", "replaced"]) {
    assertEquals(isLive({ status: s, expiresAt: future }), false);
  }
});

Deno.test("reads the original transaction id from an Apple notification", () => {
  const b64 = (o: unknown) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const jws = (o: unknown) => `${b64({ alg: "ES256" })}.${b64(o)}.sig`;
  const payload = jws({ notificationType: "DID_RENEW", data: { signedTransactionInfo: jws({ originalTransactionId: "2000000123" }) } });
  assertEquals(appleNotificationTransaction(payload), "2000000123");
  assertEquals(appleNotificationTransaction("junk"), null);
});

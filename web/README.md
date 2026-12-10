# expenses.getnali.com

One-page Next.js site (static export) that invite emails link to.

```
npm install
npm run dev      # http://localhost:3000
npm run build    # static site in out/
```

Config: `NEXT_PUBLIC_APK_URL` (see `.env.example`). Default is
`https://github.com/kamaleshbasu/getnali-expense/releases/latest/download/nali-expenses.apk`.

## 1. Publish the APK

**GitHub Release (default)**

```
flutter build apk --release --dart-define-from-file=config/env.json
cp build/app/outputs/flutter-apk/app-release.apk nali-expenses.apk
gh release create v1.0.0 nali-expenses.apk --title "nali expenses 1.0.0"
```

`config/env.json` (copy of `config/env.example.json` with real Supabase values) is required; without it the APK runs local-only with no sign-in. If you ship via Shorebird, use `shorebird release android -- --dart-define-from-file=config/env.json` instead.

Always upload the file as `nali-expenses.apk` so the `/releases/latest/download/` link keeps working.

**R2 instead**

1. Create a bucket (e.g. `nali-downloads`), Settings → Public access → Custom domain → `dl.getnali.com`.
2. Upload `nali-expenses.apk`.
3. Set `NEXT_PUBLIC_APK_URL=https://dl.getnali.com/nali-expenses.apk` in the host's build env.

## 2. Host on Vercel

1. vercel.com → Add New → Project → import `kamaleshbasu/getnali-expense`.
2. Root Directory: `web`. Framework: Next.js (Vercel reads `output: "export"` and serves `out/`).
3. Env var `NEXT_PUBLIC_APK_URL` only if not using the GitHub Release default.
4. Deploy. Every push to `main` that touches `web/` redeploys.
5. Settings → Domains → add `expenses.getnali.com`. Vercel shows the CNAME target to use.

## 3. DNS for expenses.getnali.com (zone on Cloudflare)

In Cloudflare → getnali.com → DNS → Add record:

| Type | Name | Target | Proxy status |
|---|---|---|---|
| CNAME | `expenses` | `cname.vercel-dns.com` (or the exact value Vercel shows) | DNS only (grey cloud) |

Keep it grey-clouded so Vercel can issue the SSL certificate. It goes live in a few minutes;
check with `dig +short expenses.getnali.com`, and Vercel's Domains page turns green.

Resend already sends from `no-reply@expenses.getnali.com`. Its records sit on
`send.expenses` and `resend._domainkey.expenses`, so they don't clash with this CNAME.
If any other record already exists on exactly `expenses` (A, AAAA, TXT), remove or move it first,
since a CNAME can't share a name.

## 4. Invite emails

`lib/core/env.dart` and `supabase/functions/send-invite` now default `APP_LINK` to
`https://expenses.getnali.com`. Redeploy the function (`supabase functions deploy send-invite`),
and if `APP_LINK` is set as a secret, update it:

```
supabase secrets set APP_LINK=https://expenses.getnali.com
```

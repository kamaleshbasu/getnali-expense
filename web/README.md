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
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk nali-expenses.apk
gh release create v1.0.0 nali-expenses.apk --title "nali expenses 1.0.0"
```

Always upload the file as `nali-expenses.apk` so the `/releases/latest/download/` link keeps working.

**R2 instead**

1. Create a bucket (e.g. `nali-downloads`), Settings → Public access → Custom domain → `dl.getnali.com`.
2. Upload `nali-expenses.apk`.
3. Set `NEXT_PUBLIC_APK_URL=https://dl.getnali.com/nali-expenses.apk` in the host's build env.

## 2. Host the site

**Cloudflare Pages**

1. Workers & Pages → Create → Pages → Connect to Git → `kamaleshbasu/getnali-expense`.
2. Production branch `main`, root directory `web`, framework preset Next.js (Static HTML Export).
3. Build command `npm run build`, output directory `out`.
4. Env var `NODE_VERSION=22` (plus `NEXT_PUBLIC_APK_URL` if not using the default).
5. Deploy, then Custom domains → Add `expenses.getnali.com`.

**Vercel**

1. Add New → Project → import `kamaleshbasu/getnali-expense`.
2. Root directory `web`. Framework Next.js; Vercel reads `output: "export"` and serves `out/`.
3. Deploy, then Settings → Domains → add `expenses.getnali.com`.

## 3. DNS for expenses.getnali.com

| Host | Record | Name | Target | Proxy |
|---|---|---|---|---|
| Cloudflare Pages, zone on Cloudflare | CNAME | `expenses` | `<project>.pages.dev` | Proxied (created for you when you add the custom domain) |
| Vercel, zone on Cloudflare | CNAME | `expenses` | `cname.vercel-dns.com` (or the value Vercel shows) | DNS only (grey cloud) |
| Either, zone elsewhere | CNAME | `expenses` | as above | n/a |

SSL is issued automatically once the CNAME resolves (usually minutes). Check with
`dig +short expenses.getnali.com`.

Note: Resend already sends from `no-reply@expenses.getnali.com`. Its MX/TXT records sit on
`send.expenses` / `resend._domainkey.expenses` and do not clash with the `expenses` CNAME.

## 4. Invite emails

`lib/core/env.dart` and `supabase/functions/send-invite` now default `APP_LINK` to
`https://expenses.getnali.com`. Redeploy the function (`supabase functions deploy send-invite`),
and if `APP_LINK` is set as a secret, update it:

```
supabase secrets set APP_LINK=https://expenses.getnali.com
```

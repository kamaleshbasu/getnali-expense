# nali expenses

Flutter app (iOS + Android) that reads receipts with the user's own Claude, OpenAI or DeepSeek key and shows spending by month, category and currency.

## What it does

- **Capture:** camera, photo library (screenshots), or PDF/image files.
- **Extract:** one structured-output call to Claude (Messages API) or OpenAI (Responses API) returns merchant, date, currency, line items, tax lines, tip, discount and total. Totals are checked; mismatches and likely duplicates are flagged for review.
- **Store:** on-device SQLite (drift). Receipts never leave the phone except to the chosen AI provider, after explicit consent.
- **Currencies:** each receipt keeps its own currency. The dashboard shows a subtotal per currency plus a total in the user's base currency, using rates from [ExchangeRate-API's open endpoint](https://www.exchangerate-api.com/docs/free) (no key; refreshed at most hourly; attribution shown in-app).
- **Dashboard:** month picker, spend and tax tiles, per-currency subtotals, category donut, 6-month trend, top merchants.
- **Export:** .xlsx (Receipts, Items, By month, By category). Sent through the OS share sheet: any mail app (Gmail, Proton, Zoho, Apple Mail), Google Drive, Files, chat apps.
- **Sharing:** invite people by email. Their uploads go to Supabase Storage, tagged with who uploaded them. The owner's app reads them with the owner's key. Per-invitee default: accept automatically, or wait for the owner's approval (the owner gets a badge and an email from `notify-owner`, at most one every 30 minutes). The owner can override any receipt.
- **Exchange rates:** each receipt keeps the rate from the day it was entered, so its base-currency value doesn't move later.
- **Code push:** Shorebird release and patch workflows.

## Layout

```
lib/
  core/        theme (samipe tokens → Material 3), money, env, icons
  data/        drift database, repository, settings + secure key storage
  domain/      extraction schema/prompt/validation, spend summaries
  services/    LLM clients, extraction, FX, export, Supabase collaboration, sync
  features/    screens
supabase/
  migrations/  schema, RLS, triggers, storage bucket
  functions/   send-invite, delete-account
.github/workflows/  ci.yml, shorebird-release.yml, shorebird-patch.yml
```

## Run locally

```bash
cp config/env.example.json config/env.json   # fill in Supabase URL + publishable/anon key
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=config/env.json
```

Use JDK 21 for Android builds (JDK 17 also works; release lint tasks are skipped because AGP 9 lint crashes on older JDKs).

Without `config/env.json` the app runs local-only (no sign-in, no invites).

## Supabase setup

1. Apply `supabase/migrations/*.sql`.
2. Deploy the functions in `supabase/functions/`: `send-invite`, `notify-owner` and `delete-account` with JWT verification on; `send-login-code` and `send-password-reset` with it **off** (`--no-verify-jwt`; they are public and throttle themselves).
3. Edge function secrets: `RESEND_API_KEY`, `RESEND_FROM` (e.g. `nali expenses <no-reply@expenses.getnali.com>`, domain verified in Resend), `APP_LINK`.
4. Supabase never sends email for this app. `send-login-code` mints the 6-digit code with `auth.admin.generateLink` (no email, not rate-limited) and sends it through Resend; the app verifies it with `verifyOTP`. `send-password-reset` does the same with `generateLink({ type: "recovery" })`; the app verifies with `OtpType.recovery` and then sets the new password. Users can also sign in with email + password (`signInWithPassword`) once they have set one. Leave custom SMTP unconfigured and skip the Auth email templates.
5. All emails go through `supabase/functions/_shared/email.ts` (`renderEmail`): table layout, inline CSS, hidden preheader, theme accent bar, code block or button with paste-link fallback, plus a plain-text copy. Pick a theme by name (`primary` login, `purple` invites, `crimson` sensitive, `success` confirmations).

## Cloud archive (paid)

Receipt images for a chosen period move to Cloudflare R2 (Infrequent Access) and are removed from the phone; receipt data stays local. Restore is instant.

- Edge function `archive` (JWT on) issues 15-minute presigned PUT/GET URLs for keys under `<user_id>/<yyyy-mm>/<receipt_id>.<ext>` only, after checking `archive_entitlements`. It confirms each upload with a HEAD before the app deletes the local file. `delete-account` also removes the user's archived objects.
- Secrets: `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` (an R2 API token scoped to the one bucket, Object Read & Write), `R2_BUCKET`.
- Cloudflare: create the bucket and set its default storage class to **Infrequent Access**. No public access and no CORS needed (the app uploads directly, not a browser).
- Until payments exist, turn the feature on per user:
  `insert into archive_entitlements (user_id, active, plan) values ('<uuid>', true, 'beta') on conflict (user_id) do update set active = true;`
- Restoring stays allowed after the entitlement lapses.

## Shorebird

1. `shorebird init` (once, locally, logged in) → commits `shorebird.yaml` with the app id.
2. Repo secret `SHOREBIRD_TOKEN` from `shorebird login:ci`.
3. Repo secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY` for builds.
4. Actions → *Shorebird release* to cut a store build; *Shorebird patch* to push Dart-only fixes to it.

iOS releases additionally need signing (Apple Team ID, certificates, App Store Connect API key) on the runner.

## Tests

`flutter test` covers extraction parsing/validation, both LLM clients' request shapes, multi-currency summaries, the repository (duplicates, rejection, invitee origin) and the Excel export.

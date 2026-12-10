# nali expenses

Flutter app (iOS + Android) that reads receipts with the user's own Claude or OpenAI key and shows spending by month, category and currency.

## What it does

- **Capture:** camera, photo library (screenshots), or PDF/image files.
- **Extract:** one structured-output call to Claude (Messages API) or OpenAI (Responses API) returns merchant, date, currency, line items, tax lines, tip, discount and total. Totals are checked; mismatches and likely duplicates are flagged for review.
- **Store:** on-device SQLite (drift). Receipts never leave the phone except to the chosen AI provider, after explicit consent.
- **Currencies:** each receipt keeps its own currency. The dashboard shows a subtotal per currency plus a total in the user's base currency, using rates from [ExchangeRate-API's open endpoint](https://www.exchangerate-api.com/docs/free) (no key; refreshed at most hourly; attribution shown in-app).
- **Dashboard:** month picker, spend and tax tiles, per-currency subtotals, category donut, 6-month trend, top merchants.
- **Export:** .xlsx (Receipts, Items, By month, By category). Sent through the OS share sheet: any mail app (Gmail, Proton, Zoho, Apple Mail), Google Drive, Files, chat apps.
- **Sharing:** invite people by email. Their uploads go to Supabase Storage, tagged with who uploaded them. The owner's app reads them with the owner's key. Per-invitee default: accept or reject automatically; the owner can override any receipt.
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
2. Deploy the two functions in `supabase/functions/` (JWT verification on).
3. Edge function secrets: `RESEND_API_KEY`, `RESEND_FROM` (e.g. `nali expenses <no-reply@getnali.com>`, domain verified in Resend), `APP_LINK`.
4. Auth → Email: enable email OTP. In the **Magic Link** email template, include `{{ .Token }}` so users get a 6-digit code.
5. Auth → Rate limits / SMTP: point Supabase Auth's SMTP at Resend so sign-in emails aren't capped by the default sender.

## Shorebird

1. `shorebird init` (once, locally, logged in) → commits `shorebird.yaml` with the app id.
2. Repo secret `SHOREBIRD_TOKEN` from `shorebird login:ci`.
3. Repo secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY` for builds.
4. Actions → *Shorebird release* to cut a store build; *Shorebird patch* to push Dart-only fixes to it.

iOS releases additionally need signing (Apple Team ID, certificates, App Store Connect API key) on the runner.

## Tests

`flutter test` covers extraction parsing/validation, both LLM clients' request shapes, multi-currency summaries, the repository (duplicates, rejection, invitee origin) and the Excel export.

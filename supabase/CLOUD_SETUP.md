# Cloud plan setup (v1.3.0)

Cloud is sold only through the App Store and Google Play. Two monthly tiers in
one subscription group:

| Product id | Storage | Price (US) |
|---|---|---|
| `cloud_5gb_monthly` | 5 GB | US$2.99 |
| `cloud_20gb_monthly` | 20 GB | US$5.99 |

The ids must match in App Store Connect, Play Console and `public.cloud_plans`.

## 1. App Store Connect

1. Sign the **Paid Apps** agreement and fill in tax and banking details.
2. **Subscriptions → Create group** "Cloud". Add both products to the group, with
   20 GB ranked above 5 GB so upgrades take effect straight away and downgrades
   wait until renewal.
3. **Users and Access → Integrations → In-App Purchase**: create a key and note its
   **Key ID**, the **Issuer ID** and the `.p8` file.
4. **App Information → App Store Server Notifications**, for both Production and
   Sandbox, set Version 2 and the URL:
   `https://<project>.supabase.co/functions/v1/store-notifications?key=<STORE_WEBHOOK_KEY>`
5. In Xcode, add the **In-App Purchase** capability.

## 2. Google Play Console

1. Set up a **payments profile** (merchant account).
2. **Monetize → Subscriptions**: create `cloud_5gb_monthly` and `cloud_20gb_monthly`,
   each with one auto-renewing monthly base plan.
3. **Google Cloud**: create a service account and a JSON key. In Play Console,
   go to **Users and permissions** and invite the service account with "View financial data"
   and "Manage orders and subscriptions".
4. **Real-time developer notifications**: create a Pub/Sub topic, grant
   `google-play-developer-notifications@system.gserviceaccount.com` the Publisher
   role, and add a **push** subscription to
   `https://<project>.supabase.co/functions/v1/store-notifications?key=<STORE_WEBHOOK_KEY>`.
   Put the topic name under Monetization setup.
5. Add licence testers so test purchases are free.

## 3. Supabase

Add these Edge Function secrets yourself (Dashboard → Edge Functions → Secrets).
Don't paste them in chat.

| Secret | Value |
|---|---|
| `APPLE_ISSUER_ID` | Issuer ID |
| `APPLE_KEY_ID` | Key ID |
| `APPLE_PRIVATE_KEY` | contents of the `.p8` file |
| `APPLE_BUNDLE_ID` | the iOS bundle id |
| `GOOGLE_SERVICE_ACCOUNT_JSON` | the whole JSON key |
| `ANDROID_PACKAGE_NAME` | the Android application id |
| `STORE_WEBHOOK_KEY` | a long random string (also used in the two URLs above) |
| `CRON_SECRET` | another long random string |

Then:

```sh
supabase db push                                   # 20261214120000_cloud_sync.sql
supabase functions deploy verify-purchase archive
supabase functions deploy store-notifications cloud-maintenance --no-verify-jwt
```

Schedule the daily clean-up (Dashboard → Integrations → Cron, which enables
`pg_cron` and `pg_net`): a daily HTTP POST to
`https://<project>.supabase.co/functions/v1/cloud-maintenance` with the header
`x-cron-secret: <CRON_SECRET>`.

## How it behaves

- **Buying:** the app sends the purchase to `verify-purchase`. That function checks
  it with Apple or Google and sets `archive_entitlements`. A purchase can only
  unlock one account.
- **Renewals, cancellations, refunds:** the stores call `store-notifications`. The
  subscription is always re-read from the store before anything changes.
- **Quota:** images count towards the limit (records are tiny and don't).
  Uploads past the limit get a 413. Records still sync, and the app offers 20 GB.
- **Lapse:** sync stops, and the phone keeps everything. 23 days later there's an
  email warning. At 30 days, the cloud copy (images and records) is deleted.
- **Beta access by hand:** an `archive_entitlements` row with `store = 'manual'`
  isn't touched by the store checks.

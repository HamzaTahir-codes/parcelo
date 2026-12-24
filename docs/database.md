# Database

Parcelo's data lives in the Supabase project "Parcelo". The schema is written as SQL migrations in
`supabase/migrations/`. They run in filename order, and each file runs once.

| File | What it holds | Features |
|---|---|---|
| `…120000_foundation.sql` | regions, app_settings, profiles, staff_roles, addresses, notification_preferences, notifications, device_tokens, audit_log | S49–S59, A11, A18–A20, M |
| `…120100_vendors_catalogue.sql` | vendors, vendor_members, vendor_private, vendor_payout_accounts, vendor_documents, vendor_decisions, vendor_followers, saved_replies, categories, category_attributes, products, product_images, product_variants, commission_rules | V1–V15, A3–A5, S5–S26 |
| `…120200_shopping_orders.sql` | cart_items, wishlists, wishlist_items, stock_alerts, recently_viewed, coupons, orders, parcels, parcel_events, order_items, stock_holds, coupon_redemptions | S17, S27–S42, V16–V20, P8, P9 |
| `…120300_after_sale.sql` | returns, refunds, support_cases, case_messages, conversations, messages, reviews, review_reports, listing_reports | S43–S48, S29, V18–V21, A6, A7 |
| `…120400_money_admin.sql` | ledger_entries, payout_runs, payouts, home_sections, email_templates | V22, A12, A15, A17 |
| `…120500_storage_realtime.sql` | 7 storage buckets and their rules; realtime for messages, parcels, notifications | S18, S46, S42, V3 |

## Applying them

Claude can't apply migrations: the app holds only the publishable key. Apply them one of two ways.

**SQL Editor (simplest).** In the Supabase dashboard, open SQL Editor. Paste each file in order, from
`120000` to `120500`, and run it. Run each file once only: running one again fails because its tables
already exist.

**Supabase CLI.** This keeps track of which files have been applied:

```
npx supabase login
npx supabase link --project-ref <project ref, from the project URL>
npx supabase db push
```

After applying, make yourself an admin. In SQL Editor, using your user id from Authentication → Users:

```sql
insert into public.staff_roles (user_id, role) values ('<your user id>', 'admin');
```

## Rules for new migrations

- Add a new file named `YYYYMMDDHHMMSS_name.sql`. Never edit a file that has already been applied.
- **Row-level security is on for every table.** Supabase gives `anon` and `authenticated` every right on
  new tables. So each migration also revokes insert, update and delete, then grants back only the columns
  people may write. Rights that are left out can't be used, even when a policy would allow the row.
- Helper functions go in the `private` schema, which the Data API doesn't expose. They are
  `security definer` with `search_path = ''`, and every name in them is schema-qualified.
- Staff checks are `private.is_staff()`, `is_admin()` and `has_staff_role('reviewer' | 'support' |
  'finance')`; admin implies every role. Store checks are `is_vendor_member(id)` and `is_vendor_manager(id)`.
- `private.is_trusted()` is true for the service role, meaning Edge Functions. Status guards let it make
  moves that people can't, such as approving a store or putting a product live.
- Money is `numeric(12,2)` next to a `char(3)` currency, and maps to `Parcelo.Core.Models.Money` in the app.
  Rates are `numeric(5,4)` (0.1200 = 12%).
- Written only by Edge Functions: orders, order items, stock holds, coupon redemptions, refunds, the
  ledger, payouts, payout accounts and notifications. People can read the rows that are theirs.
- Settings that change without a release are in `app_settings`: payout hold (7 days), stock hold
  (15 minutes), return window, and the store's reply time.

## What the rules guarantee

These were checked by running every migration on a local Postgres (PGlite) with stand-ins for Supabase's
`auth` and `storage`, then acting as different people:

- A store can't approve itself, set its own rating, or put a product live without a reviewer.
- A store sees its own parcels and their items, but not the shopper's whole order or payment details.
- A parcel can't be marked shipped without a tracking number, and it can't go back a step. Each step adds
  to the timeline, and the order completes when every parcel is delivered or cancelled.
- The same checkout can't create two orders: `idempotency_key` is unique (P8).
- Only buyers of a delivered item can review it, once. The store can reply but can't change the stars.
  Ratings on products and stores update themselves.
- Returns are open only for delivered items inside the return window. Shoppers can't mark their own
  return refunded.
- Tax numbers, phone numbers and dates of birth are in `vendor_private`, which only the store's managers
  and reviewers can read.
- Files can be uploaded only into your own folder, or your store's folder.

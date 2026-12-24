# Decisions

Answers to the feature list's "Decisions needed before the build", taken from Hamza's comments on the
[feature list Doc](https://claude.ai/artifact/SHmcGWAE6fQUooCV58Qp8D) (23 December 2026). In the Doc they
still sit as suggestions waiting to be accepted.

| Question | Answer | What it means for the build |
|---|---|---|
| Which countries launch first? | Probably Europe and the US. The European countries are not named yet. | Region, currency, tax and language must be data, not code. Don't hard-code USD or one country. |
| Real name, logo, brand colours? | None decided. "Parcelo" is a working name. | Keep the name, logo and colours behind one theme and one app-name setting so they can be swapped. |
| Commission? Does it vary? | 12% by default. Admins can change it per country (as well as per category and per vendor, A14). | Commission is a setting resolved vendor → category → country → default. |
| Who delivers? | Vendors deliver and give a tracking number for each order. | No courier integration at launch. Vendor enters carrier and tracking number; tracking screens show that. |
| Payout wait after delivery? | 7 days, as in the design. | Payout hold is a setting, default 7 days after delivery. |
| Cash on delivery? | Probably not. | Leave COD out of launch. S37 lists it; treat it as later. |
| Legal review done? | No, still to do. | Seller verification, returns and privacy rules for each launch country are unconfirmed. Flag anything legal as provisional. |

## Stack

- 24 December 2026: the app is built completely in .NET MAUI with native XAML (see `architecture.md`).
  The stack proposed on 23 December is dropped.

- 24 December 2026: the server side is **Supabase** (project "Parcelo", Free plan), used directly from the
  app. No ASP.NET Core API. Server logic goes in Supabase Edge Functions.
- No automated tests; Hamza tests by hand. Claude only builds, for Android only, and never deploys.

## Still open

- Payment provider, email, SMS and push providers (they run from Supabase Edge Functions).
- Which European countries, and so which languages, currencies and payment methods.
- Real brand.

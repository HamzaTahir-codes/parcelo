<!-- Exported from the Claude Doc "Marketplace app feature list" (https://claude.ai/artifact/SHmcGWAE6fQUooCV58Qp8D), rev 20, on 2026-12-24. The Doc is the source of truth: re-export if it changes. Answers to "Decisions needed" are in decisions.md. -->
# Marketplace app feature list

2026-12-23 · @Hamza

## Scope

The app is one marketplace with three roles: shoppers who buy, vendors who sell after approval, and admins who run it. Every feature below has an ID, and the last column names the screen that shows it in the [app design](https://claude.ai/artifact/JY9NKjiqETtDzA3xYGTi8q).
- **Launch** features are needed on day one. **Later** features are designed now so they fit, and can ship after launch.
- “Parcelo” is a working name, and prices are in US dollars. Both are placeholders.
- Vendors and admins use the same app as shoppers, switched by role. Admins also get a desktop console, because document review is slow on a phone.

## What the research changed in the design

Most large shopping apps get the same basics wrong, so the design fixes those first.

| Finding | Design decision |
|---|---|
| 90% of leading apps lack a submit button beside search ([Baymard](https://baymard.com/blog/mobile-app-ux-trends)) | A yellow search button sits beside every search field |
| 33% drop the query on the results page (same study) | The query stays in the field and can be edited |
| 40% hide the path to all categories (same study) | Categories has its own tab in the bottom bar |
| 76% run oversized homepage ads (same study) | One slim deals strip, then products |
| 80% don’t support pinch to zoom on product photos (same study) | Zoom is a launch requirement for product photos |
| 17% of US shoppers abandoned an order because checkout was too long ([Baymard](https://baymard.com/research-articles/ecommerce-checkout-usability-report-and-benchmark)) | One checkout page with saved details; total cost shown in the cart |
| Apps with account creation must let people start deletion in the app ([Apple](https://developer.apple.com/news/?id=12m75xbj), [Google](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en-AU)) | Delete account is in Privacy, with no call or email needed |
| US and EU rules require marketplaces to verify certain sellers ([FTC](https://www.ftc.gov/INFORMAct), [CCPC](https://ccpc.ie/business/?p=47480)) | The vendor application collects ID, tax and bank details before review |
| Android advises a cold start under 500 ms ([Android](https://developer.android.com/studio/profile/measuring-performance)) | Speed targets in the platform section are set against this |

## Shopper features

### Getting in

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S1 | Browse as a guest | Shop and check out without an account | Launch | Welcome |
| S2 | Region, language and currency | Detected, then confirmed by the shopper | Launch | Welcome |
| S3 | Sign up and sign in | Phone, email, Apple, Google or passkey | Launch | Sign in |
| S4 | One-time code | Autofills from SMS, with resend and change number | Launch | Verify code |
| S5 | Forgotten password | Reset link by email | Launch | Sign in, Password reset email |
| S6 | Interests | Pick topics to shape the first home feed; can be skipped | Later | Interests |
| S7 | Notification request | Explains the benefit before the system prompt | Launch | Interests |

### Finding products

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S8 | Home feed | Deals strip, buy again, recommendations, stores | Launch | Home |
| S9 | Category browsing | All categories, with subcategories beside them | Launch | Categories |
| S10 | Search suggestions | Recent, popular, category and store matches | Launch | Search suggestions |
| S11 | Typo and synonym handling | Corrects the query and says so | Launch | Search results |
| S12 | Camera and barcode search | Find a product from a photo or its code | Later | Camera search |
| S13 | Voice search | Speak a query from the search field | Later | Search suggestions |
| S14 | Results | Query kept, result count, sort, quick filters | Launch | Search results |
| S15 | Filters | Price, rating, brand, size, colour, delivery, stock, with a live count | Launch | Filters |
| S16 | Deals | Timed offers with stock left | Launch | Deals |
| S17 | Recently viewed and buy again | Fast return to known products | Launch | Home, Orders |

### Deciding

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S18 | Product gallery | Swipe, thumbnails, video, pinch and double-tap zoom | Launch | Product |
| S19 | Variants | Size and colour, with sold-out options marked | Launch | Product |
| S20 | Price and delivery promise | Total cost signals and an arrival date by address | Launch | Product |
| S21 | Specifications and description | Expandable sections, not side tabs | Launch | Product |
| S22 | Ratings and reviews | Breakdown, photos, filters, verified purchase label | Launch | Reviews |
| S23 | Questions and answers | Ask the vendor or past buyers | Later | Questions |
| S24 | Size guide | Chart plus fit feedback | Launch | Size guide |
| S25 | Compare | Up to three products side by side | Later | Compare |
| S26 | Vendor store page | Follow, rating, policies, verified business details | Launch | Store |
| S27 | Wishlists | Several lists, price drop alerts, sharing | Launch | Wishlist |
| S28 | Back-in-stock alert | One tap to be told by push or email | Launch | Out of stock |
| S29 | Share and report | Share a link; report a listing or store | Launch | Product |

### Buying

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S30 | Cart by vendor | Items grouped by store, each with its own delivery | Launch | Cart |
| S31 | Quantity, save for later, remove with undo | Changes apply at once | Launch | Cart |
| S32 | Full cost up front | Delivery, tax and discounts before checkout | Launch | Cart |
| S33 | Coupons and gift cards | Best coupon suggested, eligibility explained | Launch | Coupons, Wallet |
| S34 | One-page checkout | Address, delivery, payment and review together | Launch | Checkout |
| S35 | Address lookup | Type to find; map pin; delivery notes | Launch | Address |
| S36 | Delivery options | Standard, express, pickup point, time slot | Launch | Delivery options |
| S37 | Payment methods | Card, Apple Pay, Google Pay, wallet, instalments, cash on delivery | Launch | Payment |
| S38 | Failed payment recovery | Cart kept, reason shown, other methods offered | Launch | Payment failed |
| S39 | Confirmation | Order number, split deliveries, optional account creation | Launch | Order placed |

### After buying

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S40 | Order history | Search, filter by status, reorder | Launch | Orders |
| S41 | Order detail | Items, costs, invoice, cancel or change before packing | Launch | Order detail |
| S42 | Live tracking | Map, timeline, courier contact, arrival window | Launch | Tracking |
| S43 | Returns and exchanges | Reason, photos, refund or exchange, pickup or drop-off | Launch | Return request |
| S44 | Refund status | Stages, amount, method, expected date | Launch | Refund status |
| S45 | Write a review | Stars, photos, fit | Launch | Write a review |
| S46 | Message the vendor | Chat attached to an order or product | Launch | Chat |
| S47 | Help centre | Order-aware topics, search, contact options | Launch | Help |
| S48 | Support tickets and disputes | Case history; admin steps in if the vendor doesn’t resolve it | Launch | Support case |

### Account

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| S49 | Account home | Every account area on one page | Launch | Account |
| S50 | Profile | Name, photo, contact details | Launch | Profile |
| S51 | Address book | Several addresses with a default | Launch | Addresses |
| S52 | Wallet | Store credit, gift cards, history | Later | Wallet |
| S53 | Rewards and referrals | Points, tiers, invite a friend | Later | Rewards |
| S54 | Notification inbox | Orders, offers and account messages | Launch | Notifications |
| S55 | Message preferences | Choose push, email or SMS per topic | Launch | Message preferences |
| S56 | App settings | Language, currency, dark mode, text size, data saver | Launch | Settings |
| S57 | Security | Passkey, two-step sign-in, active devices | Launch | Security |
| S58 | Privacy | Data download, ad choices, delete account | Launch | Privacy |
| S59 | Repeat deliveries | Skip, pause or cancel in the app | Later | Repeat deliveries |

## Vendor features

A vendor can’t sell until an admin approves the application.

### Joining

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| V1 | Sell on the app | Fees, requirements and time needed, before starting | Launch | Sell with us |
| V2 | Business details | Individual or company, registration, address, contact | Launch | Apply 1: Business |
| V3 | Identity and documents | ID, registration and tax papers, with photo checks | Launch | Apply 2: Documents |
| V4 | Payout account | Bank account and tax number, checked by the payment provider | Launch | Apply 3: Payouts |
| V5 | Store setup | Name, logo, categories, shipping origin, policies | Launch | Apply 4: Store |
| V6 | Save and resume | Leave at any step; a reminder email brings them back | Launch | Apply 1: Business |
| V7 | Application status | Stages, expected decision date, what to do while waiting | Launch | Application in review |
| V8 | Changes requested | Shows only what to fix, with the reviewer’s note | Launch | Changes requested |
| V9 | First steps | Checklist from approval to first sale | Launch | Vendor home |

### Selling

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| V10 | Vendor home | Tasks due today, sales, stock alerts | Launch | Vendor home |
| V11 | Product list | Live, draft, in review, rejected, out of stock | Launch | Products |
| V12 | Add a product | Photos, title, category, attributes, price, preview | Launch | Add product |
| V13 | Variants | Stock, price and SKU per combination | Launch | Variants |
| V14 | Bulk import | CSV upload with row-level errors | Launch | Bulk import |
| V15 | Inventory | Low-stock limits and quick updates | Launch | Inventory |
| V16 | Orders | New, packing, shipped, late; bulk print | Launch | Vendor orders |
| V17 | Fulfil an order | Accept, pack, buy a label, hand over, part-ship | Launch | Fulfil order |
| V18 | Returns | Approve, inspect, refund or contest | Launch | Vendor returns |
| V19 | Customer messages | Saved replies and reply time | Launch | Chat |
| V20 | Promotions | Coupons, sales, bundles, free delivery | Launch | Promotions, Create coupon |
| V21 | Reviews | Reply, report, spot trends | Launch | Vendor reviews |

### Money and running the store

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| V22 | Payouts | Balance, next payout, fees per order, statements | Launch | Payouts |
| V23 | Sales insights | Sales, visits, conversion, top products | Launch | Insights |
| V24 | Store health | Late shipping, cancellations, returns, with limits | Launch | Store health |
| V25 | Team | Staff accounts with roles | Later | Team |
| V26 | Store settings | Shipping zones, returns policy, opening hours, holiday mode | Launch | Store settings |
| V27 | Close the store | Finish open orders, final payout, export data | Launch | Store settings |

## Admin features

Admins see the oldest waiting work first, and every decision is logged.

### Approvals and safety

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| A1 | Admin home | Sales today, waiting work, system alerts | Launch | Admin home |
| A2 | Approval queue | Vendors, products, payout changes; sorted by wait | Launch | Approvals |
| A3 | Vendor review | Documents, automatic checks, risk notes | Launch | Vendor review |
| A4 | Decision | Approve, ask for changes, or reject with a reason that is emailed | Launch | Vendor decision |
| A5 | Product review | Check listings against rules; bulk approve | Launch | Product review |
| A6 | Review moderation | Reported reviews and photos | Launch | Review moderation |
| A7 | Disputes | Both sides, evidence, refund decision | Launch | Dispute |
| A8 | Suspend a vendor or user | Pause sales, hold payouts, notify | Launch | User |

### Operations

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| A9 | Orders | Search every order; cancel, refund, reassign | Launch | All orders |
| A10 | People | Shoppers, vendors and staff; account detail | Launch | People, User |
| A11 | Categories and attributes | Tree, required fields, order | Launch | Category setup |
| A12 | Home and banners | Schedule home sections by region | Launch | Home content |
| A13 | Campaigns | Push, email and SMS to a chosen audience | Later | Campaign |

### Money and control

| ID | Feature | What it does | Release | Screen |
|---|---|---|---|---|
| A14 | Commission and fees | Default, per category, per vendor | Launch | Commission |
| A15 | Payout runs | Review, hold, release, retry failures | Launch | Payout run |
| A16 | Reports | Sales, vendors, refunds, tax; export | Launch | Reports |
| A17 | Email templates | Edit, preview, test, translate | Launch | Email templates, Edit email |
| A18 | Roles and activity log | Least access per role; who did what | Launch | Roles and log |
| A19 | Platform settings | Payments, tax, shipping, regions, maintenance mode | Launch | Platform settings |
| A20 | Desktop console | The same tools with room for documents and tables | Launch | Desktop overview, Desktop vendor review |

## Email, push and SMS

Each event sends one message on the channel that fits, so people aren’t told the same thing three times. Order and security messages always send. Marketing needs consent and carries an unsubscribe link.

| ID | Event | Goes to | Email | Push | SMS |
|---|---|---|---|---|---|
| M1 | Verify email | New user | Yes | No | No |
| M2 | Sign-in code | User | Fallback | No | Yes |
| M3 | Password reset | User | Yes | No | No |
| M4 | New device sign-in | User | Yes | Yes | No |
| M5 | Order confirmed | Shopper | Yes | Yes | No |
| M6 | Payment failed | Shopper | Yes | Yes | No |
| M7 | Order shipped | Shopper | Yes | Yes | No |
| M8 | Out for delivery | Shopper | No | Yes | Optional |
| M9 | Delivered, review request | Shopper | Yes | Yes | No |
| M10 | Return and refund updates | Shopper | Yes | Yes | No |
| M11 | Cart reminder | Shopper with consent | Yes | Yes | No |
| M12 | Price drop, back in stock | Shopper who asked | Yes | Yes | No |
| M13 | Application received | Vendor | Yes | No | No |
| M14 | Changes requested | Vendor | Yes | Yes | No |
| M15 | Approved or rejected | Vendor | Yes | Yes | No |
| M16 | New order | Vendor | Yes | Yes | No |
| M17 | Late shipping warning | Vendor | Yes | Yes | No |
| M18 | Low stock | Vendor | Daily summary | Yes | No |
| M19 | Payout sent or failed | Vendor | Yes | Yes | No |
| M20 | New application waiting | Admin | Daily summary | Yes | No |
| M21 | Dispute opened | Admin, vendor | Yes | Yes | No |

## Platform requirements

A design can make an app feel fast, but only engineering can keep it fast. These targets give the build team something to test against. They are proposals, except where a source is linked.

| ID | Area | Requirement |
|---|---|---|
| P1 | Start-up | Cold start under 500 ms on Android ([Android guidance](https://developer.android.com/studio/profile/measuring-performance)); home shows cached content first |
| P2 | Loading | Placeholders match the final layout, so nothing jumps |
| P3 | Taps | Visible response within 100 ms; cart, wishlist and follow update at once and undo if the server refuses |
| P4 | Scrolling | No dropped frames on a mid-range phone; long lists draw only what is on screen |
| P5 | Images | Sized for the device, modern formats, low-resolution preview first; full size only on zoom |
| P6 | App size | Two font families, vector icons, no animation libraries |
| P7 | Offline | Browse recent pages and the cart offline; changes sync on reconnect |
| P8 | Traffic peaks | Catalogue pages served from cache; checkout protected by a queue; orders can’t be submitted twice |
| P9 | Stock | Held for 15 minutes once payment starts, then released |
| P10 | Accessibility | WCAG 2.2 AA; text contrast 4.5:1; touch targets at least 44 pt; screen reader labels |
| P11 | Text size and direction | Layouts hold at 200% text; mirrored for Arabic, Hebrew and Urdu |
| P12 | Screen sizes | Small phone to tablet, portrait and landscape |
| P13 | Dark mode | Follows the device, with an override |
| P14 | Payment security | Card details handled by the payment provider, never stored by the app |
| P15 | Account security | Passkeys, two-step sign-in for vendors and admins, rate-limited codes |
| P16 | Fraud | Order risk score, payout hold after bank changes, device checks |
| P17 | Privacy | Consent record, data download, deletion, retention limits |
| P18 | Monitoring | Crash, speed and checkout funnel dashboards with alerts |
| P19 | Release safety | Feature switches, staged rollout, forced update screen, maintenance screen |

## Decisions needed before the build

- Which countries launch first? This sets tax, payment methods, seller checks and languages.
- What are the real name, logo and brand colours?
- What commission does the marketplace take, and does it vary by category? The design uses 12% as a placeholder.
- Who delivers: vendors, a courier partner, or the marketplace?
- How long do vendors wait for a payout after delivery? The design uses 7 days.
- Is cash on delivery needed? It changes fraud checks and courier contracts.
- Has a lawyer reviewed seller verification, consumer returns and privacy for each launch country?

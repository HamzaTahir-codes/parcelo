# Design files

Local export of the Design canvas **Marketplace app design** (https://claude.ai/artifact/JY9NKjiqETtDzA3xYGTi8q), version `1798113208-7a4f`, exported 2026-12-24. The canvas is the source of truth; re-export if it changes.

Each `*.dc.html` is one artboard: static HTML with inline styles. Read it for layout, copy, colours and states; links between artboards (`href="X.dc.html"`) show the navigation. They do not run outside the canvas (`support.js` is not included). `canvas.json` is the canvas index (pages, frame sizes, titles).

Tokens and components are summarised in [../design-system.md](../design-system.md).

## Feature to screen

| ID | Feature | Release | Design file |
|---|---|---|---|
| S1 | Browse as a guest | Launch | `Welcome.dc.html` |
| S2 | Region, language and currency | Launch | `Welcome.dc.html` |
| S3 | Sign up and sign in | Launch | `SignIn.dc.html` |
| S4 | One-time code | Launch | `VerifyCode.dc.html` |
| S5 | Forgotten password | Launch | `SignIn.dc.html`, `EmailReset.dc.html` |
| S6 | Interests | Later | `Interests.dc.html` |
| S7 | Notification request | Launch | `Interests.dc.html` |
| S8 | Home feed | Launch | `Main.dc.html` |
| S9 | Category browsing | Launch | `Categories.dc.html` |
| S10 | Search suggestions | Launch | `SearchSuggest.dc.html` |
| S11 | Typo and synonym handling | Launch | `SearchResults.dc.html` |
| S12 | Camera and barcode search | Later | `CameraSearch.dc.html` |
| S13 | Voice search | Later | `SearchSuggest.dc.html` |
| S14 | Results | Launch | `SearchResults.dc.html` |
| S15 | Filters | Launch | `Filters.dc.html` |
| S16 | Deals | Launch | `Deals.dc.html` |
| S17 | Recently viewed and buy again | Launch | `Main.dc.html`, `Orders.dc.html` |
| S18 | Product gallery | Launch | `Product.dc.html` |
| S19 | Variants | Launch | `Product.dc.html` |
| S20 | Price and delivery promise | Launch | `Product.dc.html` |
| S21 | Specifications and description | Launch | `Product.dc.html` |
| S22 | Ratings and reviews | Launch | `ProductReviews.dc.html` |
| S23 | Questions and answers | Later | `Questions.dc.html` |
| S24 | Size guide | Launch | `SizeGuide.dc.html` |
| S25 | Compare | Later | `Compare.dc.html` |
| S26 | Vendor store page | Launch | `Store.dc.html` |
| S27 | Wishlists | Launch | `Wishlist.dc.html` |
| S28 | Back-in-stock alert | Launch | `OutOfStock.dc.html` |
| S29 | Share and report | Launch | `Product.dc.html` |
| S30 | Cart by vendor | Launch | `Cart.dc.html` |
| S31 | Quantity, save for later, remove with undo | Launch | `Cart.dc.html` |
| S32 | Full cost up front | Launch | `Cart.dc.html` |
| S33 | Coupons and gift cards | Launch | `Coupons.dc.html`, `Wallet.dc.html` |
| S34 | One-page checkout | Launch | `Checkout.dc.html` |
| S35 | Address lookup | Launch | `AddressForm.dc.html` |
| S36 | Delivery options | Launch | `DeliverySlot.dc.html` |
| S37 | Payment methods | Launch | `PaymentMethods.dc.html` |
| S38 | Failed payment recovery | Launch | `PaymentFailed.dc.html` |
| S39 | Confirmation | Launch | `OrderPlaced.dc.html` |
| S40 | Order history | Launch | `Orders.dc.html` |
| S41 | Order detail | Launch | `OrderDetail.dc.html` |
| S42 | Live tracking | Launch | `Tracking.dc.html` |
| S43 | Returns and exchanges | Launch | `ReturnRequest.dc.html` |
| S44 | Refund status | Launch | `RefundStatus.dc.html` |
| S45 | Write a review | Launch | `WriteReview.dc.html` |
| S46 | Message the vendor | Launch | `ChatSeller.dc.html` |
| S47 | Help centre | Launch | `Help.dc.html` |
| S48 | Support tickets and disputes | Launch | `SupportTicket.dc.html` |
| S49 | Account home | Launch | `Account.dc.html` |
| S50 | Profile | Launch | `ProfileEdit.dc.html` |
| S51 | Address book | Launch | `Addresses.dc.html` |
| S52 | Wallet | Later | `Wallet.dc.html` |
| S53 | Rewards and referrals | Later | `Rewards.dc.html` |
| S54 | Notification inbox | Launch | `Notifications.dc.html` |
| S55 | Message preferences | Launch | `NotificationPrefs.dc.html` |
| S56 | App settings | Launch | `Settings.dc.html` |
| S57 | Security | Launch | `Security.dc.html` |
| S58 | Privacy | Launch | `Privacy.dc.html` |
| S59 | Repeat deliveries | Later | `Subscriptions.dc.html` |
| V1 | Sell on the app | Launch | `SellIntro.dc.html` |
| V2 | Business details | Launch | `ApplyBusiness.dc.html` |
| V3 | Identity and documents | Launch | `ApplyDocuments.dc.html` |
| V4 | Payout account | Launch | `ApplyPayouts.dc.html` |
| V5 | Store setup | Launch | `ApplyStore.dc.html` |
| V6 | Save and resume | Launch | `ApplyBusiness.dc.html` |
| V7 | Application status | Launch | `VendorInReview.dc.html` |
| V8 | Changes requested | Launch | `VendorChanges.dc.html` |
| V9 | First steps | Launch | `VendorHome.dc.html` |
| V10 | Vendor home | Launch | `VendorHome.dc.html` |
| V11 | Product list | Launch | `VendorProducts.dc.html` |
| V12 | Add a product | Launch | `ProductAdd.dc.html` |
| V13 | Variants | Launch | `ProductVariants.dc.html` |
| V14 | Bulk import | Launch | `BulkImport.dc.html` |
| V15 | Inventory | Launch | `Inventory.dc.html` |
| V16 | Orders | Launch | `VendorOrders.dc.html` |
| V17 | Fulfil an order | Launch | `VendorOrder.dc.html` |
| V18 | Returns | Launch | `VendorReturns.dc.html` |
| V19 | Customer messages | Launch | `ChatSeller.dc.html` |
| V20 | Promotions | Launch | `VendorPromos.dc.html`, `PromoCreate.dc.html` |
| V21 | Reviews | Launch | `VendorReviews.dc.html` |
| V22 | Payouts | Launch | `VendorPayouts.dc.html` |
| V23 | Sales insights | Launch | `VendorInsights.dc.html` |
| V24 | Store health | Launch | `VendorHealth.dc.html` |
| V25 | Team | Later | `VendorTeam.dc.html` |
| V26 | Store settings | Launch | `VendorSettings.dc.html` |
| V27 | Close the store | Launch | `VendorSettings.dc.html` |
| A1 | Admin home | Launch | `AdminHome.dc.html` |
| A2 | Approval queue | Launch | `AdminQueue.dc.html` |
| A3 | Vendor review | Launch | `AdminVendorReview.dc.html` |
| A4 | Decision | Launch | `AdminDecision.dc.html` |
| A5 | Product review | Launch | `AdminProducts.dc.html` |
| A6 | Review moderation | Launch | `AdminReviews.dc.html` |
| A7 | Disputes | Launch | `AdminDispute.dc.html` |
| A8 | Suspend a vendor or user | Launch | `AdminUser.dc.html` |
| A9 | Orders | Launch | `AdminOrders.dc.html` |
| A10 | People | Launch | `AdminPeople.dc.html`, `AdminUser.dc.html` |
| A11 | Categories and attributes | Launch | `AdminCategories.dc.html` |
| A12 | Home and banners | Launch | `AdminContent.dc.html` |
| A13 | Campaigns | Later | `AdminCampaign.dc.html` |
| A14 | Commission and fees | Launch | `AdminCommission.dc.html` |
| A15 | Payout runs | Launch | `AdminPayouts.dc.html` |
| A16 | Reports | Launch | `AdminReports.dc.html` |
| A17 | Email templates | Launch | `AdminEmails.dc.html`, `AdminEmailEditor.dc.html` |
| A18 | Roles and activity log | Launch | `AdminRoles.dc.html` |
| A19 | Platform settings | Launch | `AdminSettings.dc.html` |
| A20 | Desktop console | Launch | `DeskOverview.dc.html`, `DeskVendorReview.dc.html` |

## All artboards by canvas page

### Shopper

- `Main.dc.html` Home (390×1551)
- `Welcome.dc.html` Welcome (390×844)
- `SignIn.dc.html` Sign in (390×844)
- `VerifyCode.dc.html` Verify code (390×844)
- `Interests.dc.html` Interests (390×844)
- `Categories.dc.html` Categories (390×855)
- `SearchSuggest.dc.html` Search suggestions (390×844)
- `SearchResults.dc.html` Search results (390×1054)
- `Filters.dc.html` Filters (390×1114)
- `CameraSearch.dc.html` Camera search (390×844)
- `Deals.dc.html` Deals (390×1305)
- `Product.dc.html` Product (390×2300)
- `ProductReviews.dc.html` Reviews (390×992)
- `Questions.dc.html` Questions (390×844)
- `SizeGuide.dc.html` Size guide (390×865)
- `Compare.dc.html` Compare (390×874)
- `Store.dc.html` Store (390×1258)
- `Wishlist.dc.html` Wishlist (390×844)
- `Cart.dc.html` Cart (390×1431)
- `Coupons.dc.html` Coupons (390×844)
- `Checkout.dc.html` Checkout (390×1158)
- `AddressForm.dc.html` Address (390×1084)
- `DeliverySlot.dc.html` Delivery options (390×844)
- `PaymentMethods.dc.html` Payment (390×980)
- `PaymentFailed.dc.html` Payment failed (390×844)
- `OrderPlaced.dc.html` Order placed (390×891)
- `Orders.dc.html` Orders (390×1047)
- `OrderDetail.dc.html` Order detail (390×956)
- `Tracking.dc.html` Tracking (390×988)
- `ReturnRequest.dc.html` Return request (390×1048)
- `RefundStatus.dc.html` Refund status (390×935)
- `WriteReview.dc.html` Write a review (390×844)
- `ChatSeller.dc.html` Chat (390×844)
- `Help.dc.html` Help (390×844)
- `SupportTicket.dc.html` Support case (390×845)
- `Account.dc.html` Account (390×1041)
- `ProfileEdit.dc.html` Profile (390×844)
- `Addresses.dc.html` Addresses (390×844)
- `Wallet.dc.html` Wallet (390×844)
- `Rewards.dc.html` Rewards (390×844)
- `Notifications.dc.html` Notifications (390×844)
- `NotificationPrefs.dc.html` Message preferences (390×844)
- `Settings.dc.html` Settings (390×844)
- `Security.dc.html` Security (390×844)
- `Privacy.dc.html` Privacy (390×844)
- `Subscriptions.dc.html` Repeat deliveries (390×844)

### Vendor

- `SellIntro.dc.html` Sell with us (390×1177)
- `ApplyBusiness.dc.html` Apply 1: Business (390×1148)
- `ApplyDocuments.dc.html` Apply 2: Documents (390×895)
- `ApplyPayouts.dc.html` Apply 3: Payouts (390×995)
- `ApplyStore.dc.html` Apply 4: Store (390×1181)
- `VendorInReview.dc.html` Application in review (390×908)
- `VendorChanges.dc.html` Changes requested (390×913)
- `VendorHome.dc.html` Vendor home (390×1188)
- `VendorOrders.dc.html` Vendor orders (390×847)
- `VendorOrder.dc.html` Fulfil order (390×1046)
- `VendorProducts.dc.html` Products (390×852)
- `ProductAdd.dc.html` Add product (390×1479)
- `ProductVariants.dc.html` Variants (390×859)
- `BulkImport.dc.html` Bulk import (390×844)
- `Inventory.dc.html` Inventory (390×844)
- `VendorReturns.dc.html` Vendor returns (390×844)
- `VendorPromos.dc.html` Promotions (390×844)
- `PromoCreate.dc.html` Create coupon (390×1027)
- `VendorPayouts.dc.html` Payouts (390×957)
- `VendorInsights.dc.html` Insights (390×1117)
- `VendorReviews.dc.html` Vendor reviews (390×844)
- `VendorHealth.dc.html` Store health (390×844)
- `VendorTeam.dc.html` Team (390×844)
- `VendorSettings.dc.html` Store settings (390×1120)

### Admin

- `AdminHome.dc.html` Admin home (390×1085)
- `AdminQueue.dc.html` Approvals (390×844)
- `AdminVendorReview.dc.html` Vendor review (390×1380)
- `AdminDecision.dc.html` Vendor decision (390×996)
- `AdminProducts.dc.html` Product review (390×844)
- `AdminReviews.dc.html` Review moderation (390×851)
- `AdminDispute.dc.html` Dispute (390×1121)
- `AdminOrders.dc.html` All orders (390×844)
- `AdminPeople.dc.html` People (390×844)
- `AdminUser.dc.html` User (390×891)
- `AdminCategories.dc.html` Category setup (390×844)
- `AdminContent.dc.html` Home content (390×844)
- `AdminCampaign.dc.html` Campaign (390×1010)
- `AdminCommission.dc.html` Commission (390×991)
- `AdminPayouts.dc.html` Payout run (390×844)
- `AdminReports.dc.html` Reports (390×994)
- `AdminEmails.dc.html` Email templates (390×895)
- `AdminEmailEditor.dc.html` Edit email (390×1035)
- `AdminRoles.dc.html` Roles and log (390×865)
- `AdminSettings.dc.html` Platform settings (390×1174)
- `DeskOverview.dc.html` Desktop overview (1280×761)
- `DeskVendorReview.dc.html` Desktop vendor review (1280×937)

### Emails and alerts

- `EmailVerify.dc.html` Verify email (600×520)
- `EmailReset.dc.html` Password reset email (600×520)
- `EmailOrder.dc.html` Order confirmed email (600×1041)
- `EmailShipped.dc.html` Order shipped email (600×665)
- `EmailDelivered.dc.html` Delivered email (600×647)
- `EmailRefund.dc.html` Refund email (600×583)
- `EmailCart.dc.html` Cart reminder email (600×665)
- `EmailDrop.dc.html` Price drop email (600×520)
- `EmailSignIn.dc.html` New sign-in email (600×615)
- `EmailPayFailed.dc.html` Payment failed email (600×562)
- `EmailVendorReceived.dc.html` Application received email (600×604)
- `EmailVendorChanges.dc.html` Changes requested email (600×621)
- `EmailVendorApproved.dc.html` Vendor approved email (600×586)
- `EmailVendorRejected.dc.html` Application rejected email (600×604)
- `EmailVendorOrder.dc.html` New order email (600×637)
- `EmailPayout.dc.html` Payout email (600×719)
- `EmailAdmin.dc.html` Admin summary email (600×595)
- `EmailLate.dc.html` Late shipping email (600×650)
- `EmailDispute.dc.html` Dispute email (600×568)
- `PushShopper.dc.html` Shopper push (390×844)
- `PushVendor.dc.html` Vendor push (390×844)
- `SmsExamples.dc.html` Text messages (390×844)

### States and sizes

- `HomeLoading.dc.html` Home, loading (390×1090)
- `Offline.dc.html` Offline (390×1235)
- `CartEmpty.dc.html` Empty cart (390×844)
- `NoResults.dc.html` No results (390×844)
- `ServerError.dc.html` Something went wrong (390×844)
- `OutOfStock.dc.html` Out of stock (390×1245)
- `UpdateNeeded.dc.html` Update needed (390×844)
- `Maintenance.dc.html` Maintenance (390×844)
- `HomeDark.dc.html` Home, dark (390×1551)
- `ProductDark.dc.html` Product, dark (390×2300)
- `OrdersDark.dc.html` Orders, dark (390×1047)
- `HomeLargeText.dc.html` Home, large text (390×1012)
- `HomeArabic.dc.html` Home, Arabic (390×1512)
- `HomeTablet.dc.html` Home, tablet (1112×1105)
- `ProductTablet.dc.html` Product, tablet (1112×834)

### Style guide

- `StyleGuide.dc.html` Style guide (1280×2389)
- `JourneyVendor.dc.html` From application to first sale (1280×687)
- `JourneyOrder.dc.html` From order to delivery, return and refund (1280×687)

# Architecture

Chosen on 24 December 2026: the app is built **entirely in .NET MAUI**, using native XAML UI. The stack
proposed on 23 December (Blazor Hybrid, a Blazor admin site, ASP.NET Core, Aspire and the rest) was dropped.
Don't bring any of it back without asking Hamza.

## One app, three roles

Shoppers, vendors and admins all use the same MAUI app, switched by role (feature list, Scope). The admin
desktop console (A20) is the same MAUI app running on Windows and macOS with a wider layout, not a separate
web site.

| Platform | Target framework | Who |
|---|---|---|
| Android | `net11.0-android` (min API 24) | shoppers, vendors, admins |
| iOS | `net11.0-ios` (min 15) | shoppers, vendors, admins |
| Windows | `net11.0-windows10.0.19041.0` | admin desktop console, development |
| macOS | `net11.0-maccatalyst` (min 17) | admin desktop console |

Testing is manual: there is no test project. Builds target Android only for now (`CLAUDE.md`).

## Projects

```
Parcelo.slnx
src/Parcelo.App/          MAUI head: XAML pages, Shell, styles, fonts, platform code   (namespace Parcelo)
src/Parcelo.Core/         plain net11.0: models, view models, service interfaces        (namespace Parcelo.Core)
```

- **Core has no MAUI types**, which keeps view models and rules separate from the UI. Anything a
  view model needs from the device (navigation, storage, camera, push) goes through an interface in Core,
  implemented in App.
- Group by feature, not by type: `Features/Shopper/HomePage.xaml` in App pairs with
  `ViewModels/Shopper/HomeViewModel.cs` in Core. Vendor and admin follow the same pattern.

## Libraries

| Need | Choice |
|---|---|
| UI | .NET MAUI 11, XAML, Shell navigation |
| MVVM | CommunityToolkit.Mvvm (`[ObservableProperty]`, `[RelayCommand]`, source generated) |
| Extra controls and behaviours | CommunityToolkit.Maui |
| Dependency injection | `Microsoft.Extensions.DependencyInjection`, built into MAUI |
| Package versions | Central Package Management in `Directory.Packages.props` |

Planned, added when the first feature needs them: SQLite (`sqlite-net-pcl`) for the offline cache (P7),
`SecureStorage` for sign-in tokens, `.resx` resources for languages, MAUI Essentials for camera, maps, share
and preferences.

## Conventions

- **Compiled bindings everywhere.** Every page and `DataTemplate` sets `x:DataType`. The build treats
  XC0022 and XC0025 as errors.
- **Styles, not inline values.** Colours, spacing, radii and type come from `Resources/Styles/Colors.xaml`
  and `Styles.xaml`, which mirror `docs/design-system.md`. Use `AppThemeBinding` for anything that
  changes in dark mode (P13). Resource keys must be unique across both files: a style named like a colour
  makes `{StaticResource}` resolve to itself and overflows the stack at start-up.
- **Fonts**: `BricolageBold` and `BricolageSemiBold` for headings, prices and big numbers; `HankenRegular`,
  `HankenMedium`, `HankenSemiBold` and `HankenBold` for everything else; `PlexArabic*` for Arabic.
- **Icons** are 24 px stroke SVGs in `Resources/Images`, copied from the style guide (lowercase names).
- **Accessibility** (P10, P11): 44 pt minimum targets, `SemanticProperties` on headings, images and
  icon-only buttons; layouts must hold at 200% text and mirror with `FlowDirection` for right-to-left.
- **Money** is `Parcelo.Core.Models.Money`, with an amount and an ISO currency. Never a bare `decimal` or a
  hard-coded `$`.
- **Long lists** use `CollectionView` (virtualised, P4). Tap feedback within 100 ms, with optimistic updates
  and undo (P3).

## Server: Supabase (chosen 24 December 2026)

Hamza created a Supabase project named **Parcelo** (Free plan). There is no API of our own: the app talks
to Supabase directly with the official C# client (`Supabase` NuGet, which targets .NET Standard 2.1).

| Need | Supabase piece |
|---|---|
| Accounts, sign-in, codes (S3–S5, P15) | Auth |
| Catalogue, carts, orders, vendors, payouts | Postgres tables, with **row-level security on every table** |
| Product photos, vendor documents (S18, V3) | Storage buckets |
| Live order and chat updates (S42, S46) | Realtime |
| Payments, payouts, commission, stock holds, emails and pushes | Edge Functions (TypeScript), with secret keys kept on the server |

In the app:

- `Backend/SupabaseClientProvider.cs` is the only place a client is created. Inject it and call
  `GetAsync()`; it starts the client on first use so it doesn't slow app start (P1).
- `Backend/SecureStorageSessionPersistence.cs` keeps the signed-in session in secure storage.
- `Resources/Raw/supabase.json` holds the project URL and **publishable (anon) key**. That key is meant to
  ship inside apps, so it can be committed; row-level security is what protects the data. The **secret
  (service_role) key must never go in the app or the repo.**
- `Backend/SupabaseSessionService.cs` starts a guest session (anonymous sign-in) when someone first needs
  one, such as adding to the cart (S1).
- View models depend on interfaces in `Parcelo.Core/Services` (`ICatalogService`, `ICartService`,
  `ISessionService`, `INavigator`, `IFeedback`). App implements them: `Backend/Catalogue/` with Supabase,
  `Services/` with Shell, snackbars and the share sheet.
- Screens read through database functions, one call per screen (`home_feed`, `search_products`,
  `product_detail`…), not table by table. The JSON they return maps to records in
  `Backend/Catalogue/CatalogueJson.cs` (source-generated, so it survives trimming) and then to Core models.
- Shared controls live in `Controls/`: `SearchField` (with the yellow button), `ProductTile`, `ZoomImage`.
- Navigation: tabs in `AppShell.xaml`; screens on top of a tab are routes registered in `AppShell.xaml.cs`
  (`product`, `results`). Parameters arrive in the page's `ApplyQueryAttributes`, which hands them to the
  view model. Taps inside item templates go to a page handler, which calls the view model's command.

The schema is SQL migrations in `supabase/migrations/` (48 tables, row-level security on all of them).
`supabase/seed/demo_catalogue.sql` adds demo stores and products for testing by hand.
`docs/database.md` lists them, explains how to apply them, and gives the rules for new ones. Edge Functions
will go in `supabase/functions/`. Free-plan limits: the project pauses after a week without use, 500 MB database, no backups. Move to
Pro before launch.

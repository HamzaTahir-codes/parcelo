# Parcelo

A multi-vendor marketplace app built from scratch with .NET MAUI. Three roles share one app: **shoppers**
buy, **vendors** sell after an admin approves them, **admins** run the marketplace (plus a desktop console
for admins). "Parcelo" is a working name; prices are placeholders.

## The spec: read before building a feature

The spec is two claude.ai artifacts owned by Hamza, exported into `docs/`:

| What | Local copy | Source (truth) |
|---|---|---|
| Feature list: every feature with an ID, release, and screen | `docs/feature-list.md` | Claude Doc https://claude.ai/artifact/SHmcGWAE6fQUooCV58Qp8D |
| App design: 130 artboards on 6 pages | `docs/design/*.dc.html`, index in `docs/design/README.md` | Design canvas https://claude.ai/artifact/JY9NKjiqETtDzA3xYGTi8q |
| Tokens and components | `docs/design-system.md` | the canvas's Style guide artboard |
| Answers to open questions | `docs/decisions.md` | Hamza's comments on the Doc |

- Features have IDs: `S1`–`S59` shopper, `V1`–`V27` vendor, `A1`–`A20` admin, `M1`–`M21` messages,
  `P1`–`P19` platform requirements. Use the ID in branch names, commits and code comments where it helps
  (`feat(S30): cart grouped by vendor`).
- To build a screen, look up its file in `docs/design/README.md` and read that `.dc.html`. Match its layout,
  copy, states and navigation (`href="X.dc.html"` links). It is static HTML with inline styles, not code to port.
- **Launch** features come first; **Later** features must fit the design but can wait.
- If the exports look stale or Hamza says the artifacts changed, re-export them rather than guessing.

## Rules from the spec that are easy to miss

- Search: yellow submit button beside every search field; keep the query in the field on results.
- Categories has its own bottom-bar tab. One slim deals strip on home, then products. No big banners.
- Pinch and double-tap zoom on product photos is a launch requirement (S18).
- Show the full cost (delivery, tax, discounts) in the cart, and keep checkout to one page (S32, S34).
- Account deletion starts in the app, in Privacy, with no call or email (S58).
- Vendors are verified (ID, tax, bank) before an admin can approve them (V2–V4, A3).
- Each event sends one message on the channel that fits (M table). Order and security messages always send;
  marketing needs consent and an unsubscribe link.
- Platform targets P1–P19: Android cold start under 500 ms, layout-matching placeholders, optimistic updates
  with undo, virtualised long lists, WCAG 2.2 AA, 44 pt touch targets, 200% text, right-to-left mirroring,
  dark mode that follows the device, card data never stored by the app, orders that can't be submitted twice,
  stock held 15 minutes once payment starts.
- Colour never works alone: status labels always name the state.

## Decisions so far (details in `docs/decisions.md`)

Europe and the US first, so region, currency, tax and language are data, not code. Commission 12% by
default, editable per country. Vendors deliver and enter a tracking number. Payout 7 days after delivery.
No cash on delivery at launch. Legal review not done yet. Brand not decided: keep name, logo and colours
swappable.

## Stack and code (details in `docs/architecture.md`)

- **Everything is .NET MAUI** (decided 24 December 2026): native XAML UI, Shell navigation,
  CommunityToolkit.Mvvm and CommunityToolkit.Maui. The 23 December stack (Blazor Hybrid,
  Blazor admin site, ASP.NET Core, Aspire…) is dropped: don't reintroduce it. One app for all three roles;
  the admin desktop console is the same app on Windows/macOS.
- `src/Parcelo.App` is the MAUI head (namespace `Parcelo`): `Features/<Role>/<Name>Page.xaml`, Shell in
  `AppShell.xaml`, tokens and styles in `Resources/Styles/`, fonts and icons in `Resources/`.
- `src/Parcelo.Core` is plain `net11.0` (namespace `Parcelo.Core`): models, view models, service
  interfaces. No MAUI types here.
- Built so far: the design system, the database schema, and the shopper browsing screens: Home (S8),
  Categories (S9), search results with typo matching (S11, S14, S16) and the product page (S18–S21, S29,
  add to cart). Cart, Orders and Account tabs are still stubs. App ID: `com.parcelo.app`.
- **Server: Supabase** (project "Parcelo"), used straight from the app with the `Supabase` C# client. No API
  of our own. Get the client only from `Backend/SupabaseClientProvider`. URL and publishable key live in
  `Resources/Raw/supabase.json`; the secret (service_role) key never goes in the app or the repo. Every
  table gets row-level security. Server logic (payments, payouts, commission, stock holds, messages) goes
  in Supabase Edge Functions under `supabase/`. View models depend on interfaces in Core, implemented in App.
- Schema: `supabase/migrations/`, explained in `docs/database.md`. Add a new migration file; never edit
  one that's applied. Hamza applies them (SQL Editor or `npx supabase db push`). Revoke writes and grant
  back per column, as the existing files do.
- Ask Hamza before adding another outside service (payment, email, SMS, push provider). New NuGet packages
  go in `Directory.Packages.props`; mention each one you add.

### Conventions that bite

- Every page and `DataTemplate` sets `x:DataType` (compiled bindings; XC0022/XC0025 are build errors).
- Use the styles and tokens; no inline hex colours. Use `AppThemeBinding` for dark mode.
- Resource keys must be unique across `Colors.xaml` and `Styles.xaml`. A style named like a colour makes
  `{StaticResource}` resolve to itself: stack overflow at start-up, and the build doesn't catch it.
- `Padding`/`Margin` take a Thickness: write literals (`Padding="16"`), not the `x:Double` spacing tokens.
- Money is `Parcelo.Core.Models.Money` (amount + ISO currency), never a bare decimal or a hard-coded `$`.
- Register each page and its view model in `MauiProgram.cs`; inject the view model in the page constructor.

## Building: Android only, build only

```
dotnet build src/Parcelo.App -f net11.0-android
```

- Hamza tests by hand. **No automated tests**: don't add test projects or test packages.
- **Only build for Android, and only build.** Don't deploy, install or run the app (no `-t:Run`, no
  `adb install`, no emulator), and don't build the iOS, Mac Catalyst or Windows targets unless asked.
- XAML resource mistakes (a missing key, a style that refers to itself) compile fine and only fail when
  the app starts, so check new resource keys by eye.
- SDK pinned in `global.json` (11.0.100, roll forward), with the MAUI workloads.

## Working here

- Windows machine; the Bash tool is Git Bash, PowerShell is also available. The path has a space
  (`D:\My Pass\...`): quote it.
- Git: default branch `main`, remote `origin` = https://github.com/HamzaTahir-codes/parcelo.git. Branch per
  feature, commit only when asked, never push without asking.
- Never commit secrets, signing keys or `*.user` files.

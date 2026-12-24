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

## Current state of the code

- The repo holds the stock .NET MAUI App starter (XAML, `Parcelo.csproj` at the root, `net11.0`, single
  project). Nothing from the spec is built yet.
- **The tech stack is not decided** beyond .NET MAUI. A stack proposed on 23 December was dropped. Before
  adding a backend, database, UI approach (XAML or Blazor Hybrid), payment provider, NuGet package or any
  other service, ask Hamza and record the answer in `docs/decisions.md`.

## Commands

```
dotnet build Parcelo.csproj -f net11.0-windows10.0.19041.0   # quickest check on this Windows machine
dotnet build Parcelo.csproj -f net11.0-android               # Android
dotnet build -t:Run -f net11.0-windows10.0.19041.0           # run on Windows
```

iOS and Mac Catalyst need a paired Mac. SDKs: .NET 11.0.100/11.0.101 with the MAUI workloads.

## Working here

- Windows machine; the Bash tool is Git Bash, PowerShell is also available. The path has a space
  (`D:\My Pass\...`): quote it.
- Git: default branch `main`, remote `origin` = https://github.com/HamzaTahir-codes/parcelo.git. Branch per
  feature, commit only when asked, never push without asking.
- Never commit secrets, signing keys or `*.user` files.

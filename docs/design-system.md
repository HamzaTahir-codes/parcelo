# Design system

Taken from the canvas's Style guide (`design/StyleGuide.dc.html`) and the dark, Arabic and tablet artboards.
When this file and an artboard disagree, the artboard wins; tell Hamza about the mismatch.

## Colour, light

| Token | Hex | Use |
|---|---|---|
| Green | `#0A5C45` | Shopper brand, main buttons, links (hover `#063D2E`) |
| Yellow | `#FFC933` | Search button, deals, badges (text on it is Ink) |
| Ink | `#10201A` | Text; vendor mode header |
| Navy | `#17324D` | Admin mode, admin buttons |
| Ground | `#F2F5F3` | Behind sections |
| White | `#FFFFFF` | Sections, cards |
| Muted text | `#51625B` | Second lines |
| Error | `#B3261E` | Failures, delete |
| Border | `#DCE3DF` | Card borders |
| Field border | `#8A9A92` | Inputs, second buttons |
| Good tint / text | `#E1EFE9` / `#08503B` | Selected, success |
| Warning tint / text | `#FFF3CC` / `#6B4200` | Needs attention |
| Error tint / text | `#FBE4E1` / `#8F1C15` | Blocked, late |
| Info tint / text | `#E2ECF7` / `#173F73` | Neutral notices |
| Neutral tint / text | `#E6EBE8` / `#3C4C45` | Draft |
| Star | `#B27700` | Rating stars |

Every text pairing in the guide passes 4.5:1 or better.

## Colour, dark (from `HomeDark`, `ProductDark`, `OrdersDark`)

| Token | Hex |
|---|---|
| Ground | `#0B120F` |
| Surface (sections, cards) | `#18231E` |
| Border | `#2D3B34` |
| Text | `#EEF4F1` |
| Muted text | `#A9B9B1` |
| Brand accent | `#7FD4B2` |
| Yellow | `#FFC933` (stars `#F0B429`) |

## Type

- **Bricolage Grotesque** 600/700: headings, prices, big numbers. Sizes 17, 20, 24, 28, 34 (44 on desktop).
  Letter spacing −0.2 px.
- **Hanken Grotesk** 400/500/600/700: everything else. Body 15, labels 14, smallest 12. Line height 1.4.
- **IBM Plex Sans Arabic** for Arabic (right to left, `HomeArabic`).
- Only two families in the app (P6).

## Shape and spacing

- Spacing scale: 4, 8, 12, 16, 24, 32.
- Radius: label 6, button and field 12, card 14.
- Full-width sections sit on Ground with 8 px between them. Fewer boxes: less to draw, faster scrolling.

## Components

- **Buttons**: 50 px tall (small 44), radius 12, border 1.5 px, 600 16 px text. Kinds: Main (Green),
  Second (white, `#8A9A92` border), Highlight (Yellow), Admin (Navy), Delete (white, Error border and text),
  Small soft (Good tint, Green text). One main button per screen, at the bottom where a thumb reaches.
- **Fields**: label above (600 14), 48 px input, 1.5 px `#8A9A92` border, radius 12; help or error text below
  (error turns border and text `#B3261E`).
- **Checkbox and radio**: 22 px, accent Green, 48 px row. **Switch**: 52×30 track, Green when on, 44 px target.
- **Status label**: 13 px 600, padding 3×8, radius 6, tint background with its text colour. Colour never
  works alone; the label always names the state.
- **Notice**: tint background, radius 12, 20 px icon plus text.
- **Product card**: white, border, radius 14; image, title 15/500, price 18/700 with struck old price,
  rating with count, optional Yellow deal label.
- **Timeline**: 24 px dots, 3 px line; done = filled Green with tick, current = Green ring, later = grey ring.
- **Step bar**: 4 segments, 6 px, Green done / `#CBD5D0` to do, "Step n of 4".
- **Icons**: one stroke weight (1.8), 24 px grid, round caps, drawn as vectors. The guide's set: home,
  categories, cart, box, person, search, heart, star, truck, card, bell, chat, tag, gift, shield, lock,
  settings, store, bank, chart, camera, mic, barcode, sliders, share, flag, document, clock, warning, offline.
- **Product images** in the design are flat SVG illustrations standing in for photos.

## Navigation

- Shopper bottom bar: Home, Categories, Cart (with count), Orders, Account.
- Vendor bottom bar: Home, Orders, Products, Payouts, More; header "Switch to shopping".
- Admin bottom bar: Home, Approvals, Orders, People, More; header "Switch to shopping".
- Admin desktop console: left sidebar (Overview, Vendors, Products, Orders, Disputes, People, Payouts,
  Content, Emails, Reports, Settings).
- Search: a yellow submit button beside every search field; the query stays in the field on results.

## Sizes

Phone 390×844, tablet 1112 wide, desktop console 1280 wide, emails 600 wide.
Layouts must hold at 200% text (`HomeLargeText`) and mirror for right-to-left languages.

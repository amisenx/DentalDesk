# DentalDesk Design System — «Warm Apricot»

The unified identity every screen, widget and dialog must follow: a soft,
elegant apricot-inspired look — warm cream surfaces, crisp white document
cards, muted apricot accents and charcoal ink, calm and inviting without
ever turning bright orange.

## Identity

- **Atmosphere** — warm, minimal, sophisticated, visually balanced.
- **Structure** — white card blocks elevated on a warm cream canvas,
  muted apricot banners as section headers, subtle warm hairlines,
  generous whitespace, crisp (never pill-shaped) corners.
- **Direction** — full RTL; Vazirmatn for every glyph.
- **Color logic** — light apricot washes carry the quiet accents
  (chips, icon bubbles, hovers); darker apricot shades carry emphasis
  and interactive states (banners, buttons, focus, selected).

## Color tokens

Single source of truth: `lib/core/theme/dd_colors.dart`.
**Never hard-code a hex value in a widget — always use a token.**

| Token | Value | Role |
| --- | --- | --- |
| `DDColors.background` | `#FAF4EC` | Window canvas — warm cream |
| `DDColors.surface` | `#FFFFFF` | Cards and panels |
| `DDColors.sidebar` | `#E4D3BE` | Navigation rail — darker than the canvas and the toolbar |
| `DDColors.sidebarBorder` | `#D4C2A8` | Hairline between the sidebar and the page |
| `DDColors.toolbar` | `#F1E8DA` | Toolbar and subpage bars — slightly darker than the canvas |
| `DDColors.toolbarBorder` | `#E4D5C2` | Hairline under the toolbar |
| `DDColors.primary` | `#B8774A` | Muted apricot — section banners, primary buttons, active nav, focus |
| `DDColors.primaryDark` | `#8C5732` | Deep apricot — emphasis text, links |
| `DDColors.lavender` | `#E0A87B` | Light apricot — secondary accent, gradients |
| `DDColors.surfaceLavender` | `#F7EFE5` | Soft beige tint — table headers, hover, quiet panels |
| `DDColors.primarySoft` | `#F4E0CB` | Light apricot wash — active chips, icon bubbles |
| `DDColors.text` | `#2D2D2D` | Charcoal ink — titles, body |
| `DDColors.textMuted` | `#6F675C` | Warm taupe grey — secondary text, labels, placeholders |
| `DDColors.border` | `#EADFCB` | Warm hairlines — card borders, dividers, input borders |
| `DDColors.mint` / `success` | `#E9EFE2` / `#4A7A5E` | Success — sage cream / warm sage green |
| `DDColors.peach` / `warning` | `#F7E7D1` / `#9C7032` | Warning — apricot cream / caramel amber |
| `DDColors.pink` / `error` | `#F6E3DF` / `#B04A45` | Danger — blush cream / muted brick |
| `DDColors.sky` | `#F2E6D4` | Camel cream — informational accents |

Readability anchors: charcoal on cream ≥ 12:1; deep apricot on white
≈ 6:1; white on apricot banners ≈ 3.6:1 (bold UI text).

## Radius scale

Only these values appear anywhere in the app:

| Radius | Use |
| --- | --- |
| `4` | Checkbox boxes |
| `6` | Chips, tags, mini-counters |
| `8` | Buttons, inputs, nav items, icon buttons |
| `10` | Cards, sections, panels, logo |
| `12` | Dialogs |

## Typography

Vazirmatn (400 / 500 / 700) via `buildDDTheme()`. Charcoal ink for primary
text, warm taupe `#6F675C` for secondary. Scale: 30/23/19 headlines, 17/15
titles, 13.5 body, 12.5 small, 12 captions.

## Core components

- **`DDToolbar`** — the desktop command bar on every main screen.
  Background (`toolbar`) is slightly darker than the canvas. The Jalali
  date is centered. Actions sit on the physical left; the primary
  action is the last child, so it is the leftmost. The section title
  sits on the right. Subpages use `DDAppBar`, the same bar with a back
  button.
- **`DDCard`** (`core/widgets/dd_widgets.dart`) — white block, warm
  hairline border, one shared shadow, radius 10. The container of
  nearly everything. Tappable cards pick up an apricot border on hover.
- **`DDFormSection`** — the signature element: a white card topped with a
  muted apricot banner (white bold title, optional icon / trailing widget).
  Use it for every form & detail-view section.
- **`DDChip`** — structured document tag (radius 6).
- **`FlagChip`** — document-style checkbox toggle for medical flags.
- **`StatCard`** — dashboard stat with a rounded-square icon bubble.
- **`FieldLabel`** — small bold label above a field; ` *` marks required.
- **`StatusChip`** — appointment status in the three warm status tones.
- **`DDButtons`** — `primary` (apricot/white), `soft`, `danger`, `success`;
  all radius 8, no elevation.
- **Theme-level** — `inputDecorationTheme` gives every `TextFormField` the
  white box + warm hairline + apricot focus; `checkboxTheme`,
  `dataTableTheme` (soft beige header bars), `dialogTheme`,
  `segmentedButtonTheme` and `cardTheme` cover the framework widgets.

## Rules for any new screen

1. Canvas = `DDColors.background`; content lives on white `DDCard`s.
2. Group forms/details into `DDFormSection`s — never loose titles.
3. Colors only via `DDColors`; radii only from the scale above.
4. Text: charcoal for content, `textMuted` for labels/placeholders.
5. Buttons: `DDButtons.primary()` / `.soft()` / `.danger()` / `.success()`.
6. RTL is global — build with `EdgeInsetsDirectional`/`Row` start-logic,
   never mirror manually.
7. Main screens start with `DDToolbar` and inset their body with
   `DDInsets.page`. Do not repeat the section title under the toolbar.
8. Charts: monthly counts are columns (`DDChartVariant.column`, accent
   teal). Monthly money is an area line (apricot). Oldest month on the
   right, current month emphasized, exact values only in the hover tip.
   The sidebar selection is an apricot wash plus a short accent bar.

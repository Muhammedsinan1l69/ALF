# ALF Cars — Design System & Screen Specification

> Source: client UI specification (extracted from design mock). Implemented in
> Flutter under `lib/`.

## Design tokens

| Token | Value | Usage |
| --- | --- | --- |
| `primary` | `#B88E3E` | Buttons, highlights, active states |
| `primary-hover` | `#A27B31` | Pressed/selected text and accents |
| `primary-light` | `#FDF8EE` | Golden tint surfaces, banner, active pills |
| `background` | `#F7F8FA` | App background |
| `card` | `#FFFFFF` | Cards |
| `text-primary` | `#1A1A1A` | Headings and body |
| `text-secondary` | `#737373` | Subtitles, metadata |
| `border` | `#E5E7EB` | Dividers, input borders |
| `badge-green-bg` / `text` | `#E8F8F0` / `#1F9254` | Available, Converted |
| `badge-orange-bg` / `text` | `#FEF3E6` / `#D97706` | On Test Drive, New |

- Typography: Roboto (fallback for Inter/Plus Jakarta Sans).
- Radius: cards 14px, buttons/inputs 10px, badges/pills 9999px.

## Screens

1. **Dashboard (tablet)** — 240px sidebar (logo, Dashboard/Inventory/Leads/
   Alerts/Reports/Settings/Admin, Logout), greeting header with sync status,
   bell and avatar, 4 metric cards, golden match banner, two columns for
   Recent Leads and Test Drives (read-only summary; management lives in the
   Admin panel).
2. **Inventory list** — search bar, filter pills (Brand/Model/Year/Fuel/
   Price/More), thumbnail-left cards with price and status badge.
3. **Vehicle details** — hero gallery with thumbnail strip and "+N" overlay,
   icon spec table (year, odometer, fuel, transmission, owner count,
   registration, location, description), sticky bottom CTA.
4. **Add vehicle (2 steps)** — Step 1 specs with fuel/transmission pills,
   Step 2 photo grid (3×2) with delete and dashed add tile, step progress
   indicator.
5. **Admin PIN** — logo, 6-digit box input, custom 1-9/0/backspace/check
   keypad, Forgot PIN link.
6. **Reset PIN (3 steps)** — phone → OTP boxes with 45s resend timer → new PIN
   + confirm (masked).
7. **Leads** — search, filter sheet, lead cards; **Lead details** with info
   card and status advance button (Mark as Contacted / Converted / Close).
8. **Test drive log out/in (Admin panel)** — vehicle preview card
   (thumbnail, registration, status), mileage fields, salesman dropdown,
   readonly stats grid (time out, mileage out, total driven), automatic
   timestamps. Reachable from the Admin dashboard's **Test Drives** tile.

# AF Cars — Dealership Management System

Offline-first Flutter application for AF Cars showrooms. Salesmen capture
leads, browse inventory, share vehicles on WhatsApp and log test drives —
all instantly, with or without internet. Admin devices unlock a confidential
panel with PIN protection, Owned vs. Park & Sale classification, and stock
analytics.

## What's implemented (Phase 1)

- **Design system** — gold/ochre palette (`#B88E3E`), card/input radii, badge
  styles and tablet sidebar layout per the client UI spec (see
  `docs/UI_SPECIFICATION.md`).
- **Day / night mode** - theme switcher in Settings (Day, Night or follow
  device), persisted locally, with a full dark palette across all screens.
- **Offline-first encrypted local database** (Hive + AES key in the platform
  keystore) — every write is instant, no spinners, no offline crashes.
- **Sales dashboard** with greeting header, sync status, 4 metric cards,
  smart-match banner, and two-column Recent Leads / Test Drives.
- **Alerts, Reports and Settings screens** (tablet sidebar destinations).
- **Inventory search** — brand/model/year text search, status/fuel/gearbox
  filters, sorting, responsive tablet grid, photo gallery and spec sheets.
- **Vehicle status** - mark vehicles Available, **Booked** or **Sold** from
  the vehicle detail screen or the Add/Edit wizard; booked/sold cars are kept
  out of test drives and smart-match alerts, and dashboard/report stats track
  all three states.
- **Lead management** — capture form with WhatsApp-validated phone, recent-first
  timeline, status pipeline, delete, and **smart auto-matching** against new
  inventory (year ranges, fuel, transmission and ₹/lakh price ranges).
- **1-click WhatsApp share** — pre-formatted vehicle breakdown shared to the
  customer's number via `wa.me` deep link.
- **Test drive tracking** — Log Out/Log In with odometer in/out, timestamps,
  salesman assignment, distance auto-calculation and live status broadcast.
  Managed from the **Admin panel** (PIN-protected), not the main navigation.
- **Secure admin panel** — 6-digit PIN (hashed locally), first-run PIN setup,
  Forgot PIN flow with OTP verification, admin-only **Owned vs. Park & Sale**
  classification, confidential metrics dashboard, classified drill-down
  lists, and the **Test Drives** management section (active drives + history).
- **2-step Add/Edit Vehicle wizard** — specs + ownership classification in
  step 1 (admin-only field, hidden from sales screens), up to 10 photos with
  camera/gallery, reorder and delete in step 2.
- **Brand experience** — animated splash with the AF Cars logo, brand launcher
  icons, navy/red Material 3 theme.

## Tech stack

| Layer | Choice |
| --- | --- |
| UI | Flutter (Dart), Material 3, responsive tablet layouts |
| Local storage | Hive (encrypted with a key from `flutter_secure_storage`) |
| State | Provider (`ChangeNotifier`) |
| Photos | `image_picker` + app-private documents directory |
| WhatsApp | `url_launcher` deep links (`https://wa.me/…`) |
| Cloud (Phase 2) | Firebase Firestore / Storage / Auth — stubbed via `SyncService` |

## Project layout

```
lib/
  core/            theme, formatters, id generation
  data/
    models/        Vehicle, Lead, TestDrive (+ enums)
    db/            AppDatabase — encrypted Hive boxes
    repositories/  persistence per entity + settings (PIN, phone, ack state)
  services/        SyncService stub, WhatsApp share, smart matching, photos
  state/           AppState — single ChangeNotifier for the whole app
  screens/         splash, home shell, dashboard, inventory, leads,
                   test drives, admin (PIN/OTP/metrics/classified lists)
  widgets/         vehicle card, lead tile, status badge, empty state
test/              model round-trips, smart matching, WhatsApp payloads, smoke tests
```

## Run it

```bash
cd af_cars
flutter pub get
flutter run          # on a connected Android device/emulator
```

Notes:

- On first launch, the Admin tab asks you to create a 6-digit PIN. This is a
  one-time setup stored locally (hashed).
- Forgot PIN uses a **demo OTP** in Phase 1 (shown on screen). Phase 3 wires
  it to Firebase Phone Authentication + SMS.
- WhatsApp sharing requires WhatsApp to be installed on the device.
- The Android toolchain is not installed on this machine yet, so building an
  APK needs Android Studio / cmdline-tools (`flutter doctor` will guide you).

## Roadmap

1. **Phase 1 (done)** — UI/UX, offline encrypted local schema, all core flows.
2. **Phase 2** — Firebase integration: two-way sync engine, cloud image
   upload/compression, real-time multi-device updates, conflict resolution.
3. **Phase 3** — Firebase Phone OTP reset, WhatsApp attachment sharing,
   ownership-role security rules on Firestore.
4. **Phase 4** — Staging, offline-stress testing on physical tablets,
   production rollout.

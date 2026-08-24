# ALF Cars — Dealership Management System

Offline-first Flutter application for ALF Cars showrooms. Salesmen capture
leads, browse inventory, share vehicles on WhatsApp and log test drives —
all instantly, with or without internet. Admin devices unlock a confidential
panel with PIN protection, Owned vs. Park & Sale classification, and stock
analytics.

## What's implemented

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
- **Lead management** — capture form with WhatsApp-validated phone, optional
  **budget range (min/max)**, recent-first timeline, status pipeline, delete,
  and **smart auto-matching** against new inventory (year ranges, fuel,
  transmission, ₹/lakh price ranges and explicit budget).
- **1-click WhatsApp share** — pre-formatted vehicle breakdown shared to the
  customer's number via `wa.me` deep link.
- **Test drive tracking** — Log Out/Log In with odometer in/out, timestamps,
  salesman assignment, distance auto-calculation and live status broadcast.
  Managed from the **Admin panel** (PIN-protected), not the main navigation.
- **Secure admin panel** — 6-digit PIN (hashed locally), first-run PIN setup,
  Forgot PIN flow with OTP verification, admin-only **Owned vs. Park & Sale**
  classification, confidential metrics dashboard, classified drill-down
  lists, and the **Test Drives** management section (active drives + history).
- **Add/Edit Vehicle wizard** — available to **salesmen and admins**, specs +
  ownership classification, up to 10 photos with **multi-select gallery**
  (pick several photos at once) or camera, reorder and delete.
- **Cloud sync (Firebase)** — two-way Firestore sync for vehicles, leads,
  test drives and app settings. The **admin phone number and hashed admin
  PIN live in Firestore**, so every device uses the same phone + PIN. When
  Firebase is not configured or the device is offline, the app stays fully
  functional locally and syncs opportunistically.
- **Brand experience** — animated splash with the ALF Cars logo, brand launcher
  icons, navy/red Material 3 theme.

## Tech stack

| Layer | Choice |
| --- | --- |
| UI | Flutter (Dart), Material 3, responsive tablet layouts |
| Local storage | Hive (encrypted with a key from `flutter_secure_storage`) |
| State | Provider (`ChangeNotifier`) |
| Photos | `image_picker` + app-private documents directory |
| WhatsApp | `url_launcher` deep links (`https://wa.me/…`) |
| Cloud | Firebase Firestore + Auth (anonymous staff sessions) via `FirebaseSyncService` |

## Project layout

```
lib/
  core/            theme, formatters, id generation, firebase options
  data/
    models/        Vehicle, Lead, TestDrive (+ enums)
    db/            AppDatabase — encrypted Hive boxes
    repositories/  persistence per entity + settings (PIN, phone, ack state)
  services/        Firebase/local sync, WhatsApp share, smart matching, photos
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
  one-time setup stored locally (hashed). When Firebase is configured, the
  PIN and admin phone are synced to `settings/app` so every device shares them.
- Forgot PIN uses a **demo OTP** (shown on screen) until Firebase Phone
  Authentication is enabled.
- WhatsApp sharing requires WhatsApp to be installed on the device.
- Build an APK with `flutter build apk --release` (debug: `--debug`).

## Enabling Firebase sync

1. Create a Firebase project and register the Android app (package id
   `com.afcars.af_cars`).
2. Enable **Anonymous sign-in** in Firebase Auth, create a **Cloud Firestore**
   database, and deploy the backend in `functions/`:
   ```bash
   cd functions && npm install && firebase deploy
   ```
3. Paste your Android API key / app id into
   `lib/core/firebase/firebase_options.dart` (or run `flutterfire configure`
   to generate it automatically).
4. Deploy the security rules: `firebase deploy --only firestore:rules`.

The first device that sets a PIN/phone seeds `settings/app`; every later
device downloads it automatically. The Settings screen shows the live sync
status and a manual **Sync Now** button.

## Roadmap

1. **Done** — UI/UX, offline encrypted local schema, all core flows, Firebase
   two-way sync (settings/vehicles/leads/test drives).
2. **Next** — cloud photo upload (Firebase Storage) so pictures follow
   vehicles across devices; conflict resolution for simultaneous edits.
3. **Later** — Firebase Phone OTP reset, WhatsApp attachment sharing,
   admin custom claims via the registered admin phone.
4. **Later** — Staging, offline-stress testing on physical tablets,
   production rollout.

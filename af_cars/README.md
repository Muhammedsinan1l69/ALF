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
- **Day / night mode** — theme switcher in Settings (Day, Night or follow
  device), persisted locally, with a full dark palette across all screens.
- **Offline-first encrypted local database** (Hive + AES key in the platform
  keystore) — every write is instant, no spinners, no offline crashes.
- **Photo compression** — picked photos are resized and re-encoded to compact
  JPEGs before they are stored locally and uploaded to Supabase Storage, so
  inventory stays fast and uploads stay small. Photos sync to every device
  that uses the app, with an authenticated download fallback that also works
  when the storage bucket is private.
- **Sales dashboard** with greeting header, sync status, 4 metric cards,
  smart-match banner, and two-column Recent Leads / Test Drives.
- **Alerts, Reports and Settings screens** (tablet sidebar destinations).
- **Inventory search** — brand/model/year text search, status/fuel/gearbox
  filters, sorting, responsive tablet grid, photo gallery and spec sheets.
- **Vehicle status** — mark vehicles Available, **Booked** or **Sold** from
  the vehicle detail screen or the Add/Edit wizard; booked/sold cars are kept
  out of test drives and smart-match alerts, and dashboard/report stats track
  all three states.
- **Lead management** — capture form with WhatsApp-validated phone, optional
  **budget range (min/max)**, recent-first timeline, status pipeline, delete,
  and **smart auto-matching** against new inventory (year ranges, fuel,
  transmission, ₹/lakh price ranges and explicit budget).
- **WhatsApp share with photo** — pick **WhatsApp or WhatsApp Business**, and
  the vehicle photo is attached together with a clean, one-line-per-spec
  breakdown (price, year, km, fuel, gearbox, owners, registration, location).
  Falls back to a `wa.me` text link when WhatsApp is not installed.
- **Test drive tracking** — Log Out/Log In with odometer in/out, timestamps,
  salesman assignment, distance auto-calculation and live status broadcast.
  Managed from the **Admin panel** (PIN-protected), not the main navigation.
- **Secure admin panel** — separate 6-digit admin PIN (hashed locally),
  first-run PIN setup, and a **Forgot PIN** flow that accepts the master
  reset PIN (`557565`) to set a new admin PIN. Admin-only **Owned vs.
  Park & Sale** classification, confidential metrics dashboard, classified
  drill-down lists, and the **Test Drives** management section (active
  drives + history).
- **Add/Edit Vehicle wizard** — available to **salesmen and admins**, specs +
  ownership classification, up to 10 photos with **multi-select gallery**
  (pick several photos at once) or camera, reorder and delete.
- **Cloud sync (Supabase)** — two-way PostgreSQL sync for vehicles, leads,
  test drives and app settings. Vehicle photos are uploaded to Supabase
  Storage and stored as public URLs so every device sees them. The **hashed
  admin PIN lives in Supabase**, so every device uses the same admin PIN.
  When Supabase is not configured or the device is offline, the app stays
  fully functional locally and syncs opportunistically.
- **Brand experience** — animated splash with the ALF Cars logo, brand launcher
  icons, navy/red Material 3 theme.

## Tech stack

| Layer | Choice |
| --- | --- |
| UI | Flutter (Dart), Material 3, responsive tablet layouts |
| Local storage | Hive (encrypted with a key from `flutter_secure_storage`) |
| State | Provider (`ChangeNotifier`) |
| Photos | `image_picker` + `image` package compression to compact JPEGs |
| WhatsApp | Native Android share intents (WhatsApp / WhatsApp Business) + `wa.me` fallback |
| Cloud | Supabase PostgreSQL + Realtime + Storage + Auth (anonymous staff sessions) via `SupabaseSyncService` |

## Project layout

```
lib/
  core/            theme, formatters, id generation, supabase options
  data/
    models/        Vehicle, Lead, TestDrive (+ enums)
    db/            AppDatabase — encrypted Hive boxes
    repositories/  persistence per entity + settings (PIN, phone, ack state)
  services/        Supabase/local sync, WhatsApp share, photo compression,
                   smart matching
  state/           AppState — single ChangeNotifier for the whole app
  screens/         splash, home shell, dashboard, inventory,
                   leads, test drives, admin (PIN/metrics/classified lists)
  widgets/         vehicle card, lead tile, status badge, empty state
test/              model round-trips, smart matching, WhatsApp payloads,
                   photo compression, smoke tests
```

## Run it

```bash
cd af_cars
flutter pub get
flutter run          # on a connected Android device/emulator
```

Notes:

- Inside the app, the Admin tab asks you to create a separate 6-digit admin
  PIN (stored locally, hashed). When Supabase is configured, the admin PIN is
  synced to the `settings` row (`id = 'app'`) so every device shares it.
- If the admin PIN is forgotten, open **Forgot PIN** and enter the master
  reset PIN (`557565`) to choose a new admin PIN.
- WhatsApp sharing requires WhatsApp (or WhatsApp Business) to be installed
  on the device.
- Build an APK with `flutter build apk --release` (debug: `--debug`).

## Enabling Supabase sync

1. Create a Supabase project, then run the migration file
   `supabase_schema.sql` (or `supabase_schema.txt`) in the SQL Editor. It
   creates the `vehicles`, `leads`, `test_drives`, `settings` and `alerts`
   tables, indexes, row-level security policies, the `vehicles` storage
   bucket and the smart-match alert trigger.
2. In Supabase Auth (Authentication -> Sign In / Up) enable **Anonymous
   sign-ins** so every staff tablet gets an authenticated session.
3. In Realtime, enable Realtime for `vehicles`, `leads`, `test_drives` and
   `settings` (the migration script also does this via the publication).
4. Copy the Project URL and anon/public key from Project Settings -> API into
   `lib/core/supabase/supabase_options.dart`.

The first device that sets a PIN seeds the `settings` row; every later device
downloads it automatically. The Settings screen shows the live sync status
and a manual **Sync Now** button.

## Photo sync troubleshooting

Vehicle photos are uploaded to the `vehicles` Supabase Storage bucket during
sync and stored as public URLs on the vehicle row, so every device sees them.
The **Settings -> Cloud Sync** card shows a "Photos:" line that checks the
bucket for you.

- **"Photos: Storage check failed"** — the Supabase project URL or anon key in
  `lib/core/supabase/supabase_options.dart` is stale (or the project is
  paused). Copy the current Project URL and anon key from Supabase Dashboard
  -> Project Settings -> API, then tap the refresh icon.
- **"Photos: vehicles bucket is missing or not public"** — run
  `supabase_storage_setup.sql` in the Supabase SQL Editor (it creates the
  bucket and all photo policies), or create the bucket manually in
  Supabase Dashboard -> Storage and mark it **Public**.
- **Public bucket (recommended)** — in Storage -> Buckets, mark `vehicles` as
  public. Public URLs then load directly with no extra setup.
- **Private bucket** — the app falls back to an authenticated download, which
  needs at least a SELECT policy on `storage.objects` for the authenticated
  role:

  ```sql
  create policy "Auth read vehicles"
    on storage.objects for select
    to authenticated
    using (bucket_id = 'vehicles');
  ```

- If images are missing on another phone, tap **Sync Now** on that phone (and
  on the phone that uploaded them) so the photo upload and pull both run.
- Vehicles that were created before photo upload existed (or whose upload
  failed once) are repaired automatically: whenever the phone that owns the
  local photo files syncs, those photos are uploaded and the cloud row is
  updated with the public URLs. The Settings "Photos:" line also shows the
  last upload error when one occurred.
- If the app was reinstalled and the phone that added the photos no longer
  has them, the old rows can't be recovered - re-add the photos to the
  vehicle once and they will sync to every device from then on.

## Roadmap

1. **Done** — UI/UX, offline encrypted local schema, all core flows, Supabase
   two-way sync (settings/vehicles/leads/test drives), cloud photo upload
   (Supabase Storage) so pictures follow vehicles across devices, WhatsApp
   attachment sharing with app picker, and master reset PIN recovery.
2. **Next** — conflict resolution for simultaneous edits.
3. **Later** — admin-only delete policies via the registered admin phone.
4. **Later** — Staging, offline-stress testing on physical tablets,
   production rollout.

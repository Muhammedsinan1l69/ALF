-- ============================================================================
--  AF CARS - SUPABASE / POSTGRESQL SCHEMA
--  ----------------------------------------------------------------------------
--  Run this whole file once in the Supabase SQL Editor:
--    Supabase Dashboard -> SQL Editor -> New query -> paste -> Run
--
--  After this file runs, still do these one-time steps in the dashboard:
--    1) Authentication -> Sign In / Up -> enable "Anonymous sign-ins"
--    2) Realtime -> enable Realtime for tables: vehicles, leads,
--       test_drives, settings (or run the ALTER PUBLICATION block below,
--       which does the same thing).
--    3) Project Settings -> API -> copy the Project URL and anon/public key
--       into lib/core/supabase/supabase_options.dart in the Flutter app.
--
--  Timestamps are stored as BIGINT milliseconds since epoch, matching the
--  Dart model maps (createdAt/updatedAt/timeOut/timeIn are millis).
-- ============================================================================


-- ============================================================================
--  1. TABLES
-- ============================================================================

create table if not exists public.vehicles (
  id                text primary key,
  brand             text not null default 'Unknown',
  model             text not null default '',
  year              integer not null,
  price             double precision not null default 0,
  odometer_km       integer not null default 0,
  condition         text not null default '',
  showroom_location text not null default 'Showroom',
  registration      text not null default '',
  fuel_type         text not null default 'petrol',
  transmission      text not null default 'manual',
  owner_count       integer not null default 1,
  ownership_type    text not null default 'owned',
  status            text not null default 'available',
  photos            jsonb not null default '[]'::jsonb,
  created_at        bigint not null,
  updated_at        bigint not null,
  is_dirty          boolean not null default true
);

create table if not exists public.leads (
  id                  text primary key,
  customer_name       text not null default 'Unknown',
  phone               text not null default '',
  location            text not null default '',
  vehicle_of_interest text not null default '',
  budget_min          double precision,
  budget_max          double precision,
  referral_source     text not null default 'walkIn',
  status              text not null default 'newLead',
  notes               text not null default '',
  created_at          bigint not null,
  updated_at          bigint not null,
  is_dirty            boolean not null default true
);

create table if not exists public.test_drives (
  id            text primary key,
  vehicle_id    text not null references public.vehicles (id) on delete cascade,
  vehicle_title text not null default '',
  salesman_name text not null default '',
  mileage_out   integer not null default 0,
  mileage_in    integer,
  time_out      bigint not null,
  time_in       bigint,
  distance_km   integer,
  status        text not null default 'active',
  is_dirty      boolean not null default true
);

-- Shared app settings. The app uses a single row with id = 'app' for the
-- showroom name, admin phone and hashed admin PIN (pin_record is JSON).
create table if not exists public.settings (
  id            text primary key,
  showroom_name text not null default 'ALF Cars Showroom',
  admin_phone   text,
  pin_record    jsonb,
  updated_at    bigint
);

-- Smart-match alerts: created automatically by the trigger below when a
-- newly added vehicle matches an open lead (same behaviour as the old
-- Firebase onVehicleCreated function).
create table if not exists public.alerts (
  id           text primary key, -- "<leadId>|<vehicleId>"
  lead_id      text not null references public.leads (id) on delete cascade,
  vehicle_id   text not null references public.vehicles (id) on delete cascade,
  acknowledged boolean not null default false,
  created_at   bigint not null default (extract(epoch from now()) * 1000)::bigint
);


-- ============================================================================
--  2. INDEXES
-- ============================================================================

create index if not exists idx_vehicles_status
  on public.vehicles (status);
create index if not exists idx_vehicles_brand_model
  on public.vehicles (brand, model);
create index if not exists idx_vehicles_updated_at
  on public.vehicles (updated_at desc);

create index if not exists idx_leads_status
  on public.leads (status);
create index if not exists idx_leads_created_at
  on public.leads (created_at desc);
create index if not exists idx_leads_vehicle_of_interest
  on public.leads (vehicle_of_interest);

create index if not exists idx_test_drives_vehicle_id
  on public.test_drives (vehicle_id);
create index if not exists idx_test_drives_status
  on public.test_drives (status);
create index if not exists idx_test_drives_time_out
  on public.test_drives (time_out desc);

create index if not exists idx_alerts_lead_id
  on public.alerts (lead_id);
create index if not exists idx_alerts_vehicle_id
  on public.alerts (vehicle_id);
create index if not exists idx_alerts_acknowledged
  on public.alerts (acknowledged);


-- ============================================================================
--  3. ROW LEVEL SECURITY
--  ----------------------------------------------------------------------------
--  The app signs every staff tablet in anonymously (Supabase Auth -> enable
--  "Anonymous sign-ins"). Authenticated devices can read and write showroom
--  data. To restrict deletes to admins only, add an Edge Function that sets
--  app_metadata.admin on the admin user and add an extra policy here.
-- ============================================================================

alter table public.vehicles   enable row level security;
alter table public.leads      enable row level security;
alter table public.test_drives enable row level security;
alter table public.settings   enable row level security;
alter table public.alerts     enable row level security;

drop policy if exists "vehicles_staff_all"   on public.vehicles;
drop policy if exists "leads_staff_all"      on public.leads;
drop policy if exists "test_drives_staff_all" on public.test_drives;
drop policy if exists "settings_staff_all"   on public.settings;
drop policy if exists "alerts_staff_all"     on public.alerts;

create policy "vehicles_staff_all" on public.vehicles
  for all to authenticated
  using (true)
  with check (true);

create policy "leads_staff_all" on public.leads
  for all to authenticated
  using (true)
  with check (true);

create policy "test_drives_staff_all" on public.test_drives
  for all to authenticated
  using (true)
  with check (true);

create policy "settings_staff_all" on public.settings
  for all to authenticated
  using (true)
  with check (true);

create policy "alerts_staff_all" on public.alerts
  for all to authenticated
  using (true)
  with check (true);

-- Anonymous (not signed in) users must not see any showroom data.
revoke all on public.vehicles, public.leads, public.test_drives,
        public.settings, public.alerts from anon;
grant all on public.vehicles, public.leads, public.test_drives,
        public.settings, public.alerts to authenticated;
grant usage on schema public to anon, authenticated;


-- ============================================================================
--  4. REALTIME (live multi-device sync)
--  ----------------------------------------------------------------------------
--  Enables Supabase Realtime for the tables the app listens to. Safe to
--  re-run; already-added tables are skipped.
-- ============================================================================

do $$
begin
  alter publication supabase_realtime add table public.vehicles;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.leads;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.test_drives;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.settings;
exception when duplicate_object then null;
end $$;


-- ============================================================================
--  5. STORAGE BUCKET FOR VEHICLE PHOTOS
--  ----------------------------------------------------------------------------
--  Creates a public bucket named "vehicles". The app uploads photos to
--  <vehicleId>/<file> inside it and shares the public URL on WhatsApp.
-- ============================================================================

insert into storage.buckets (id, name, public)
values ('vehicles', 'vehicles', true)
on conflict (id) do nothing;

drop policy if exists "vehicles_public_read"   on storage.objects;
drop policy if exists "vehicles_auth_upload"   on storage.objects;
drop policy if exists "vehicles_auth_update"   on storage.objects;
drop policy if exists "vehicles_auth_delete"   on storage.objects;

create policy "vehicles_public_read" on storage.objects
  for select
  using (bucket_id = 'vehicles');

create policy "vehicles_auth_upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'vehicles');

create policy "vehicles_auth_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'vehicles')
  with check (bucket_id = 'vehicles');

create policy "vehicles_auth_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'vehicles');


-- ============================================================================
--  6. SMART-MATCH ALERT TRIGGER
--  ----------------------------------------------------------------------------
--  Replaces the old Firebase "onVehicleCreated" function: when a new vehicle
--  is inserted, it looks for open leads (New / Contacted) whose "vehicle of
--  interest" text appears in the vehicle title (or vice-versa) and writes an
--  alert row.
-- ============================================================================

create or replace function public.create_smart_match_alerts()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  r record;
  vehicle_title text;
begin
  vehicle_title := lower(
    coalesce(new.brand, '') || ' ' ||
    coalesce(new.model, '') || ' ' ||
    coalesce(new.year::text, '')
  );

  for r in
    select id, lower(coalesce(vehicle_of_interest, '')) as interest
    from public.leads
    where status in ('newLead', 'contacted')
      and length(coalesce(vehicle_of_interest, '')) > 0
  loop
    if position(r.interest in vehicle_title) > 0
       or position(vehicle_title in r.interest) > 0 then
      insert into public.alerts (id, lead_id, vehicle_id, acknowledged, created_at)
      values (
        r.id || '|' || new.id,
        r.id,
        new.id,
        false,
        (extract(epoch from now()) * 1000)::bigint
      )
      on conflict (id) do nothing;
    end if;
  end loop;

  return new;
end;
$$;

drop trigger if exists vehicles_after_insert_smart_match on public.vehicles;
create trigger vehicles_after_insert_smart_match
after insert on public.vehicles
for each row
execute function public.create_smart_match_alerts();


-- ============================================================================
--  7. SEED THE SETTINGS ROW
--  ----------------------------------------------------------------------------
--  Creates the single shared settings row the app upserts into. The first
--  device that sets an admin phone / PIN will push it into this row.
-- ============================================================================

insert into public.settings (id, showroom_name, updated_at)
values ('app', 'ALF Cars Showroom', (extract(epoch from now()) * 1000)::bigint)
on conflict (id) do nothing;


-- Done. The Flutter app now syncs vehicles, leads, test drives and settings
-- through Supabase instead of Firebase.

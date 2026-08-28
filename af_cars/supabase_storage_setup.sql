-- AF Cars - Supabase Storage setup for vehicle photos
-- ---------------------------------------------------------
-- Run this once in the Supabase SQL Editor:
--   Dashboard -> SQL Editor -> New query -> paste -> Run
-- It is safe to run multiple times (idempotent).

-- 1) Create the 'vehicles' bucket (id/name must match the app exactly).
--    Public = true so every device can load the image URLs directly.
insert into storage.buckets (id, name, public)
values ('vehicles', 'vehicles', true)
on conflict (id) do update set public = true;

-- 2) Allow anyone (including the anonymous staff session) to read photos.
drop policy if exists "Public read vehicles" on storage.objects;
create policy "Public read vehicles"
  on storage.objects for select
  using (bucket_id = 'vehicles');

-- Allow authenticated staff devices to read bucket metadata (needed by the
-- app's Settings storage check and any bucket listing).
drop policy if exists "Authenticated read buckets" on storage.buckets;
create policy "Authenticated read buckets"
  on storage.buckets for select
  to authenticated
  using (true);

-- 3) Allow authenticated staff devices to upload / replace / delete photos.
drop policy if exists "Authenticated upload vehicles" on storage.objects;
create policy "Authenticated upload vehicles"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'vehicles');

drop policy if exists "Authenticated update vehicles" on storage.objects;
create policy "Authenticated update vehicles"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'vehicles');

drop policy if exists "Authenticated delete vehicles" on storage.objects;
create policy "Authenticated delete vehicles"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'vehicles');

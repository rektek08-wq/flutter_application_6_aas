-- ============================================================================
--  KLASIK — Skema Database, Trigger, RLS, dan Storage
--  Jalankan di Supabase SQL Editor (role: postgres).
--  Idempoten untuk function, trigger, dan policy; aman dijalankan ulang.
-- ============================================================================

-- ----------------------------------------------------------------------------
--  0) Fungsi bantu: updated_at otomatis
-- ----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ----------------------------------------------------------------------------
--  1) profiles — 1 baris per user auth.users
-- ----------------------------------------------------------------------------
create table if not exists public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  full_name   text not null default '' check (char_length(full_name) <= 80),
  city        text not null default '' check (char_length(city) <= 60),
  whatsapp    text not null default ''
              check (whatsapp = '' or whatsapp ~ '^62[0-9]{8,13}$'),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Trigger: buat profil otomatis saat user baru mendaftar.
-- Hanya full_name yang diambil dari metadata; kota & WhatsApp diisi lewat
-- layar "Lengkapi Profil" agar tervalidasi aplikasi (menghindari signUp gagal
-- karena CHECK constraint).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Security definer hanya boleh dieksekusi oleh trigger, bukan via RPC.
revoke all on function public.handle_new_user() from public;
revoke all on function public.handle_new_user() from anon, authenticated;

-- ----------------------------------------------------------------------------
--  2) vehicles
-- ----------------------------------------------------------------------------
create table if not exists public.vehicles (
  id               uuid primary key default gen_random_uuid(),
  seller_id        uuid not null references public.profiles (id) on delete cascade,
  title            text not null check (char_length(title) between 5 and 100),
  category         text not null check (category in ('mobil', 'motor')),
  year             smallint not null check (year between 1900 and 2100),
  price            bigint not null check (price > 0),
  city             text not null check (char_length(city) between 2 and 60),
  cc               integer not null check (cc between 50 and 20000),
  transmission     text not null check (transmission in ('manual', 'otomatis')),
  document_status  text not null
                   check (document_status in ('lengkap_hidup', 'lengkap_pajak_mati', 'surat_sebelah')),
  condition        text not null
                   check (condition in ('original', 'restorasi', 'bahan')),
  description      text not null default '' check (char_length(description) <= 2000),
  status           text not null default 'tersedia'
                   check (status in ('tersedia', 'terjual')),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index if not exists idx_vehicles_created_at on public.vehicles (created_at desc);
create index if not exists idx_vehicles_category   on public.vehicles (category);
create index if not exists idx_vehicles_status     on public.vehicles (status);
create index if not exists idx_vehicles_seller_id  on public.vehicles (seller_id);
create index if not exists idx_vehicles_price      on public.vehicles (price);
create index if not exists idx_vehicles_year       on public.vehicles (year);

drop trigger if exists trg_vehicles_updated_at on public.vehicles;
create trigger trg_vehicles_updated_at
  before update on public.vehicles
  for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
--  3) vehicle_images — 1-3 foto per kendaraan, path di bucket vehicle-photos
-- ----------------------------------------------------------------------------
create table if not exists public.vehicle_images (
  id            uuid primary key default gen_random_uuid(),
  vehicle_id    uuid not null references public.vehicles (id) on delete cascade,
  storage_path  text not null unique,
  sort_order    smallint not null default 0 check (sort_order between 0 and 2),
  created_at    timestamptz not null default now()
);

create index if not exists idx_vehicle_images_vehicle
  on public.vehicle_images (vehicle_id, sort_order);

create or replace function public.enforce_vehicle_image_limit()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if (select count(*) from public.vehicle_images where vehicle_id = new.vehicle_id) >= 3 then
    raise exception 'Maksimal 3 foto per kendaraan' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_vehicle_images_limit on public.vehicle_images;
create trigger trg_vehicle_images_limit
  before insert on public.vehicle_images
  for each row execute function public.enforce_vehicle_image_limit();

-- ----------------------------------------------------------------------------
--  4) favorites
-- ----------------------------------------------------------------------------
create table if not exists public.favorites (
  user_id     uuid not null references public.profiles (id) on delete cascade,
  vehicle_id  uuid not null references public.vehicles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, vehicle_id)
);

create index if not exists idx_favorites_vehicle on public.favorites (vehicle_id);

-- ----------------------------------------------------------------------------
--  5) Row Level Security + Policies
-- ----------------------------------------------------------------------------
alter table public.profiles       enable row level security;
alter table public.vehicles       enable row level security;
alter table public.vehicle_images enable row level security;
alter table public.favorites      enable row level security;

-- Hak akses tabel. Supabase default privilege memberi ALL ke anon/authenticated;
-- kita persempit agar anon hanya bisa membaca data publik.
grant usage on schema public to anon, authenticated;

-- REVOKE juga dilakukan untuk authenticated: default privilege Supabase memberi
-- ALL (termasuk TRUNCATE yang tidak terkena RLS). Cukup SELECT/INSERT/UPDATE/DELETE.
revoke all on public.profiles, public.vehicles, public.vehicle_images, public.favorites
  from anon, authenticated;
grant select on public.profiles, public.vehicles, public.vehicle_images to anon;

grant select on public.profiles, public.vehicles, public.vehicle_images, public.favorites
  to authenticated;
grant insert, update, delete
  on public.profiles, public.vehicles, public.vehicle_images, public.favorites
  to authenticated;

-- 5a) profiles ---------------------------------------------------------------
-- SELECT sengaja publik: pembeli (termasuk tamu) perlu melihat nama, kota, dan
-- WhatsApp penjual. Jangan menambah kolom sensitif (email, NIK, dokumen) di sini.
drop policy if exists "profiles_select_public" on public.profiles;
create policy "profiles_select_public"
  on public.profiles for select
  to anon, authenticated
  using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (id = (select auth.uid()));

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Tidak ada policy DELETE untuk profiles dari client; penghapusan akun
-- dilakukan admin/service role dan otomatis cascade ke profiles.

-- 5b) vehicles ---------------------------------------------------------------
drop policy if exists "vehicles_select_public" on public.vehicles;
create policy "vehicles_select_public"
  on public.vehicles for select
  to anon, authenticated
  using (true);

drop policy if exists "vehicles_insert_own" on public.vehicles;
create policy "vehicles_insert_own"
  on public.vehicles for insert
  to authenticated
  with check (seller_id = (select auth.uid()));

drop policy if exists "vehicles_update_own" on public.vehicles;
create policy "vehicles_update_own"
  on public.vehicles for update
  to authenticated
  using (seller_id = (select auth.uid()))
  with check (seller_id = (select auth.uid()));

drop policy if exists "vehicles_delete_own" on public.vehicles;
create policy "vehicles_delete_own"
  on public.vehicles for delete
  to authenticated
  using (seller_id = (select auth.uid()));

-- 5c) vehicle_images ---------------------------------------------------------
drop policy if exists "vehicle_images_select_public" on public.vehicle_images;
create policy "vehicle_images_select_public"
  on public.vehicle_images for select
  to anon, authenticated
  using (true);

drop policy if exists "vehicle_images_insert_own" on public.vehicle_images;
create policy "vehicle_images_insert_own"
  on public.vehicle_images for insert
  to authenticated
  with check (
    exists (
      select 1 from public.vehicles v
      where v.id = vehicle_images.vehicle_id
        and v.seller_id = (select auth.uid())
    )
  );

drop policy if exists "vehicle_images_update_own" on public.vehicle_images;
create policy "vehicle_images_update_own"
  on public.vehicle_images for update
  to authenticated
  using (
    exists (
      select 1 from public.vehicles v
      where v.id = vehicle_images.vehicle_id
        and v.seller_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.vehicles v
      where v.id = vehicle_images.vehicle_id
        and v.seller_id = (select auth.uid())
    )
  );

drop policy if exists "vehicle_images_delete_own" on public.vehicle_images;
create policy "vehicle_images_delete_own"
  on public.vehicle_images for delete
  to authenticated
  using (
    exists (
      select 1 from public.vehicles v
      where v.id = vehicle_images.vehicle_id
        and v.seller_id = (select auth.uid())
    )
  );

-- 5d) favorites --------------------------------------------------------------
drop policy if exists "favorites_select_own" on public.favorites;
create policy "favorites_select_own"
  on public.favorites for select
  to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "favorites_insert_own" on public.favorites;
create policy "favorites_insert_own"
  on public.favorites for insert
  to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "favorites_update_own" on public.favorites;
create policy "favorites_update_own"
  on public.favorites for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "favorites_delete_own" on public.favorites;
create policy "favorites_delete_own"
  on public.favorites for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- ----------------------------------------------------------------------------
--  6) Storage: bucket vehicle-photos + policies
--     Pola path wajib: {auth.uid()}/{vehicleId}/{nama-file}
-- ----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'vehicle-photos',
  'vehicle-photos',
  true,
  5242880, -- 5 MB per file
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

-- PENTING: bucket sudah public, jadi unduhan via Public URL tidak butuh policy.
-- Jangan menambah policy SELECT longgar (bucket_id = 'vehicle-photos') karena
-- membuat semua objek bisa di-list (melanggar lint public_bucket_allows_listing).
-- Policy SELECT di bawah hanya untuk folder milik user sendiri; dibutuhkan
-- Storage untuk list/overwrite/hapus objek miliknya.
drop policy if exists "vehicle_photos_select_own" on storage.objects;
create policy "vehicle_photos_select_own"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'vehicle-photos'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists "vehicle_photos_insert_own" on storage.objects;
create policy "vehicle_photos_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'vehicle-photos'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists "vehicle_photos_update_own" on storage.objects;
create policy "vehicle_photos_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'vehicle-photos'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  )
  with check (
    bucket_id = 'vehicle-photos'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

drop policy if exists "vehicle_photos_delete_own" on storage.objects;
create policy "vehicle_photos_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'vehicle-photos'
    and (storage.foldername(name))[1] = (select auth.uid()::text)
  );

-- ============================================================================
--  Verifikasi cepat (opsional, jalankan manual):
--    select tablename, rowsecurity from pg_tables
--     where schemaname = 'public'
--       and tablename in ('profiles','vehicles','vehicle_images','favorites');
--    select id, public, file_size_limit, allowed_mime_types
--      from storage.buckets where id = 'vehicle-photos';
--    select tablename, policyname from pg_policies
--     where schemaname in ('public','storage') order by 1, 2;
-- ============================================================================

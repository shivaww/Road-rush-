-- Road Rush — Supabase Database Schema (8.1 km Big Track)
-- Run this in Supabase Dashboard -> SQL Editor for fresh projects.
-- For existing projects, run migration_big_track.sql instead.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 3 and 16),
  created_at timestamptz not null default now()
);

create table if not exists public.race_times (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  time_ms int not null check (time_ms between 140000 and 360000),
  created_at timestamptz not null default now()
);

create index if not exists idx_race_times_time_ms on public.race_times (time_ms asc);

alter table public.profiles enable row level security;
alter table public.race_times enable row level security;

grant select, insert, update on public.profiles to authenticated;
grant select, insert on public.race_times to authenticated;

drop policy if exists "read profiles" on public.profiles;
create policy "read profiles" on public.profiles
  for select to authenticated using (true);

drop policy if exists "insert own profile" on public.profiles;
create policy "insert own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "update own profile" on public.profiles;
create policy "update own profile" on public.profiles
  for update to authenticated using ((select auth.uid()) = id);

drop policy if exists "read times" on public.race_times;
create policy "read times" on public.race_times
  for select to authenticated using (true);

drop policy if exists "insert own time" on public.race_times;
create policy "insert own time" on public.race_times
  for insert to authenticated with check ((select auth.uid()) = user_id);

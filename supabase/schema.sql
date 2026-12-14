-- Tropiq database (Supabase / Postgres)
-- Paste this whole file into Supabase: SQL Editor -> New query -> Run.
-- Safe to run more than once: it skips what already exists and adds what is missing.
-- Every user can only see and change their own garden. Community messages are
-- readable by any signed-in user until they expire (2 or 24 hours).

-- ---------- tables ----------
create table if not exists public.settings (
  user_id      uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  display_name text check (char_length(display_name) <= 40),
  clim         jsonb not null default '{}'::jsonb,   -- location or own averages, climate zone
  home         jsonb not null default '{}'::jsonb,   -- heater, aircon, humidifier, room feel
  prefs        jsonb not null default '{}'::jsonb,   -- background, pets, calendar filter
  updated_at   timestamptz not null default now()
);

create table if not exists public.plants (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  species    text not null,
  name       text not null check (char_length(name) between 1 and 40),
  place      text not null default 'indoor' check (place in ('indoor','pot','garden','farm')),
  pot_cm     int  check (pot_cm between 1 and 300),
  area_m2    numeric check (area_m2 > 0),
  material   text,
  drainage   text,
  light      text,
  photo_path text,                                    -- file in the plant-photos bucket
  state      jsonb not null default '{}'::jsonb,      -- learned factors, diagnosis, sensor readings
  added_at   timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists plants_user_idx on public.plants (user_id);

-- the event log: every watering, feeding, diagnosis... schedules are worked out from it
create table if not exists public.events (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  plant_id    uuid references public.plants(id) on delete cascade,
  type        text not null check (char_length(type) <= 40),
  data        jsonb not null default '{}'::jsonb,
  happened_at timestamptz not null default now()
);
create index if not exists events_user_time_idx on public.events (user_id, happened_at desc);
create index if not exists events_plant_idx on public.events (plant_id);

create table if not exists public.cuttings (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  from_plant uuid references public.plants(id) on delete set null,
  species    text not null,
  method     text not null,
  stage      int  not null default 0 check (stage between 0 and 4),
  count      int  not null default 1 check (count between 1 and 100),
  started_at timestamptz not null default now(),
  changed_at timestamptz not null default now()
);
create index if not exists cuttings_user_idx on public.cuttings (user_id);

create table if not exists public.messages (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  author     text not null check (char_length(author) between 1 and 40),
  body       text not null check (char_length(body) between 1 and 240),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '2 hours'
);
create index if not exists messages_expiry_idx on public.messages (expires_at);

-- the server sets the time, and no message can live longer than 24 hours
create or replace function public.messages_stamp() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.created_at := now();
  if new.expires_at is null or new.expires_at > now() + interval '24 hours' then
    new.expires_at := now() + interval '24 hours';
  end if;
  if new.expires_at < now() + interval '5 minutes' then
    new.expires_at := now() + interval '2 hours';
  end if;
  return new;
end $$;
drop trigger if exists messages_stamp on public.messages;
create trigger messages_stamp before insert on public.messages
  for each row execute function public.messages_stamp();

-- ---------- security: row level security ----------
alter table public.settings enable row level security;
alter table public.plants   enable row level security;
alter table public.events   enable row level security;
alter table public.cuttings enable row level security;
alter table public.messages enable row level security;

drop policy if exists "own settings" on public.settings;
create policy "own settings" on public.settings for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "own plants" on public.plants;
create policy "own plants" on public.plants for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "own events" on public.events;
create policy "own events" on public.events for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "own cuttings" on public.cuttings;
create policy "own cuttings" on public.cuttings for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

drop policy if exists "read live messages" on public.messages;
create policy "read live messages" on public.messages for select to authenticated
  using (expires_at > now());
drop policy if exists "post as yourself" on public.messages;
create policy "post as yourself" on public.messages for insert to authenticated
  with check (user_id = (select auth.uid()));
drop policy if exists "delete own messages" on public.messages;
create policy "delete own messages" on public.messages for delete to authenticated
  using (user_id = (select auth.uid()));

-- live updates for the community wall
do $$ begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages') then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;

-- ---------- photo storage ----------
-- private bucket; each user's photos live in a folder named after their user id
insert into storage.buckets (id, name, public) values ('plant-photos', 'plant-photos', false)
on conflict (id) do nothing;

drop policy if exists "read own photos" on storage.objects;
create policy "read own photos" on storage.objects for select to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "upload own photos" on storage.objects;
create policy "upload own photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "update own photos" on storage.objects;
create policy "update own photos" on storage.objects for update to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists "delete own photos" on storage.objects;
create policy "delete own photos" on storage.objects for delete to authenticated
  using (bucket_id = 'plant-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

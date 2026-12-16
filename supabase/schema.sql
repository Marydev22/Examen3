-- Ejecutar una vez en Supabase: SQL Editor > New query > pegar > Run.
-- Se puede volver a ejecutar sin perder datos.

-- 1. Tablas ------------------------------------------------------------------
create table if not exists public.trips (
  id            text primary key,
  vehicle       text not null,
  delivery_lat  double precision not null,
  delivery_lng  double precision not null,
  created_at    timestamptz not null default now()
);

create table if not exists public.positions (
  id           bigint generated always as identity primary key,
  trip_id      text not null references public.trips (id),
  lat          double precision not null,
  lng          double precision not null,
  speed        double precision,
  recorded_at  timestamptz not null default now()
);

create table if not exists public.braking_events (
  id            bigint generated always as identity primary key,
  trip_id       text not null references public.trips (id),
  magnitude     double precision not null,
  lat           double precision,
  lng           double precision,
  source        text not null check (source in ('real', 'simulated')),
  is_dangerous  boolean not null default false,
  occurred_at   timestamptz not null default now()
);

create table if not exists public.messages (
  id          bigint generated always as identity primary key,
  trip_id     text not null references public.trips (id),
  sender      text not null check (sender in ('driver', 'supervisor', 'system')),
  body        text not null,
  created_at  timestamptz not null default now()
);

-- Traslado de ejemplo (datos quemados).
insert into public.trips (id, vehicle, delivery_lat, delivery_lng)
values ('TR-001', 'Sedán 0 km', -0.2105, -78.4910)
on conflict (id) do nothing;

-- 2. Permisos para la app (rol anon) -----------------------------------------
-- Solo leer e insertar: la app no puede modificar ni borrar el historial.
grant usage on schema public to anon;

grant select on public.trips to anon;
grant select, insert on public.positions      to anon;
grant select, insert on public.braking_events to anon;
grant select, insert on public.messages       to anon;

-- 3. Row Level Security ------------------------------------------------------
alter table public.trips          enable row level security;
alter table public.positions      enable row level security;
alter table public.braking_events enable row level security;
alter table public.messages       enable row level security;

drop policy if exists anon_read on public.trips;
create policy anon_read on public.trips for select to anon using (true);

drop policy if exists anon_read on public.positions;
create policy anon_read on public.positions for select to anon using (true);
drop policy if exists anon_insert on public.positions;
create policy anon_insert on public.positions for insert to anon with check (true);

drop policy if exists anon_read on public.braking_events;
create policy anon_read on public.braking_events for select to anon using (true);
drop policy if exists anon_insert on public.braking_events;
create policy anon_insert on public.braking_events for insert to anon with check (true);

drop policy if exists anon_read on public.messages;
create policy anon_read on public.messages for select to anon using (true);
drop policy if exists anon_insert on public.messages;
create policy anon_insert on public.messages for insert to anon with check (true);

-- 4. Tiempo real -------------------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array['messages', 'positions', 'braking_events'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- v29: Weekly Setup (rezervasyon listesi, nöbetçi müdür, etkinlikler). Supabase > SQL Editor'de bir kez çalıştırın.
begin;

create table public.hotel_imports (
  week_start date primary key check (extract(isodow from week_start) = 1),
  file_name text not null,
  row_count int not null,
  imported_by uuid references public.profiles(id) on delete set null,
  imported_at timestamptz not null default now()
);

create table public.hotel_reservations (
  id bigint generated always as identity primary key,
  week_start date not null references public.hotel_imports(week_start) on delete cascade,
  room_no text, agency text, voucher text, guests text, vip text,
  rooms int not null default 0,
  arrival date not null, departure date not null,
  adults int not null default 0, children int not null default 0,
  rate_type text, market text, special text, rez_id text
);
create index on public.hotel_reservations (week_start);

create table public.duty_managers (
  duty_date date primary key,
  full_name text not null,
  title text, phone text
);

create table public.hotel_events (
  id uuid primary key default gen_random_uuid(),
  event_date date not null,
  venue text not null check (venue in ('Fogo','Boulvard','Skyline')),
  kind text not null default 'Konser' check (kind in ('Konser','Party','Diğer')),
  start_time time,
  title text not null check (length(trim(title)) > 0),
  created_by uuid default auth.uid() references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.hotel_events (event_date);

-- Okuma: aktif personel. Yazma: yalnızca Admin ve Manager (ikisinin de role değeri 'admin').
do $$
declare t text;
begin
  foreach t in array array['hotel_imports','hotel_reservations','duty_managers','hotel_events'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy %I on public.%I for select to authenticated using (public.my_role() is not null)', t || '_read', t);
    execute format('create policy %I on public.%I for all to authenticated using (public.my_role() = ''admin'') with check (public.my_role() = ''admin'')', t || '_write', t);
  end loop;
end $$;

-- Haftanın listesi tek işlemde değiştirilir
create function public.import_reservations(p jsonb) returns int
language plpgsql security invoker set search_path = public as $$
declare ws date := (p->>'week_start')::date; n int;
begin
  if my_role() is distinct from 'admin' then raise exception 'Yetkisiz.'; end if;
  delete from hotel_imports where week_start = ws;
  insert into hotel_imports (week_start, file_name, row_count, imported_by)
    values (ws, p->>'file_name', jsonb_array_length(p->'rows'), auth.uid());
  insert into hotel_reservations (week_start, room_no, agency, voucher, guests, vip, rooms, arrival, departure, adults, children, rate_type, market, special, rez_id)
    select ws, r.room_no, r.agency, r.voucher, r.guests, r.vip, r.rooms, r.arrival, r.departure, r.adults, r.children, r.rate_type, r.market, r.special, r.rez_id
    from jsonb_to_recordset(p->'rows') as r(room_no text, agency text, voucher text, guests text, vip text, rooms int,
      arrival date, departure date, adults int, children int, rate_type text, market text, special text, rez_id text);
  get diagnostics n = row_count;
  return n;
end $$;
revoke execute on function public.import_reservations(jsonb) from public, anon;
grant execute on function public.import_reservations(jsonb) to authenticated;

alter publication supabase_realtime add table public.hotel_imports, public.duty_managers, public.hotel_events;

commit;

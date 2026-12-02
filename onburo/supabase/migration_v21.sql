-- v21: Vardiya planı (haftalık Excel planının uygulamaya alınması)
-- Yalnızca yeni tablo ve fonksiyon ekler; mevcut verilere dokunmaz. Uygulama yayınlanmadan ÖNCE çalıştırılmalı.
begin;

-- Kişi anahtarı: Türkçe harfler sadeleşir, küçük harf, tek boşluk. lib/shiftplan.js içindeki normName() ile aynı sonucu verir.
create function norm_name(t text) returns text language sql immutable set search_path = public as $$
  select btrim(regexp_replace(lower(translate(coalesce(t, ''), 'İIıŞşĞğÜüÖöÇç', 'iiissgguuoocc')), '\s+', ' ', 'g')) $$;

-- Vardiya tipleri. Saatler Kıbrıs duvar saatidir. *_offset: 0 = plandaki günün kendisi, 1 = ertesi gün.
-- C vardiyası: Pazartesi için yazılan C, Salı 00:00-08:00 arasıdır. "A + F": A'nın başlangıcı, F'nin bitişi.
create table shift_types (
  code text primary key check (code ~ '^[A-Z]$'),
  label text not null,
  start_time time not null, start_offset int not null default 0 check (start_offset in (0, 1)),
  end_time time not null,   end_offset int not null default 0 check (end_offset in (0, 1)),
  sort int not null default 0
);
insert into shift_types (code, label, start_time, start_offset, end_time, end_offset, sort) values
  ('A', 'A vardiyası', '08:00', 0, '16:00', 0, 1),
  ('B', 'B vardiyası', '16:00', 0, '00:00', 1, 2),
  ('C', 'C vardiyası (gece)', '00:00', 1, '08:00', 1, 3),
  ('D', 'D vardiyası', '12:00', 0, '20:00', 0, 4),
  ('E', 'E vardiyası', '09:00', 0, '18:00', 0, 5),
  ('F', 'F vardiyası', '10:00', 0, '18:00', 0, 6),
  ('M', 'M vardiyası', '18:00', 0, '02:00', 1, 7);

-- Vardiya dışı durumlar
create table absence_types (
  code text primary key,
  label text not null,
  sort int not null default 0
);
insert into absence_types (code, label, sort) values
  ('OFF', 'OFF (haftalık izin)', 1),
  ('Y.I', 'Yıllık izin', 2),
  ('A.I', 'Alacak izin', 3),
  ('U.I', 'Ücretsiz izin', 4),
  ('R.I', 'Resmi izin', 5),
  ('CITY', 'Başka otelde görevli', 6);

-- Plan personeli. Uygulama hesabı olmayanlar da (ör. bellboy, buggy) listede olabilir; hesap varsa profile_id ile bağlanır.
create table staff (
  id uuid primary key default gen_random_uuid(),
  full_name text not null check (length(trim(full_name)) > 0),
  name_key text not null unique,
  title text not null default '',
  department text not null default '',
  sort_order int not null default 0,
  active boolean not null default true,
  left_on date,
  profile_id uuid unique references profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table staff_plan (
  staff_id uuid not null references staff(id) on delete cascade,
  plan_date date not null,
  start_code text references shift_types(code),
  end_code text references shift_types(code),
  absence_code text references absence_types(code),
  block text,                                   -- yalnızca Rezidans (ve santral) satırlarında: A / B / C blok
  uncertain boolean not null default false,     -- Excel'de "?" varsa
  primary key (staff_id, plan_date),
  check ((absence_code is null) <> (start_code is null)),
  check ((start_code is null) = (end_code is null))
);
create index on staff_plan (plan_date);

-- Günlük giriş / çıkış / doluluk (Excel'in üst bloğu)
create table daily_stats (
  plan_date date primary key,
  checkin int check (checkin >= 0),
  checkout int check (checkout >= 0),
  occupied_rooms int check (occupied_rooms >= 0)
);

-- Excel'in sağındaki serbest notlar (hafta başına bir metin)
create table plan_notes (
  week_start date primary key,
  body text not null default '' check (length(body) <= 5000),
  updated_at timestamptz not null default now(),
  updated_by uuid references profiles(id) on delete set null default auth.uid()
);

-- Hangi dosya ne zaman yüklendi
create table plan_imports (
  id uuid primary key default gen_random_uuid(),
  week_start date not null,
  file_name text,
  staff_count int not null,
  row_count int not null,
  imported_by uuid references profiles(id) on delete set null default auth.uid(),
  imported_at timestamptz not null default now()
);

-- Ayrılan personel işaretlenince tarih yazılır, geri açılınca silinir
create function stamp_staff() returns trigger language plpgsql set search_path = public as $$
begin
  if new.active is false and old.active then new.left_on := (now() at time zone 'Europe/Nicosia')::date;
  elsif new.active and not old.active then new.left_on := null; end if;
  new.id := old.id; new.name_key := old.name_key; new.full_name := old.full_name; new.created_at := old.created_at;
  return new;
end $$;
revoke execute on function stamp_staff() from public, anon, authenticated;
create trigger staff_stamp before update on staff for each row execute function stamp_staff();

-- Excel yüklemesi tek işlemde (hepsi ya da hiçbiri). Yalnızca admin / süpervizör.
-- p = { file_name, weeks: [{ week_start, notes, stats: [{date, checkin, checkout, occupied}],
--        staff: [{ name, title, dept, sort, days: [{date, start, end, absence, block, uncertain}] }] }],
--       deactivate: [staff_id, ...] }
-- Yüklenen haftanın eski planı silinip dosyadakiyle değiştirilir. Dosyadaki personel yoksa eklenir, pasifse yeniden açılır.
create function import_shift_plan(p jsonb) returns jsonb language plpgsql security definer set search_path = public as $$
declare
  w jsonb; s jsonb; d jsonb; sid uuid; k text; ws date; dt date;
  n_weeks int := 0; n_staff int := 0; n_rows int := 0; n_off int := 0; wrows int; wstaff int;
begin
  if coalesce(my_role(), '') not in ('admin', 'supervisor') then raise exception 'Bu işlem için yetkiniz yok.'; end if;
  if jsonb_typeof(p -> 'weeks') is distinct from 'array' or jsonb_array_length(p -> 'weeks') = 0 then raise exception 'Yüklenecek hafta yok.'; end if;

  for w in select * from jsonb_array_elements(p -> 'weeks') loop
    ws := (w ->> 'week_start')::date;
    if extract(isodow from ws) <> 1 then raise exception '% bir Pazartesi değil.', ws; end if;
    delete from staff_plan where plan_date between ws and ws + 6;
    wrows := 0; wstaff := 0;

    for s in select * from jsonb_array_elements(coalesce(w -> 'staff', '[]'::jsonb)) loop
      k := norm_name(s ->> 'name');
      if k = '' then raise exception 'Adı boş bir personel satırı var.'; end if;
      insert into staff (full_name, name_key, title, department, sort_order, active)
      values (btrim(regexp_replace(s ->> 'name', '\s+', ' ', 'g')), k, coalesce(s ->> 'title', ''), coalesce(s ->> 'dept', ''), coalesce((s ->> 'sort')::int, 0), true)
      on conflict (name_key) do update
        set title = excluded.title, department = excluded.department, sort_order = excluded.sort_order, active = true
      returning id into sid;
      wstaff := wstaff + 1;

      -- Uygulama hesabı varsa ve ad tek bir hesapla eşleşiyorsa otomatik bağla
      update staff st set profile_id = pr.id
        from (select id from profiles where norm_name(full_name) = k) pr
        where st.id = sid and st.profile_id is null
          and (select count(*) from profiles where norm_name(full_name) = k) = 1
          and not exists (select 1 from staff x where x.profile_id = pr.id);

      for d in select * from jsonb_array_elements(coalesce(s -> 'days', '[]'::jsonb)) loop
        dt := (d ->> 'date')::date;
        if dt < ws or dt > ws + 6 then raise exception '% tarihi % haftasının dışında.', dt, ws; end if;
        insert into staff_plan (staff_id, plan_date, start_code, end_code, absence_code, block, uncertain)
        values (sid, dt, nullif(d ->> 'start', ''), nullif(d ->> 'end', ''), nullif(d ->> 'absence', ''),
                nullif(btrim(d ->> 'block'), ''), coalesce((d ->> 'uncertain')::boolean, false));
        wrows := wrows + 1;
      end loop;
    end loop;

    for d in select * from jsonb_array_elements(coalesce(w -> 'stats', '[]'::jsonb)) loop
      dt := (d ->> 'date')::date;
      if dt < ws or dt > ws + 6 then raise exception '% tarihi % haftasının dışında.', dt, ws; end if;
      insert into daily_stats (plan_date, checkin, checkout, occupied_rooms)
      values (dt, (d ->> 'checkin')::int, (d ->> 'checkout')::int, (d ->> 'occupied')::int)
      on conflict (plan_date) do update set checkin = excluded.checkin, checkout = excluded.checkout, occupied_rooms = excluded.occupied_rooms;
    end loop;

    if coalesce(btrim(w ->> 'notes'), '') <> '' then
      insert into plan_notes (week_start, body, updated_at, updated_by) values (ws, btrim(w ->> 'notes'), now(), auth.uid())
      on conflict (week_start) do update set body = excluded.body, updated_at = now(), updated_by = auth.uid();
    else
      delete from plan_notes where week_start = ws;
    end if;

    insert into plan_imports (week_start, file_name, staff_count, row_count) values (ws, left(p ->> 'file_name', 200), wstaff, wrows);
    n_weeks := n_weeks + 1; n_staff := n_staff + wstaff; n_rows := n_rows + wrows;
  end loop;

  -- Dosyada artık olmayan (ayrılan) personel
  update staff set active = false where active and id in (select value::uuid from jsonb_array_elements_text(coalesce(p -> 'deactivate', '[]'::jsonb)));
  get diagnostics n_off = row_count;

  return jsonb_build_object('weeks', n_weeks, 'staff', n_staff, 'rows', n_rows, 'deactivated', n_off);
end $$;
revoke execute on function import_shift_plan(jsonb) from public, anon;
grant execute on function import_shift_plan(jsonb) to authenticated;

-- Yetkiler: herkes okur; yazma yalnızca import_shift_plan() ile (personel bağlama/pasifleştirme dışında)
revoke all on shift_types, absence_types, staff, staff_plan, daily_stats, plan_notes, plan_imports from anon, authenticated;
grant select on shift_types, absence_types, staff, staff_plan, daily_stats, plan_notes, plan_imports to authenticated;
grant update (profile_id, active, title, department) on staff to authenticated;
grant all on shift_types, absence_types, staff, staff_plan, daily_stats, plan_notes, plan_imports to service_role;
alter table shift_types enable row level security;
alter table absence_types enable row level security;
alter table staff enable row level security;
alter table staff_plan enable row level security;
alter table daily_stats enable row level security;
alter table plan_notes enable row level security;
alter table plan_imports enable row level security;

create policy st_read on shift_types for select to authenticated using (my_role() is not null);
create policy ab_read on absence_types for select to authenticated using (my_role() is not null);
create policy staff_read on staff for select to authenticated using (my_role() is not null);
create policy staff_mgr_update on staff for update to authenticated
  using (my_role() in ('admin', 'supervisor')) with check (my_role() in ('admin', 'supervisor'));
create policy plan_read on staff_plan for select to authenticated using (my_role() is not null);
create policy stats_read on daily_stats for select to authenticated using (my_role() is not null);
create policy notes_read on plan_notes for select to authenticated using (my_role() is not null);
create policy imports_read on plan_imports for select to authenticated using (my_role() in ('admin', 'supervisor'));

commit;

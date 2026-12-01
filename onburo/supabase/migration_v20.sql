-- v20: Bilgilendirme modülü (bilgilendirme, onay, ek dosya)
-- Yalnızca yeni tablo, fonksiyon ve depo ekler; mevcut verilere dokunmaz. Uygulama yayınlanmadan ÖNCE çalıştırılmalı.
begin;

create table announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 0 and length(title) <= 200),
  body text not null check (length(trim(body)) > 0 and length(body) <= 5000),
  -- Kategori şimdilik arayüzde görünmez
  category text not null default 'diger' check (category in ('uygulama','hizmet','saat','diger')),
  priority text not null default 'normal' check (priority in ('normal','acil')),
  version int not null default 1,          -- artınca herkesten yeniden onay istenir
  created_by uuid references profiles(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  updated_by uuid references profiles(id) on delete set null,
  archived_at timestamptz,
  archived_by uuid references profiles(id) on delete set null
);

-- Onaylar sürüm bazında saklanır: yeniden onay istense de eski kayıtlar kalır
create table announcement_reads (
  announcement_id uuid not null references announcements(id),
  user_id uuid not null references profiles(id) default auth.uid(),  -- onay kayıtları kalıcıdır
  version int not null,
  read_at timestamptz not null default now(),
  primary key (announcement_id, user_id, version)
);

create table announcement_files (
  id uuid primary key default gen_random_uuid(),
  announcement_id uuid not null references announcements(id),
  path text not null unique,
  name text not null check (length(name) between 1 and 200),
  mime text not null check (mime in ('image/jpeg','image/png','application/pdf')),
  size int not null check (size between 1 and 5242880),
  created_at timestamptz not null default now(),
  check (split_part(path, '/', 1) = announcement_id::text)
);
create index on announcement_files (announcement_id);

-- Admin hepsini, süpervizör yalnızca kendi yazdığını yönetir
create function can_edit_announcement(aid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select my_role() = 'admin' or (my_role() = 'supervisor' and a.created_by = auth.uid())
                   from announcements a where a.id = aid), false) $$;
revoke execute on function can_edit_announcement(uuid) from public, anon;
grant execute on function can_edit_announcement(uuid) to authenticated;

-- Yazan, zaman ve arşiv damgalarını yalnızca veritabanı yazar
create function stamp_announcement() returns trigger language plpgsql set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null then return new; end if; -- sistem işlemleri (ör. profil silme)
  if tg_op = 'INSERT' then
    new.created_by := uid; new.created_at := now(); new.version := 1;
    new.updated_at := null; new.updated_by := null; new.archived_at := null; new.archived_by := null;
    return new;
  end if;
  new.id := old.id; new.created_at := old.created_at;
  if new.created_by is not null then new.created_by := old.created_by; end if;
  if new.version not in (old.version, old.version + 1) then raise exception 'Geçersiz sürüm.'; end if;
  if (new.title, new.body, new.category, new.priority, new.version) is distinct from (old.title, old.body, old.category, old.priority, old.version)
     or new.updated_at is distinct from old.updated_at then  -- yalnızca ek değiştiğinde istemci ister
    new.updated_at := now(); new.updated_by := uid;
  else
    new.updated_at := old.updated_at; new.updated_by := old.updated_by;
  end if;
  if new.archived_at is null then new.archived_by := null;
  elsif old.archived_at is null then new.archived_at := now(); new.archived_by := uid;
  else new.archived_at := old.archived_at; new.archived_by := old.archived_by;
  end if;
  return new;
end $$;
revoke execute on function stamp_announcement() from public, anon, authenticated;
create trigger announcements_stamp before insert or update on announcements for each row execute function stamp_announcement();

create function stamp_announcement_read() returns trigger language plpgsql set search_path = public as $$
begin
  new.read_at := now();
  return new;
end $$;
revoke execute on function stamp_announcement_read() from public, anon, authenticated;
create trigger announcement_reads_stamp before insert on announcement_reads for each row execute function stamp_announcement_read();

create function limit_announcement_files() returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform 1 from announcements where id = new.announcement_id for update; -- aynı anda eklemede sınır aşılmasın
  if (select count(*) from announcement_files where announcement_id = new.announcement_id) >= 3 then
    raise exception 'Bir bilgilendirmeye en fazla 3 dosya eklenebilir.';
  end if;
  return new;
end $$;
revoke execute on function limit_announcement_files() from public, anon, authenticated;
create trigger announcement_files_limit before insert on announcement_files for each row execute function limit_announcement_files();

-- Yetkiler. Bilgilendirme ve onay SİLİNEMEZ (yalnızca arşiv); onay sonradan değiştirilemez.
revoke all on announcements, announcement_reads, announcement_files from anon, authenticated;
grant select, insert, update on announcements to authenticated;
grant select, insert on announcement_reads to authenticated;
grant select, insert, delete on announcement_files to authenticated;
grant all on announcements, announcement_reads, announcement_files to service_role;
alter table announcements enable row level security;
alter table announcement_reads enable row level security;
alter table announcement_files enable row level security;

create policy ann_read on announcements for select to authenticated using (my_role() is not null);
create policy ann_insert on announcements for insert to authenticated
  with check (my_role() in ('admin','supervisor') and created_by = auth.uid());
create policy ann_update on announcements for update to authenticated
  using (my_role() = 'admin' or (my_role() = 'supervisor' and created_by = auth.uid()))
  with check (my_role() = 'admin' or (my_role() = 'supervisor' and created_by = auth.uid()));

-- Herkes kendi onayını görür; yönetim herkesinkini görür
create policy reads_read on announcement_reads for select to authenticated
  using (my_role() is not null and (user_id = auth.uid() or my_role() in ('admin','supervisor')));
-- Yalnızca kendi adına, güncel sürüm için, arşivde olmayan ve kendi yazmadığı bilgilendirme
create policy reads_insert on announcement_reads for insert to authenticated
  with check (my_role() is not null and user_id = auth.uid() and exists (
    select 1 from announcements a where a.id = announcement_id and a.version = announcement_reads.version
      and a.archived_at is null and a.created_by is distinct from auth.uid()));

create policy files_read on announcement_files for select to authenticated using (my_role() is not null);
create policy files_insert on announcement_files for insert to authenticated with check (can_edit_announcement(announcement_id));
create policy files_delete on announcement_files for delete to authenticated using (can_edit_announcement(announcement_id));

-- Ek dosyalar: özel depo, JPG / PNG / PDF, en fazla 5 MB. Yol: <bilgilendirme id>/<dosya>
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('bilgilendirme-ekleri', 'bilgilendirme-ekleri', false, 5242880, array['image/jpeg','image/png','application/pdf'])
on conflict (id) do nothing;
create policy "bilgi_ek_read" on storage.objects for select to authenticated
  using (bucket_id = 'bilgilendirme-ekleri' and public.my_role() is not null);
create policy "bilgi_ek_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'bilgilendirme-ekleri' and public.my_role() in ('admin','supervisor')
    and exists (select 1 from public.announcements a where a.id::text = split_part(objects.name, '/', 1) and public.can_edit_announcement(a.id)));
create policy "bilgi_ek_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'bilgilendirme-ekleri' and public.my_role() in ('admin','supervisor')
    and exists (select 1 from public.announcements a where a.id::text = split_part(objects.name, '/', 1) and public.can_edit_announcement(a.id)));

-- Denetim kaydı (güncelleme damgaları gürültü olmasın)
create or replace function audit_row() returns trigger language plpgsql security definer set search_path = public as $$
declare o jsonb; n jsonb; d jsonb; src jsonb; k text; rid uuid; nm text; lbl text; tt text;
  skip text[] := array['completed_at','completed_by','cancelled_at','cancelled_by','created_at','created_by','updated_at','updated_by','archived_by','email','notify_email','report_path'];
begin
  o := case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) end;
  n := case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) end;
  src := coalesce(n, o);
  if tg_op = 'UPDATE' then
    d := '{}'::jsonb;
    for k in select jsonb_object_keys(n) loop
      if k <> all(skip) and (n -> k) is distinct from (o -> k) then
        d := d || jsonb_build_object(k, jsonb_build_array(o -> k, n -> k));
      end if;
    end loop;
    if d = '{}'::jsonb then return null; end if;
  else
    d := src - skip;
  end if;
  begin rid := coalesce(src ->> 'id', src ->> 'task_id')::uuid; exception when others then rid := null; end;
  lbl := coalesce(src ->> 'title', src ->> 'name', src ->> 'label', src ->> 'full_name');
  if tg_table_name in ('task_items','cash_handovers') then
    select title into tt from tasks where id = (src ->> 'task_id')::uuid;
    lbl := coalesce(lbl || ' — ', '') || coalesce(tt, '');
  end if;
  select full_name into nm from profiles where id = auth.uid();
  insert into audit_log(actor, actor_name, action, table_name, row_id, label, details)
    values (auth.uid(), nm, tg_op, tg_table_name, rid, lbl, d);
  return null;
end $$;
create trigger audit_announcements after insert or update on announcements for each row execute function audit_row();
create trigger audit_announcement_files after insert or delete on announcement_files for each row execute function audit_row();

-- Canlı yenileme
alter publication supabase_realtime add table public.announcements, public.announcement_reads, public.announcement_files;

commit;

-- Güncel şema (v1 + v2 + v3, canlı veritabanıyla eşleşir). Yeni kurulum için Supabase > SQL Editor'de çalıştırın.
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text not null default '',
  email text,
  role text not null default 'receptionist' check (role in ('admin','supervisor','receptionist')),
  active boolean not null default true,
  username text,
  notify_email text
);
create unique index profiles_username_key on profiles (lower(username));

create table categories (id serial primary key, name text not null unique);
insert into categories(name) values ('Operasyon'),('Misafir İlişkileri'),('İdari');

create table templates (
  id uuid primary key default gen_random_uuid(),
  title text not null, description text,
  category_id int references categories(id),
  shift text not null check (shift in ('A','B','C')),
  assignee uuid references profiles(id),
  recurrence text not null check (recurrence in ('daily','weekly','monthly_first','monthly_last')),
  weekdays int[] not null default '{1,2,3,4,5,6,7}',  -- 1=Pzt ... 7=Paz
  active boolean not null default true,
  due_time time
);
create table tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null, description text,
  category_id int references categories(id),
  shift text not null check (shift in ('A','B','C')),
  assignee uuid references profiles(id),
  due_date date not null,
  due_at timestamptz,
  status text not null default 'open' check (status in ('open','done','cancelled')),
  completed_at timestamptz,
  cancel_reason text,
  cancelled_at timestamptz,
  cancelled_by uuid references profiles(id),
  template_id uuid references templates(id) on delete set null,
  created_by uuid references profiles(id) default auth.uid(),
  created_at timestamptz not null default now(),
  unique (template_id, due_date),
  constraint tasks_cancel_reason_check check (status <> 'cancelled' or length(trim(coalesce(cancel_reason, ''))) >= 3)
);
create index on tasks (due_date, shift);
create index on tasks (assignee, due_date);

create table task_presets (
  id uuid primary key default gen_random_uuid(),
  name text not null, title text not null, description text,
  category_id int references categories(id),
  shift text check (shift in ('A','B','C')),
  assignee uuid references profiles(id),
  due_n int,
  due_unit text check (due_unit in ('saat','gün')),
  created_by uuid references profiles(id) default auth.uid(),
  created_at timestamptz not null default now()
);
create table task_notes (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id),
  author uuid not null references profiles(id) default auth.uid(),
  body text not null check (length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

-- Yeni kullanici eklenince profil olustur
create function handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles(id, email, full_name) values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name',''));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

create function my_role() returns text language sql stable security definer set search_path = public as $$
  select role from profiles where id = auth.uid() and active $$;

-- Resepsiyonistler görev bilgilerini değiştiremez; pasif kullanıcılar hiçbir şey yapamaz
create function guard_task_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and my_role() is null then
    raise exception 'Hesap pasif.';
  end if;
  if my_role() = 'receptionist' then
    if new.title is distinct from old.title or new.description is distinct from old.description
       or new.category_id is distinct from old.category_id or new.shift is distinct from old.shift
       or new.assignee is distinct from old.assignee or new.due_date is distinct from old.due_date
       or new.due_at is distinct from old.due_at or new.template_id is distinct from old.template_id then
      raise exception 'Resepsiyonistler görev bilgilerini değiştiremez.';
    end if;
    if old.status = 'cancelled' and new.status is distinct from old.status then
      raise exception 'İptal edilen görevi yalnızca yönetici veya süpervizör yeniden açabilir.';
    end if;
  end if;
  return new;
end $$;
create trigger tasks_guard before update on tasks for each row execute function guard_task_update();

revoke execute on function guard_task_update(), handle_new_user() from public, anon, authenticated;
revoke execute on function my_role() from public, anon;
grant execute on function my_role() to authenticated;

alter table profiles enable row level security;
alter table categories enable row level security;
alter table templates enable row level security;
alter table tasks enable row level security;
alter table task_presets enable row level security;
alter table task_notes enable row level security;

create policy "profiles_read" on profiles for select to authenticated using (true);
create policy "profiles_admin" on profiles for update to authenticated using (my_role()='admin');
create policy "cat_read" on categories for select to authenticated using (true);
create policy "cat_admin" on categories for all to authenticated using (my_role()='admin') with check (my_role()='admin');
create policy "tpl_manage" on templates for all to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));
create policy "presets_manage" on task_presets for all to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));
create policy "tasks_read" on tasks for select to authenticated
  using (my_role() is not null and (my_role() in ('admin','supervisor') or assignee = auth.uid()));
create policy "tasks_insert" on tasks for insert to authenticated with check (my_role() in ('admin','supervisor'));
create policy "tasks_update" on tasks for update to authenticated
  using (my_role() is not null and (my_role() in ('admin','supervisor') or assignee = auth.uid()))
  with check (my_role() is not null and (my_role() in ('admin','supervisor') or assignee = auth.uid()));
create policy "tasks_delete" on tasks for delete to authenticated using (my_role() in ('admin','supervisor'));
create policy "notes_read" on task_notes for select to authenticated
  using (exists (select 1 from tasks t where t.id = task_notes.task_id));
create policy "notes_insert" on task_notes for insert to authenticated
  with check (my_role() is not null and author = auth.uid() and exists (
    select 1 from tasks t where t.id = task_notes.task_id
      and (t.assignee = auth.uid() or my_role() in ('admin','supervisor'))));

-- ILK ADMIN: kullaniciyi Authentication > Users'tan ekledikten sonra:
-- update profiles set role='admin', full_name='Adiniz Soyadiniz' where email='sizin@mailiniz.com';

-- ===== v5: profil iletişim alanları yalnızca sunucudan okunur =====
revoke select on public.profiles from anon, authenticated;
grant select (id, full_name, username, role, active) on public.profiles to authenticated;
-- Canlı yenileme (v4)
alter publication supabase_realtime add table public.tasks, public.task_notes;

-- ===== v6: checklist, yönetime özel kategori, kasa devri (migration_v6.sql ile aynı) =====
-- v6: Checklist alt maddeleri, yönetime özel kategori, kasa devri (devreden / alan / JPEG rapor).
-- UYGULAMA SIRASI: önce bu SQL, hemen ardından yeni kodun deploy'u. Eski kod bu SQL ile çalışmaya devam eder
-- (yeni sütunlar varsayılanlı, yeni tablolar isteğe bağlı), ancak Yönetim kategorisindeki görevleri atanmamış kullanıcı göremez.

-- 1) Kategoriler: yönetime özel işareti + yeni kategoriler
alter table categories add column if not exists mgr_only boolean not null default false;
insert into categories(name, mgr_only) values ('Yönetim', true), ('Checklist', false) on conflict (name) do nothing;

-- 2) Görev türü (normal / kasa devri)
alter table templates add column if not exists kind text not null default 'normal' check (kind in ('normal','cash_handover'));
alter table tasks add column if not exists kind text not null default 'normal' check (kind in ('normal','cash_handover'));

-- 3) Alt maddeler (şablonda tanımlanır, görev üretilince kopyalanır)
create table template_items (
  id uuid primary key default gen_random_uuid(),
  template_id uuid not null references templates(id) on delete cascade,
  label text not null check (length(trim(label)) > 0),
  assignee uuid references profiles(id) on delete set null,
  sort int not null default 0
);
create table task_items (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  label text not null check (length(trim(label)) > 0),
  assignee uuid references profiles(id) on delete set null,
  sort int not null default 0,
  done boolean not null default false
);
create index on template_items (template_id);
create index on task_items (task_id);
create index on task_items (assignee);

-- 4) Kasa devri kaydı
create table cash_handovers (
  task_id uuid primary key references tasks(id) on delete cascade,
  giver uuid not null references profiles(id),
  receiver uuid not null references profiles(id),
  report_path text not null,
  created_by uuid references profiles(id) default auth.uid(),
  created_at timestamptz not null default now(),
  check (giver <> receiver)
);

-- Bu projede yeni tablolara Data API yetkisi otomatik verilmez: açıkça verin (satır erişimini RLS sınırlar)
revoke all on template_items, task_items, cash_handovers from anon;
grant select, insert, update, delete on template_items, task_items, cash_handovers to authenticated;
grant all on template_items, task_items, cash_handovers to service_role;

-- 5) Yardımcı fonksiyonlar
-- Kategori bu kullanıcıya görünür mü? (yönetime özel kategoriyi yalnızca admin/süpervizör görür)
create function cat_visible(cat int) returns boolean language sql stable security definer set search_path = public as $$
  select my_role() is not null and (
    my_role() in ('admin','supervisor')
    or cat is null
    or not exists (select 1 from categories c where c.id = cat and c.mgr_only)) $$;
revoke execute on function cat_visible(int) from public, anon;
grant execute on function cat_visible(int) to authenticated;

-- Şablondan görev üretilince alt maddeleri kopyala (cron ve istemci aynı yolu kullanır)
create function copy_template_items() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into task_items(task_id, label, assignee, sort)
    select new.id, label, assignee, sort from template_items where template_id = new.template_id;
  return new;
end $$;
revoke execute on function copy_template_items() from public, anon, authenticated;
create trigger tasks_copy_items after insert on tasks for each row when (new.template_id is not null) execute function copy_template_items();

-- 6) Görev koruması: tür değişmez (resepsiyonist), kasa devri kayıt olmadan tamamlanamaz
create or replace function public.guard_task_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and my_role() is null then
    raise exception 'Hesap pasif.';
  end if;
  if my_role() = 'receptionist' then
    if new.title is distinct from old.title or new.description is distinct from old.description
       or new.category_id is distinct from old.category_id or new.shift is distinct from old.shift
       or new.assignee is distinct from old.assignee or new.due_date is distinct from old.due_date
       or new.due_at is distinct from old.due_at or new.template_id is distinct from old.template_id
       or new.kind is distinct from old.kind then
      raise exception 'Resepsiyonistler görev bilgilerini değiştiremez.';
    end if;
    if old.status = 'cancelled' and new.status is distinct from old.status then
      raise exception 'İptal edilen görevi yalnızca yönetici veya süpervizör yeniden açabilir.';
    end if;
  end if;
  if new.kind = 'cash_handover' and new.status = 'done' and old.status is distinct from 'done'
     and not exists (select 1 from cash_handovers h where h.task_id = new.id) then
    raise exception 'Kasa devri için devreden, alan ve kasa raporu girilmeli.';
  end if;
  return new;
end $$;

-- Alt madde koruması: resepsiyonist yalnızca "done" alanını değiştirebilir
create function guard_item_update() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if my_role() = 'receptionist' and (new.task_id is distinct from old.task_id or new.label is distinct from old.label
     or new.assignee is distinct from old.assignee or new.sort is distinct from old.sort) then
    raise exception 'Resepsiyonistler alt madde bilgilerini değiştiremez.';
  end if;
  return new;
end $$;
revoke execute on function guard_item_update() from public, anon, authenticated;
create trigger task_items_guard before update on task_items for each row execute function guard_item_update();

-- 7) RLS: herkes her görevi görür (yönetime özel kategori hariç)
alter table template_items enable row level security;
alter table task_items enable row level security;
alter table cash_handovers enable row level security;

drop policy tasks_read on tasks;
create policy tasks_read on tasks for select to authenticated using (cat_visible(category_id));

drop policy tasks_update on tasks;
create policy tasks_update on tasks for update to authenticated
  using (cat_visible(category_id) and (
    my_role() in ('admin','supervisor') or assignee = auth.uid()
    or exists (select 1 from task_items i where i.task_id = tasks.id and i.assignee = auth.uid())
    or exists (select 1 from cash_handovers h where h.task_id = tasks.id and (h.giver = auth.uid() or h.receiver = auth.uid()))))
  with check (cat_visible(category_id) and (
    my_role() in ('admin','supervisor') or assignee = auth.uid()
    or exists (select 1 from task_items i where i.task_id = tasks.id and i.assignee = auth.uid())
    or exists (select 1 from cash_handovers h where h.task_id = tasks.id and (h.giver = auth.uid() or h.receiver = auth.uid()))));

create policy "tpl_items_manage" on template_items for all to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));

create policy "items_read" on task_items for select to authenticated
  using (exists (select 1 from tasks t where t.id = task_items.task_id));
create policy "items_manage" on task_items for all to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));
create policy "items_tick" on task_items for update to authenticated
  using (my_role() is not null and assignee = auth.uid() and exists (select 1 from tasks t where t.id = task_items.task_id))
  with check (assignee = auth.uid());

create policy "cash_read" on cash_handovers for select to authenticated
  using (exists (select 1 from tasks t where t.id = cash_handovers.task_id));
create policy "cash_write" on cash_handovers for insert to authenticated
  with check (my_role() is not null and exists (select 1 from tasks t where t.id = cash_handovers.task_id and t.kind = 'cash_handover')
    and (my_role() in ('admin','supervisor') or giver = auth.uid() or receiver = auth.uid()));
create policy "cash_edit" on cash_handovers for update to authenticated
  using (my_role() in ('admin','supervisor') or giver = auth.uid() or receiver = auth.uid())
  with check (my_role() in ('admin','supervisor') or giver = auth.uid() or receiver = auth.uid());

-- 8) Kasa raporu deposu (özel, yalnızca JPEG, en fazla 2 MB; giriş yapmış aktif herkes görür)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('kasa-raporlari', 'kasa-raporlari', false, 2097152, array['image/jpeg'])
on conflict (id) do nothing;
create policy "kasa_rapor_read" on storage.objects for select to authenticated
  using (bucket_id = 'kasa-raporlari' and my_role() is not null);
create policy "kasa_rapor_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'kasa-raporlari' and my_role() is not null);
create policy "kasa_rapor_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'kasa-raporlari' and my_role() in ('admin','supervisor'));

-- 9) Canlı yenileme
alter publication supabase_realtime add table public.task_items, public.cash_handovers;


-- ===== v8: Grup (BEO) =====

-- 1) Kategori ve tablolar
insert into categories(name, mgr_only) values ('Grup', false) on conflict (name) do nothing;

create table beo_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  beo_no text,
  arrival date not null,            -- ilk misafir giriş günü
  departure date not null,          -- son misafir çıkış günü
  wristband text,                   -- bileklik rengi (sonradan doldurulur)
  note text,
  status text not null default 'active' check (status in ('active','cancelled')),
  created_by uuid references profiles(id) default auth.uid(),
  created_at timestamptz not null default now(),
  check (departure >= arrival)
);
create index on beo_groups (arrival);

create table group_rules (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 0),
  when_type text not null check (when_type in ('arrival','daily','departure')),
  offset_days int not null default 0,   -- ilk giriş / son çıkış gününe göre kayma (örn. -1: bir gün önce); "her gün" için yok sayılır
  shift text not null default 'A' check (shift in ('A','B','C')),
  assignee uuid references profiles(id) on delete set null,
  active boolean not null default true,
  sort int not null default 0
);

alter table tasks add column group_id uuid references beo_groups(id) on delete cascade;
alter table tasks add column rule_id uuid references group_rules(id) on delete set null;
create unique index tasks_group_rule_date_key on tasks (group_id, rule_id, due_date) where group_id is not null and rule_id is not null;
create index on tasks (group_id);

-- Bu projede yeni tablolara Data API yetkisi otomatik verilmez
revoke all on beo_groups, group_rules from anon;
grant select, insert, update, delete on beo_groups, group_rules to authenticated;
grant all on beo_groups, group_rules to service_role;

-- 2) Hazır kurallar (Ayarlar > Grup görev kuralları'ndan değiştirilebilir)
insert into group_rules(title, when_type, sort) values
  ('Sanal folyo oluştur', 'arrival', 1),
  ('Mutabakat dosyası oluştur', 'arrival', 2),
  ('Grup bileklik rengini belirle', 'arrival', 3),
  ('Günlük inhouse mailini gönder', 'daily', 4),
  ('Günlük mutabakat tablosunu güncelle', 'daily', 5),
  ('Mutabakatı kapat', 'departure', 6);

-- 3) Bir grup için üretilmesi gereken görevler
-- "Her gün" görevleri: ilk giriş gününden çıkış gününün bir önceki gününe kadar; geçmiş günler üretilmez.
create function group_wanted(gid uuid) returns table(rule_id uuid, title text, shift text, assignee uuid, dt date)
language sql stable security definer set search_path = public as $$
  with g as (select * from beo_groups where id = gid and status = 'active'),
       td as (select (now() at time zone 'Europe/Nicosia')::date as today)
  select r.id, r.title, r.shift, r.assignee, (g.arrival + r.offset_days) from group_rules r, g where r.active and r.when_type = 'arrival'
  union all
  select r.id, r.title, r.shift, r.assignee, (g.departure + r.offset_days) from group_rules r, g where r.active and r.when_type = 'departure'
  union all
  select r.id, r.title, r.shift, r.assignee, s::date
    from group_rules r, g, td,
         generate_series(greatest(g.arrival, td.today)::timestamp, (g.departure - 1)::timestamp, interval '1 day') s
    where r.active and r.when_type = 'daily'
$$;
revoke execute on function group_wanted(uuid) from public, anon, authenticated;

-- Görevleri üret / güncelle (güvenle tekrar çalıştırılabilir; tamamlanan ve geçmiş görevlere dokunmaz)
create function generate_group_tasks(gid uuid) returns int
language plpgsql security definer set search_path = public as $$
declare g beo_groups; cat int; n int; today date := (now() at time zone 'Europe/Nicosia')::date;
begin
  if my_role() is null or my_role() not in ('admin','supervisor') then raise exception 'Yetkisiz.'; end if;
  select * into g from beo_groups where id = gid;
  if not found then raise exception 'Grup bulunamadı.'; end if;
  select id into cat from categories where name = 'Grup';

  if g.status = 'cancelled' then
    update tasks set status = 'cancelled', cancel_reason = 'Grup iptal edildi', cancelled_at = now(), cancelled_by = auth.uid()
      where group_id = gid and rule_id is not null and status = 'open';
    return 0;
  end if;

  -- grup tekrar aktif edildiyse, iptal nedeniyle kapanan görevleri yeniden üret
  delete from tasks where group_id = gid and rule_id is not null and status = 'cancelled' and cancel_reason = 'Grup iptal edildi';

  -- tarihler / kurallar değiştiyse artık gerekmeyen (bugün ve sonrası) açık görevleri sil
  delete from tasks t where t.group_id = gid and t.rule_id is not null and t.status = 'open' and t.due_date >= today
    and not exists (select 1 from group_wanted(gid) w where w.rule_id = t.rule_id and w.dt = t.due_date);

  -- grup adı veya kural başlığı değiştiyse açık görevlerin başlığını güncelle
  update tasks t set title = g.name || ': ' || r.title from group_rules r
    where t.group_id = gid and t.rule_id = r.id and t.status = 'open' and t.title is distinct from g.name || ': ' || r.title;

  insert into tasks(title, category_id, shift, assignee, due_date, due_at, group_id, rule_id)
    select g.name || ': ' || w.title, cat, w.shift, w.assignee, w.dt,
           ((case when w.shift = 'C' then w.dt + 1 else w.dt end)::timestamp + (case w.shift when 'A' then time '16:00' when 'B' then time '23:59' else time '08:00' end)) at time zone 'Europe/Nicosia', -- C: ertesi sabah 08:00
           gid, w.rule_id
    from group_wanted(gid) w
    on conflict (group_id, rule_id, due_date) where group_id is not null and rule_id is not null do nothing;
  get diagnostics n = row_count;
  return n;
end $$;
revoke execute on function generate_group_tasks(uuid) from public, anon;
grant execute on function generate_group_tasks(uuid) to authenticated;

-- 4) Korumalar
-- Görev: resepsiyonist grup bağlantısını da değiştiremez
create or replace function public.guard_task_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and my_role() is null then
    raise exception 'Hesap pasif.';
  end if;
  if my_role() = 'receptionist' then
    if new.title is distinct from old.title or new.description is distinct from old.description
       or new.category_id is distinct from old.category_id or new.shift is distinct from old.shift
       or new.assignee is distinct from old.assignee or new.due_date is distinct from old.due_date
       or new.due_at is distinct from old.due_at or new.template_id is distinct from old.template_id
       or new.kind is distinct from old.kind or new.group_id is distinct from old.group_id
       or new.rule_id is distinct from old.rule_id then
      raise exception 'Resepsiyonistler görev bilgilerini değiştiremez.';
    end if;
    if old.status = 'cancelled' and new.status is distinct from old.status then
      raise exception 'İptal edilen görevi yalnızca yönetici veya süpervizör yeniden açabilir.';
    end if;
  end if;
  if new.kind = 'cash_handover' and new.status = 'done' and old.status is distinct from 'done'
     and not exists (select 1 from cash_handovers h where h.task_id = new.id) then
    raise exception 'Kasa devri için devreden, alan ve kasa raporu girilmeli.';
  end if;
  return new;
end $$;

-- Grup: resepsiyonist yalnızca bileklik rengini ve notu güncelleyebilir
create function guard_group_update() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if my_role() = 'receptionist' and (new.name is distinct from old.name or new.beo_no is distinct from old.beo_no
     or new.arrival is distinct from old.arrival or new.departure is distinct from old.departure or new.status is distinct from old.status) then
    raise exception 'Resepsiyonistler yalnızca bileklik rengini ve notu güncelleyebilir.';
  end if;
  return new;
end $$;
revoke execute on function guard_group_update() from public, anon, authenticated;
create trigger beo_groups_guard before update on beo_groups for each row execute function guard_group_update();

-- 5) RLS: herkes grupları görür; ekleme/silme yönetimde; güncelleme herkeste (kısıt yukarıdaki tetikleyicide)
alter table beo_groups enable row level security;
alter table group_rules enable row level security;
create policy "groups_read" on beo_groups for select to authenticated using (my_role() is not null);
create policy "groups_insert" on beo_groups for insert to authenticated with check (my_role() in ('admin','supervisor'));
create policy "groups_update" on beo_groups for update to authenticated using (my_role() is not null) with check (my_role() is not null);
create policy "groups_delete" on beo_groups for delete to authenticated using (my_role() in ('admin','supervisor'));
create policy "rules_manage" on group_rules for all to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));

-- 6) Canlı yenileme
alter publication supabase_realtime add table public.beo_groups;


-- ===== v11: Grup bilgileri, grup görevleri yalnızca yönetime =====
alter table beo_groups
  add column rooms int check (rooms is null or rooms >= 0),
  add column pax int check (pax is null or pax >= 0),
  add column sector text,
  add column company text,
  add column agency text,
  add column agency_contact_name text,
  add column agency_contact text,
  add column has_meeting boolean not null default false,
  add column meal_payer text check (meal_payer in ('agency','guest')),   -- ekstra yemekleri kim öder
  add column meal_notes text,
  add column events text;

update categories set mgr_only = true where name = 'Grup';

-- Resepsiyonist yalnızca bileklik rengi ve notu değiştirebilir (diğer tüm alanlar korumalı)
create or replace function guard_group_update() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if my_role() = 'receptionist' and (to_jsonb(new) - 'wristband' - 'note') is distinct from (to_jsonb(old) - 'wristband' - 'note') then
    raise exception 'Resepsiyonistler yalnızca bileklik rengini ve notu güncelleyebilir.';
  end if;
  return new;
end $$;

-- Üretilen görevler resepsiyonistlere atanmaz (kural sorumlusu resepsiyonistse atanmamış kalır)
create or replace function generate_group_tasks(gid uuid) returns int
language plpgsql security definer set search_path = public as $$
declare g beo_groups; cat int; n int; today date := (now() at time zone 'Europe/Nicosia')::date;
begin
  if my_role() is null or my_role() not in ('admin','supervisor') then raise exception 'Yetkisiz.'; end if;
  select * into g from beo_groups where id = gid;
  if not found then raise exception 'Grup bulunamadı.'; end if;
  select id into cat from categories where name = 'Grup';
  if g.status = 'cancelled' then
    update tasks set status = 'cancelled', cancel_reason = 'Grup iptal edildi', cancelled_at = now(), cancelled_by = auth.uid()
      where group_id = gid and rule_id is not null and status = 'open';
    return 0;
  end if;
  delete from tasks where group_id = gid and rule_id is not null and status = 'cancelled' and cancel_reason = 'Grup iptal edildi';
  delete from tasks t where t.group_id = gid and t.rule_id is not null and t.status = 'open' and t.due_date >= today
    and not exists (select 1 from group_wanted(gid) w where w.rule_id = t.rule_id and w.dt = t.due_date);
  update tasks t set title = g.name || ': ' || r.title from group_rules r
    where t.group_id = gid and t.rule_id = r.id and t.status = 'open' and t.title is distinct from g.name || ': ' || r.title;
  insert into tasks(title, category_id, shift, assignee, due_date, due_at, group_id, rule_id)
    select g.name || ': ' || w.title, cat, w.shift,
           case when exists (select 1 from profiles p where p.id = w.assignee and p.role = 'receptionist') then null else w.assignee end,
           w.dt,
           ((case when w.shift = 'C' then w.dt + 1 else w.dt end)::timestamp
             + (case w.shift when 'A' then time '16:00' when 'B' then time '23:59' else time '08:00' end)) at time zone 'Europe/Nicosia',
           gid, w.rule_id
    from group_wanted(gid) w
    on conflict (group_id, rule_id, due_date) where group_id is not null and rule_id is not null do nothing;
  get diagnostics n = row_count;
  return n;
end $$;


-- ===== v12: alt madde kuralları =====
drop policy items_tick on task_items;
create policy items_tick on task_items for update to authenticated
  using (my_role() is not null and exists (select 1 from tasks t where t.id = task_items.task_id))
  with check (my_role() is not null);

create or replace function public.guard_task_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and my_role() is null then raise exception 'Hesap pasif.'; end if;
  if my_role() = 'receptionist' then
    if new.title is distinct from old.title or new.description is distinct from old.description
       or new.category_id is distinct from old.category_id or new.shift is distinct from old.shift
       or new.assignee is distinct from old.assignee or new.due_date is distinct from old.due_date
       or new.due_at is distinct from old.due_at or new.template_id is distinct from old.template_id
       or new.kind is distinct from old.kind or new.group_id is distinct from old.group_id
       or new.rule_id is distinct from old.rule_id then
      raise exception 'Resepsiyonistler görev bilgilerini değiştiremez.';
    end if;
    if old.status = 'cancelled' and new.status is distinct from old.status then
      raise exception 'İptal edilen görevi yalnızca yönetici veya süpervizör yeniden açabilir.';
    end if;
  end if;
  if new.status = 'done' and old.status is distinct from 'done'
     and exists (select 1 from task_items i where i.task_id = new.id and not i.done) then
    raise exception 'Önce tüm alt maddeler tamamlanmalı.';
  end if;
  if new.kind = 'cash_handover' and new.status = 'done' and old.status is distinct from 'done'
     and not exists (select 1 from cash_handovers h where h.task_id = new.id) then
    raise exception 'Kasa devri için devreden, alan ve kasa raporu girilmeli.';
  end if;
  return new;
end $$;

create function sync_task_from_items() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.done is not distinct from old.done then return new; end if;
  if new.done then
    if not exists (select 1 from task_items where task_id = new.task_id and not done) then
      update tasks set status = 'done', completed_at = now() where id = new.task_id and status = 'open' and kind = 'normal';
    end if;
  else
    update tasks set status = 'open', completed_at = null where id = new.task_id and status = 'done' and kind = 'normal';
  end if;
  return new;
end $$;
revoke execute on function sync_task_from_items() from public, anon, authenticated;
create trigger task_items_sync after update of done on task_items for each row execute function sync_task_from_items();


-- ===== v13: devir notları, denetim kaydı =====
create table handover_notes (
  id uuid primary key default gen_random_uuid(),
  from_shift text not null check (from_shift in ('A','B','C')),
  body text not null check (length(trim(body)) > 0 and length(body) <= 2000),
  created_by uuid references profiles(id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);
create index on handover_notes (created_at desc);
revoke all on handover_notes from anon;
grant select, insert, delete on handover_notes to authenticated;
grant all on handover_notes to service_role;
alter table handover_notes enable row level security;
create policy "notes_read" on handover_notes for select to authenticated using (my_role() is not null);
create policy "notes_insert" on handover_notes for insert to authenticated with check (my_role() is not null and created_by = auth.uid());
create policy "notes_delete" on handover_notes for delete to authenticated
  using (my_role() is not null and (created_by = auth.uid() or my_role() in ('admin','supervisor')));
alter publication supabase_realtime add table public.handover_notes;

-- Denetim kaydı: tetikleyicilerle otomatik yazılır; istemci yalnızca (admin) okuyabilir, yazamaz/silemez
create table audit_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  actor uuid,
  actor_name text,
  action text not null check (action in ('INSERT','UPDATE','DELETE')),
  table_name text not null,
  row_id uuid,
  label text,
  details jsonb      -- UPDATE: {alan: [eski, yeni]}; INSERT/DELETE: satırın özeti
);
create index on audit_log (at desc);
create index on audit_log (table_name, at desc);
revoke all on audit_log from anon, authenticated;
grant select on audit_log to authenticated;
grant all on audit_log to service_role;
alter table audit_log enable row level security;
create policy "audit_read" on audit_log for select to authenticated using (my_role() = 'admin');

create function audit_row() returns trigger language plpgsql security definer set search_path = public as $$
declare o jsonb; n jsonb; d jsonb; src jsonb; k text; rid uuid; nm text; lbl text; tt text;
  skip text[] := array['completed_at','cancelled_at','cancelled_by','created_at','created_by','email','notify_email','report_path'];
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
revoke execute on function audit_row() from public, anon, authenticated;

-- Şablondan / gruptan üretilen görevlerin eklenmesi ve silinmesi kaydedilmez (gürültü); durum değişiklikleri kaydedilir
create trigger audit_tasks_ins after insert on tasks for each row when (new.template_id is null and new.group_id is null) execute function audit_row();
create trigger audit_tasks_upd after update on tasks for each row execute function audit_row();
create trigger audit_tasks_del after delete on tasks for each row when (old.template_id is null and old.group_id is null) execute function audit_row();
create trigger audit_templates after insert or update or delete on templates for each row execute function audit_row();
create trigger audit_profiles after insert or update or delete on profiles for each row execute function audit_row();
create trigger audit_groups after insert or update or delete on beo_groups for each row execute function audit_row();
create trigger audit_rules after insert or update or delete on group_rules for each row execute function audit_row();
create trigger audit_items after update on task_items for each row execute function audit_row();
create trigger audit_cash after insert or update on cash_handovers for each row execute function audit_row();


-- ===== v14: Misafir&Takip talepleri =====
update categories set name = 'Misafir&Takip' where name = 'Misafir İlişkileri';

drop policy tasks_insert on tasks;
create policy tasks_insert on tasks for insert to authenticated with check (
  my_role() in ('admin','supervisor')
  or (my_role() = 'receptionist'
      and category_id = (select id from categories where name = 'Misafir&Takip')
      and kind = 'normal' and status = 'open'
      and template_id is null and group_id is null and rule_id is null
      and created_by = auth.uid()
      and (assignee is null or exists (select 1 from profiles p where p.id = assignee and p.active and p.role in ('admin','supervisor')))));

drop policy tasks_update on tasks;
create policy tasks_update on tasks for update to authenticated
  using (cat_visible(category_id) and (
    my_role() in ('admin','supervisor') or assignee = auth.uid() or created_by = auth.uid()
    or exists (select 1 from task_items i where i.task_id = tasks.id and i.assignee = auth.uid())
    or exists (select 1 from cash_handovers h where h.task_id = tasks.id and (h.giver = auth.uid() or h.receiver = auth.uid()))))
  with check (cat_visible(category_id) and (
    my_role() in ('admin','supervisor') or assignee = auth.uid() or created_by = auth.uid()
    or exists (select 1 from task_items i where i.task_id = tasks.id and i.assignee = auth.uid())
    or exists (select 1 from cash_handovers h where h.task_id = tasks.id and (h.giver = auth.uid() or h.receiver = auth.uid()))));


-- ===== v15: talep görevleri atamasız =====
drop policy tasks_insert on tasks;
create policy tasks_insert on tasks for insert to authenticated with check (
  my_role() in ('admin','supervisor')
  or (my_role() = 'receptionist'
      and category_id = (select id from categories where name = 'Misafir&Takip')
      and kind = 'normal' and status = 'open'
      and template_id is null and group_id is null and rule_id is null
      and created_by = auth.uid()
      and assignee is null));


-- ===== v16: grup güncelleme yetkisi, replica identity =====
drop policy groups_update on beo_groups;
create policy groups_update on beo_groups for update to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));
alter table tasks replica identity full;

-- v17: Görev derecesi (1-5), kullanıcı grupları ve rol gücü
-- Atama ve tamamlama kuralı: görev derecesi <= kullanıcının rol gücü. Yönetici her zaman 5.
-- Güç ve grup yalnızca yönetici API'si (service role) ile değişir; istemciye UPDATE yetkisi verilmez.
alter table profiles
  add column user_group text not null default 'receptionist' check (user_group in ('admin','supervisor','receptionist','santralist','trainee')),
  add column power int not null default 3 check (power between 1 and 5);
update profiles set user_group = case role when 'admin' then 'admin' when 'supervisor' then 'supervisor' else 'receptionist' end,
                    power = case role when 'receptionist' then 3 else 5 end
  where id is not null;
grant select (user_group, power) on profiles to authenticated;

alter table tasks add column level int not null default 1 check (level between 1 and 5);
alter table templates add column level int not null default 1 check (level between 1 and 5);
alter table task_presets add column level int not null default 1 check (level between 1 and 5);

create function power_of(uid uuid) returns int language sql stable security definer set search_path = public as $$
  select case when role = 'admin' then 5 else power end from profiles where id = uid $$;
revoke execute on function power_of(uuid) from public, anon, authenticated;
create function my_power() returns int language sql stable security definer set search_path = public as $$
  select case when role = 'admin' then 5 else power end from profiles where id = auth.uid() and active $$;
revoke execute on function my_power() from public, anon;
grant execute on function my_power() to authenticated;

-- Atama kontrolü. Sistem (auth.uid() boş, ör. cron) yetersiz atamayı hata yerine atamasız bırakır.
create function check_task_assignee() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.assignee is not null and (tg_op = 'INSERT' or new.assignee is distinct from old.assignee or new.level is distinct from old.level)
     and coalesce(power_of(new.assignee), 0) < new.level then
    if auth.uid() is null then new.assignee := null;
    else raise exception 'Bu görev (derece %) seçilen kullanıcının rol gücünden (%) yüksek; ona atanamaz.', new.level, coalesce(power_of(new.assignee), 0);
    end if;
  end if;
  return new;
end $$;
revoke execute on function check_task_assignee() from public, anon, authenticated;
create trigger tasks_check_assignee before insert or update of assignee, level on tasks for each row execute function check_task_assignee();

create function check_item_assignee() returns trigger language plpgsql security definer set search_path = public as $$
declare lvl int;
begin
  if new.assignee is not null and (tg_op = 'INSERT' or new.assignee is distinct from old.assignee) then
    select level into lvl from tasks where id = new.task_id;
    if coalesce(power_of(new.assignee), 0) < coalesce(lvl, 1) then
      if auth.uid() is null then new.assignee := null;
      else raise exception 'Bu görev (derece %) seçilen kullanıcının rol gücünden (%) yüksek; maddeye atanamaz.', lvl, coalesce(power_of(new.assignee), 0);
      end if;
    end if;
  end if;
  return new;
end $$;
revoke execute on function check_item_assignee() from public, anon, authenticated;
create trigger task_items_check_assignee before insert or update of assignee on task_items for each row execute function check_item_assignee();

create function check_template_assignee() returns trigger language plpgsql security definer set search_path = public as $$
declare lvl int;
begin
  if new.assignee is null then return new; end if;
  if tg_table_name = 'template_items' then
    if tg_op = 'UPDATE' and new.assignee is not distinct from old.assignee then return new; end if;
    select level into lvl from templates where id = new.template_id;
  else
    if tg_op = 'UPDATE' and new.assignee is not distinct from old.assignee and new.level is not distinct from old.level then return new; end if;
    lvl := new.level;
  end if;
  if coalesce(power_of(new.assignee), 0) < coalesce(lvl, 1) then
    raise exception 'Bu görev (derece %) seçilen kullanıcının rol gücünden (%) yüksek; ona atanamaz.', coalesce(lvl, 1), coalesce(power_of(new.assignee), 0);
  end if;
  return new;
end $$;
revoke execute on function check_template_assignee() from public, anon, authenticated;
create trigger templates_check_assignee before insert or update of assignee, level on templates for each row execute function check_template_assignee();
create trigger template_items_check_assignee before insert or update of assignee on template_items for each row execute function check_template_assignee();
create trigger presets_check_assignee before insert or update of assignee, level on task_presets for each row execute function check_template_assignee();

create or replace function copy_template_items() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into task_items(task_id, label, assignee, sort)
    select new.id, label, case when assignee is not null and coalesce(power_of(assignee), 0) >= new.level then assignee end, sort
    from template_items where template_id = new.template_id;
  return new;
end $$;

create or replace function public.guard_task_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and my_role() is null then raise exception 'Hesap pasif.'; end if;
  if my_role() = 'receptionist' then
    if new.title is distinct from old.title or new.description is distinct from old.description
       or new.category_id is distinct from old.category_id or new.shift is distinct from old.shift
       or new.assignee is distinct from old.assignee or new.due_date is distinct from old.due_date
       or new.due_at is distinct from old.due_at or new.template_id is distinct from old.template_id
       or new.kind is distinct from old.kind or new.group_id is distinct from old.group_id
       or new.rule_id is distinct from old.rule_id or new.level is distinct from old.level then
      raise exception 'Resepsiyonistler görev bilgilerini değiştiremez.';
    end if;
    if old.status = 'cancelled' and new.status is distinct from old.status then
      raise exception 'İptal edilen görevi yalnızca yönetici veya süpervizör yeniden açabilir.';
    end if;
  end if;
  if new.status = 'done' and old.status is distinct from 'done' then
    if auth.uid() is not null and coalesce(my_power(), 0) < new.level then
      raise exception 'Bu görev (derece %) rol gücünüzden (%) yüksek; siz tamamlayamazsınız.', new.level, coalesce(my_power(), 0);
    end if;
    if exists (select 1 from task_items i where i.task_id = new.id and not i.done) then
      raise exception 'Önce tüm alt maddeler tamamlanmalı.';
    end if;
  end if;
  if new.kind = 'cash_handover' and new.status = 'done' and old.status is distinct from 'done'
     and not exists (select 1 from cash_handovers h where h.task_id = new.id) then
    raise exception 'Kasa devri için devreden, alan ve kasa raporu girilmeli.';
  end if;
  return new;
end $$;

create or replace function guard_item_update() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if my_role() = 'receptionist' and (new.task_id is distinct from old.task_id or new.label is distinct from old.label
     or new.assignee is distinct from old.assignee or new.sort is distinct from old.sort) then
    raise exception 'Resepsiyonistler alt madde bilgilerini değiştiremez.';
  end if;
  if new.done is distinct from old.done and auth.uid() is not null
     and coalesce(my_power(), 0) < coalesce((select level from tasks where id = new.task_id), 1) then
    raise exception 'Bu görevin derecesi rol gücünüzden yüksek; maddeyi işaretleyemezsiniz.';
  end if;
  return new;
end $$;


-- ===== v18: tamamlama yetkisi ve completed_by =====
alter table tasks add column completed_by uuid references profiles(id) on delete set null;
create index on tasks (due_date) where status = 'done';

-- completed_by denetim kaydında tekrar gösterilmez (aşağıdaki doldurma da kayıt üretmez)
create or replace function audit_row() returns trigger language plpgsql security definer set search_path = public as $$
declare o jsonb; n jsonb; d jsonb; src jsonb; k text; rid uuid; nm text; lbl text; tt text;
  skip text[] := array['completed_at','completed_by','cancelled_at','cancelled_by','created_at','created_by','email','notify_email','report_path'];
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

-- Eski kayıtlar: denetim kaydındaki son "tamamlandı" işlemini yapan kişi (damga tetikleyicisinden önce çalışmalı)
update tasks t set completed_by = a.actor
from (select distinct on (row_id) row_id, actor from audit_log
      where table_name = 'tasks' and action = 'UPDATE' and details -> 'status' ->> 1 = 'done'
      order by row_id, id desc) a
where t.id = a.row_id and t.status = 'done' and exists (select 1 from profiles p where p.id = a.actor);

-- Tamamlayan ve saat yalnızca veritabanı tarafından yazılır
create function stamp_task_completion() returns trigger language plpgsql set search_path = public as $$
begin
  if new.status <> 'done' then
    new.completed_by := null; new.completed_at := null;
  elsif tg_op = 'INSERT' or old.status is distinct from 'done' then
    new.completed_by := auth.uid(); new.completed_at := now();
  else
    new.completed_at := old.completed_at;
    -- profil silinirken completed_by boşaltılabilir
    if new.completed_by is not null then new.completed_by := old.completed_by; end if;
  end if;
  return new;
end $$;
revoke execute on function stamp_task_completion() from public, anon, authenticated;
-- Ad sırası önemli: BEFORE tetikleyicileri alfabetik çalışır (tasks_guard önce)
create trigger tasks_stamp before insert or update on tasks for each row execute function stamp_task_completion();

drop policy tasks_update on tasks;
create policy tasks_update on tasks for update to authenticated
  using (my_role() is not null and cat_visible(category_id))
  with check (my_role() is not null and cat_visible(category_id));

-- Görevle ilgisi olmayan resepsiyonist yalnızca tamamlayabilir ve kendi tamamladığını geri alabilir
create function guard_task_others() returns trigger language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); free text[] := array['status','completed_at','completed_by'];
begin
  -- pg_trigger_depth() > 1: alt madde işaretlenince çalışan eşitleme tetikleyicisi
  if uid is null or my_role() is distinct from 'receptionist' or pg_trigger_depth() > 1 then return new; end if;
  if old.assignee = uid or old.created_by = uid
     or exists (select 1 from task_items i where i.task_id = old.id and i.assignee = uid)
     or exists (select 1 from cash_handovers h where h.task_id = old.id and (h.giver = uid or h.receiver = uid)) then
    return new;
  end if;
  if (to_jsonb(new) - free) is distinct from (to_jsonb(old) - free) or old.kind <> 'normal'
     or not ((old.status = 'open' and new.status = 'done')
             or (old.status = 'done' and new.status = 'open' and old.completed_by = uid)) then
    raise exception 'Bu görevde yalnızca tamamlama veya kendi tamamladığınızı geri alma yapabilirsiniz.';
  end if;
  return new;
end $$;
revoke execute on function guard_task_others() from public, anon, authenticated;
create trigger tasks_guard_others before update on tasks for each row execute function guard_task_others();


-- ===== v19: denetim süpervizöre açık =====
drop policy audit_read on audit_log;
create policy audit_read on audit_log for select to authenticated using (my_role() in ('admin','supervisor'));


-- ===== v20: bilgilendirme modülü =====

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


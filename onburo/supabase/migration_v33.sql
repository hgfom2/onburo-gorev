-- v33: Eğitim modülü Faz 1 (programlar, atama, ilerleme onayı). Supabase > SQL Editor'de bir kez çalıştırın.
begin;

create table public.training_programs (
  id uuid primary key default gen_random_uuid(),
  position text not null check (position in ('buggy','bellboy','rezidans','santral','resepsiyon','shift_leader','fo_supervisor')),
  version int not null default 1,
  title text not null check (length(trim(title)) > 0),
  duration_days int not null check (duration_days between 1 and 120),
  status text not null default 'draft' check (status in ('draft','published','archived')),
  published_by uuid references public.profiles(id) on delete set null,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  unique (position, version)
);
create unique index training_one_draft on public.training_programs (position) where status = 'draft';
create unique index training_one_published on public.training_programs (position) where status = 'published';

create table public.training_items (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.training_programs(id) on delete cascade,
  stage int not null check (stage between 1 and 5),
  day_no int not null default 1 check (day_no between 0 and 120), -- 0: işe başlamadan önce
  sort int not null default 0,
  topic text not null check (length(trim(topic)) > 0),
  objective text, trainer text, activity text, outcome text, method text,
  needs_confirm boolean not null default false
);
create index on public.training_items (program_id);

create table public.training_enrollments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  program_id uuid not null references public.training_programs(id),
  mentor_id uuid references public.profiles(id) on delete set null,
  start_date date not null,
  status text not null default 'active' check (status in ('active','cancelled')),
  cancel_reason text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.training_enrollments (user_id);
create index on public.training_enrollments (mentor_id);

create table public.training_progress (
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  item_id uuid not null references public.training_items(id),
  self_done_at timestamptz,
  approved_by uuid references public.profiles(id) on delete set null,
  approved_at timestamptz,
  note text,
  primary key (enrollment_id, item_id)
);

grant select on public.training_programs, public.training_items, public.training_enrollments, public.training_progress to authenticated;
grant update on public.training_programs to authenticated;
grant insert, update, delete on public.training_items to authenticated;
grant all on public.training_programs, public.training_items, public.training_enrollments, public.training_progress to service_role;

-- Okuma: eğitim kayıtlarını yalnızca kişinin kendisi, eğitmeni ve yöneticiler görür
alter table public.training_programs enable row level security;
alter table public.training_items enable row level security;
alter table public.training_enrollments enable row level security;
alter table public.training_progress enable row level security;

create policy te_read on public.training_enrollments for select to authenticated
  using (public.my_role() is not null and (public.my_role() in ('admin','supervisor') or user_id = auth.uid() or mentor_id = auth.uid()));
create policy tpg_read on public.training_progress for select to authenticated
  using (exists (select 1 from public.training_enrollments e where e.id = enrollment_id));
create policy tp_read on public.training_programs for select to authenticated
  using (public.my_role() is not null and (public.my_role() in ('admin','supervisor') or status = 'published'
    or exists (select 1 from public.training_enrollments e where e.program_id = training_programs.id and (e.user_id = auth.uid() or e.mentor_id = auth.uid()))));
create policy ti_read on public.training_items for select to authenticated
  using (exists (select 1 from public.training_programs p where p.id = program_id));

-- Program içeriği: yalnızca Admin / Manager, yalnızca taslakta
create policy tp_edit on public.training_programs for update to authenticated
  using (public.my_role() = 'admin' and status = 'draft') with check (public.my_role() = 'admin' and status = 'draft');
create policy ti_write on public.training_items for all to authenticated
  using (public.my_role() = 'admin' and exists (select 1 from public.training_programs p where p.id = program_id and p.status = 'draft'))
  with check (public.my_role() = 'admin' and exists (select 1 from public.training_programs p where p.id = program_id and p.status = 'draft'));
-- Atama ve ilerleme yalnızca aşağıdaki fonksiyonlarla yazılır

create function public.training_new_version(pid uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare src training_programs; nid uuid;
begin
  if my_role() is distinct from 'admin' then raise exception 'Yetkisiz.'; end if;
  select * into src from training_programs where id = pid and status = 'published';
  if not found then raise exception 'Yayındaki program bulunamadı.'; end if;
  if exists (select 1 from training_programs where position = src.position and status = 'draft') then
    raise exception 'Bu pozisyon için zaten bir taslak var.';
  end if;
  insert into training_programs (position, version, title, duration_days)
    select src.position, max(version) + 1, src.title, src.duration_days from training_programs where position = src.position
    returning id into nid;
  insert into training_items (program_id, stage, day_no, sort, topic, objective, trainer, activity, outcome, method, needs_confirm)
    select nid, stage, day_no, sort, topic, objective, trainer, activity, outcome, method, needs_confirm from training_items where program_id = pid;
  return nid;
end $$;

create function public.training_publish(pid uuid) returns void
language plpgsql security definer set search_path = public as $$
declare src training_programs; n int;
begin
  if my_role() is distinct from 'admin' then raise exception 'Yetkisiz.'; end if;
  select * into src from training_programs where id = pid and status = 'draft' for update;
  if not found then raise exception 'Taslak bulunamadı.'; end if;
  if not exists (select 1 from training_items where program_id = pid) then raise exception 'Programda madde yok.'; end if;
  select count(*) into n from training_items where program_id = pid and needs_confirm;
  if n > 0 then raise exception '% madde yönetim onayı bekliyor. Onaylanmadan yayınlanamaz.', n; end if;
  update training_programs set status = 'archived' where position = src.position and status = 'published';
  update training_programs set status = 'published', published_by = auth.uid(), published_at = now() where id = pid;
end $$;

create function public.training_enroll(p_user uuid, p_program uuid, p_mentor uuid, p_start date) returns uuid
language plpgsql security definer set search_path = public as $$
declare pos text; nid uuid;
begin
  if coalesce(my_role(), '') not in ('admin','supervisor') then raise exception 'Yetkisiz.'; end if;
  select position into pos from training_programs where id = p_program and status = 'published';
  if not found then raise exception 'Yalnızca yayındaki programa atama yapılır.'; end if;
  if p_user = p_mentor then raise exception 'Personel kendi eğitmeni olamaz.'; end if;
  if (select count(*) from profiles where id in (p_user, p_mentor) and active) <> 2 then raise exception 'Personel ve eğitmen etkin kullanıcı olmalı.'; end if;
  perform pg_advisory_xact_lock(hashtext(p_user::text));
  if exists (select 1 from training_enrollments e join training_programs p on p.id = e.program_id
             where e.user_id = p_user and e.status = 'active' and p.position = pos) then
    raise exception 'Bu personelin bu pozisyonda devam eden bir eğitimi var.';
  end if;
  insert into training_enrollments (user_id, program_id, mentor_id, start_date, created_by)
    values (p_user, p_program, p_mentor, p_start, auth.uid()) returning id into nid;
  return nid;
end $$;

create function public.training_update_enrollment(eid uuid, p_mentor uuid, p_cancel_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare e training_enrollments;
begin
  if coalesce(my_role(), '') not in ('admin','supervisor') then raise exception 'Yetkisiz.'; end if;
  select * into e from training_enrollments where id = eid and status = 'active' for update;
  if not found then raise exception 'Devam eden eğitim bulunamadı.'; end if;
  if e.user_id = auth.uid() then raise exception 'Kendi eğitim kaydınızı değiştiremezsiniz.'; end if;
  if p_cancel_reason is not null then
    if length(trim(p_cancel_reason)) = 0 then raise exception 'İptal nedeni gerekli.'; end if;
    update training_enrollments set status = 'cancelled', cancel_reason = trim(p_cancel_reason) where id = eid;
  else
    if p_mentor = e.user_id or not exists (select 1 from profiles where id = p_mentor and active) then raise exception 'Geçersiz eğitmen.'; end if;
    update training_enrollments set mentor_id = p_mentor where id = eid;
  end if;
end $$;

-- Personel: "tamamladım"
create function public.training_mark(eid uuid, iid uuid, done boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if my_role() is null or not exists (select 1 from training_enrollments e join training_items i on i.program_id = e.program_id
      where e.id = eid and i.id = iid and i.stage > 1 and e.status = 'active' and e.user_id = auth.uid()) then
    raise exception 'Yetkisiz.';
  end if;
  insert into training_progress (enrollment_id, item_id, self_done_at) values (eid, iid, case when done then now() end)
    on conflict (enrollment_id, item_id) do update set self_done_at = excluded.self_done_at
    where training_progress.approved_at is null;
end $$;

-- Eğitmen / yönetici: onay veya onayı geri alma
create function public.training_approve(eid uuid, iid uuid, ok boolean, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if my_role() is null or not exists (select 1 from training_enrollments e join training_items i on i.program_id = e.program_id
      where e.id = eid and i.id = iid and e.status = 'active' and e.user_id <> auth.uid()
        and (e.mentor_id = auth.uid() or my_role() in ('admin','supervisor'))) then
    raise exception 'Yetkisiz.';
  end if;
  insert into training_progress (enrollment_id, item_id, approved_by, approved_at, note)
    values (eid, iid, case when ok then auth.uid() end, case when ok then now() end, nullif(trim(p_note), ''))
    on conflict (enrollment_id, item_id) do update
      set approved_by = excluded.approved_by, approved_at = excluded.approved_at, note = coalesce(excluded.note, training_progress.note);
end $$;

do $$
declare fn text;
begin
  foreach fn in array array['training_new_version(uuid)','training_publish(uuid)','training_enroll(uuid,uuid,uuid,date)',
    'training_update_enrollment(uuid,uuid,text)','training_mark(uuid,uuid,boolean)','training_approve(uuid,uuid,boolean,text)'] loop
    execute format('revoke execute on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;

-- İskelet taslaklar. "true" işaretli maddeler otel yönetimi onaylamadan yayınlanamaz.
insert into public.training_programs (position, title, duration_days) values
  ('buggy','Buggy Driver',21), ('bellboy','Bellboy',21), ('rezidans','Rezidans Resepsiyonisti',28),
  ('santral','Santral (Call Center)',28), ('resepsiyon','Resepsiyonist',28),
  ('shift_leader','Shift Leader',35), ('fo_supervisor','Ön Büro Supervisor',42);

insert into public.training_items (program_id, stage, day_no, sort, topic, trainer, method, needs_confirm)
select p.id, c.stage, c.day_no, c.sort, c.topic, c.trainer, c.method, c.confirm
from public.training_programs p cross join (values
  (1,0,1,'Personel evrakları ve işe giriş hazırlığı','Supervisor','Kontrol listesi',true),
  (1,0,2,'Üniforma ve ekipman hazırlığı','Supervisor','Kontrol listesi',true),
  (1,0,3,'Çalışma noktası ve sistem erişimleri','Supervisor','Kontrol listesi',true),
  (1,0,4,'Eğitim materyalleri ve eğitmen ataması','Supervisor','Kontrol listesi',false),
  (2,1,1,'Otel tanıtımı ve organizasyon yapısı','Supervisor','Sunum ve tur',false),
  (2,1,2,'Otel olanakları ve hizmet noktaları','Eğitmen','Saha turu',false),
  (2,1,3,'Departman yapısı ve raporlama hattı','Supervisor','Anlatım',false),
  (2,1,4,'Otel kuralları ve personel davranışı','Supervisor','Anlatım ve soru-cevap',true),
  (2,1,5,'Kişisel bakım ve görünüm standartları','Supervisor','Kontrol',true),
  (2,1,6,'Misafirle iletişim standartları','Eğitmen','Rol canlandırma',false),
  (2,1,7,'Acil durum ve güvenlik prosedürleri','Güvenlik / Supervisor','Anlatım ve saha',true),
  (2,1,8,'İlgili departmanlarla tanışma','Eğitmen','Saha turu',false),
  (3,2,1,'Ön büro yapısı ve iş akışı','Eğitmen','Anlatım',false),
  (3,2,2,'Pozisyona özel sorumluluklar ve günlük rutin','Eğitmen','Gözlem',false),
  (3,2,3,'İletişim kanalları ve diğer departmanlarla koordinasyon','Eğitmen','Anlatım',false),
  (3,3,1,'Vardiya prosedürleri ve devir teslim','Eğitmen','Gözlem ve uygulama',false),
  (3,3,2,'Standart operasyon prosedürleri (SOP)','Supervisor','Okuma ve soru-cevap',true)
) c(stage, day_no, sort, topic, trainer, method, confirm);

insert into public.training_items (program_id, stage, day_no, sort, topic, trainer, method, needs_confirm)
select p.id, 4, 4 + ((t.n - 1) * (p.duration_days - 10) / count(*) over (partition by p.id))::int, t.n::int,
  regexp_replace(t.topic, '\*$', ''), 'Eğitmen', 'Gösterim ve gözetimli uygulama', t.topic like '%*'
from public.training_programs p
join (values
  ('buggy', array['Vardiya öncesi ve sonrası araç kontrolü*','Otel içinde güvenli sürüş*','Misafir taşıma prosedürü','Misafir yardımı ve bagaj koordinasyonu','Güzergâh ve lokasyon bilgisi','Araç temizliği ve şarj / yakıt işlemleri*','Kaza ve acil durum prosedürü*','Bell Captain ve resepsiyonla iletişim']),
  ('bellboy', array['Misafir karşılama ve uğurlama desteği','Bagaj taşıma ve tanımlama','Bagaj etiketleme ve emanet*','Odaya bagaj teslimi*','Oda tanıtımı','Misafire eşlik etme','Bell desk düzeni','Kayıp bagaj ve kayıp eşya prosedürü*','Buggy sürücüleriyle koordinasyon','Bagaj teslim gecikmesini önleme']),
  ('rezidans', array['Rezidans check-in ve check-out*','Uzun ve kısa süreli konaklama işlemleri*','Daire ve sözleşme bilgisi*','Anahtar ve erişim yönetimi*','Misafir talep ve şikâyetleri','Housekeeping ve Teknik Servis koordinasyonu','Ödeme ve açık bakiye takibi*','Sakin iletişimi ve kayıtlar','Daire operasyon raporlaması']),
  ('santral', array['Telefon görgüsü','Çağrı yanıtlama ve aktarma','Misafir talebi kaydı','Uyandırma servisi*','Şikâyet karşılama','Acil durum çağrısı prosedürü*','Doğru bilgi paylaşımı*','Departman içi iletişim','Talep takibi ve kapatma']),
  ('resepsiyon', array['Rezervasyon doğrulama','Misafir kaydı*','PMS kullanımı ve temel ekranlar*','Check-in','Oda tahsisi','Ödeme ve folyo işlemleri*','Check-out','Oda değişikliği','Geç çıkış*','VIP ve özel misafirler*','Şikâyet yönetimi','Vardiya devri','Housekeeping, Bell Desk ve Rezervasyon koordinasyonu']),
  ('shift_leader', array['Vardiya açılış ve kapanışı','Personel görev dağılımı','Günlük operasyon takibi','Giriş ve çıkış takibi','Misafir şikâyetinde üst seviyeye aktarım*','Kasa ve işlem kontrolleri*','Oda durumu koordinasyonu','Görev takibi','Personel performans takibi','Etkili vardiya devri',$q$Supervisor'a raporlama$q$,'Liderlik: geri bildirim ve işbaşında yönlendirme']),
  ('fo_supervisor', array['Günlük operasyon denetimi','Vardiya planlama ve personel yerleşimi','Kalite kontrol','SOP uygulaması','Misafir memnuniyeti takibi','Şikâyet çözümü*','Personel koçluğu ve gelişimi','Operasyon raporlaması*','Performans değerlendirme*','Departman müdürleriyle koordinasyon','Zayıf noktaları belirleme ve iyileştirme','Yönetim: önceliklendirme ve ekip toplantısı'])
) s(position, topics) on s.position = p.position
cross join lateral unnest(s.topics) with ordinality t(topic, n);

alter publication supabase_realtime add table public.training_programs, public.training_items, public.training_enrollments, public.training_progress;

commit;

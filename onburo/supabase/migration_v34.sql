-- v34: Eğitim modülü Faz 2 (test, senaryo, 100 puanlık değerlendirme, final onay). v33'ten sonra bir kez çalıştırın.
begin;

alter table public.training_enrollments drop constraint training_enrollments_status_check;
alter table public.training_enrollments add constraint training_enrollments_status_check check (status in ('active','completed','cancelled'));
alter table public.training_enrollments add column test_open boolean not null default false, add column completed_at timestamptz;

-- Değerlendirme kuralları (tek satır). Yönetim onaylamadan final değerlendirme yapılamaz.
create table public.training_settings (
  id boolean primary key default true check (id),
  pass_score int not null default 80 check (pass_score between 1 and 100),
  section_min_pct int not null default 60 check (section_min_pct between 0 and 100),
  critical_failures text[] not null default array['Güvenlik kuralı ihlali','Yetkisiz anahtar / kart teslimi','Misafir bilgisinin yetkisiz paylaşılması'],
  confirmed boolean not null default false,
  confirmed_by uuid references public.profiles(id) on delete set null,
  confirmed_at timestamptz
);
insert into public.training_settings default values;

create table public.training_scenarios (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.training_programs(id) on delete cascade,
  title text not null check (length(trim(title)) > 0),
  situation text, expected text, procedure text, mistakes text,
  needs_confirm boolean not null default false,
  created_at timestamptz not null default now()
);
create index on public.training_scenarios (program_id);

-- Doğru cevap içerdiği için personel bu tabloyu okuyamaz; sorular training_test_questions ile gelir
create table public.training_questions (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.training_programs(id) on delete cascade,
  question text not null check (length(trim(question)) > 0),
  options text[] not null check (cardinality(options) between 2 and 6),
  correct int not null,
  needs_confirm boolean not null default false,
  created_at timestamptz not null default now(),
  check (correct between 1 and cardinality(options))
);
create index on public.training_questions (program_id);

create table public.training_test_attempts (
  id bigint generated always as identity primary key,
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  correct int not null, total int not null, pct int not null,
  answers jsonb not null,
  created_at timestamptz not null default now()
);

create table public.training_self_assessments (
  id bigint generated always as identity primary key,
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  knowledge int not null check (knowledge between 1 and 5),
  technical int not null check (technical between 1 and 5),
  guest int not null check (guest between 1 and 5),
  sop int not null check (sop between 1 and 5),
  team int not null check (team between 1 and 5),
  comment text,
  created_at timestamptz not null default now()
);

create table public.training_scenario_results (
  id bigint generated always as identity primary key,
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  scenario_id uuid not null references public.training_scenarios(id),
  title text not null,
  passed boolean not null,
  note text,
  evaluator_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.training_assessments (
  id bigint generated always as identity primary key,
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  knowledge int not null check (knowledge between 0 and 20),
  technical int not null check (technical between 0 and 25),
  guest int not null check (guest between 0 and 20),
  sop int not null check (sop between 0 and 20),
  team int not null check (team between 0 and 15),
  total int generated always as (knowledge + technical + guest + sop + team) stored,
  critical text,
  note text,
  pass_score int not null,
  passed boolean not null,
  evaluator_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  decision text check (decision in ('approved','returned')),
  decided_by uuid references public.profiles(id) on delete set null,
  decided_at timestamptz,
  decision_note text
);

grant select, update on public.training_settings to authenticated;
grant select, insert, update, delete on public.training_scenarios, public.training_questions to authenticated;
grant select on public.training_test_attempts, public.training_self_assessments, public.training_scenario_results, public.training_assessments to authenticated;
grant all on public.training_settings, public.training_scenarios, public.training_questions, public.training_test_attempts,
  public.training_self_assessments, public.training_scenario_results, public.training_assessments to service_role;

do $$
declare t text;
begin
  foreach t in array array['training_settings','training_scenarios','training_questions','training_test_attempts','training_self_assessments','training_scenario_results','training_assessments'] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
  -- Personel kayıtları: atamayı görebilen okur; yazma yalnızca fonksiyonlarla
  foreach t in array array['training_test_attempts','training_self_assessments','training_scenario_results','training_assessments'] loop
    execute format('create policy %I on public.%I for select to authenticated using (exists (select 1 from public.training_enrollments e where e.id = enrollment_id))', t || '_read', t);
    execute format('create index on public.%I (enrollment_id)', t);
  end loop;
end $$;

create policy ts_read on public.training_settings for select to authenticated using (public.my_role() is not null);
create policy ts_edit on public.training_settings for update to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- Senaryo (beklenen cevaplar): yönetici, süpervizör ve ilgili eğitmen
-- Süpervizör kendi eğitimini aldığı programın cevaplarını göremez
create function public.training_taking(pid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from training_enrollments where program_id = pid and user_id = auth.uid() and status = 'active') $$;
revoke execute on function public.training_taking(uuid) from public, anon;
grant execute on function public.training_taking(uuid) to authenticated;
create policy tsc_read on public.training_scenarios for select to authenticated
  using (public.my_role() = 'admin' or (public.my_role() = 'supervisor' and not public.training_taking(program_id)) or (public.my_role() is not null and exists (
    select 1 from public.training_enrollments e where e.program_id = training_scenarios.program_id and e.mentor_id = auth.uid())));
create policy tq_read on public.training_questions for select to authenticated
  using (public.my_role() = 'admin' or (public.my_role() = 'supervisor' and not public.training_taking(program_id)));
do $$
declare t text;
begin
  foreach t in array array['training_scenarios','training_questions'] loop
    execute format($p$create policy %I on public.%I for all to authenticated
      using (public.my_role() = 'admin' and exists (select 1 from public.training_programs p where p.id = program_id and p.status = 'draft'))
      with check (public.my_role() = 'admin' and exists (select 1 from public.training_programs p where p.id = program_id and p.status = 'draft'))$p$, t || '_write', t);
  end loop;
end $$;

-- Sürüm ve yayın: senaryo ve sorular da dahil
create or replace function public.training_new_version(pid uuid) returns uuid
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
  insert into training_scenarios (program_id, title, situation, expected, procedure, mistakes, needs_confirm, created_at)
    select nid, title, situation, expected, procedure, mistakes, needs_confirm, created_at from training_scenarios where program_id = pid;
  insert into training_questions (program_id, question, options, correct, needs_confirm, created_at)
    select nid, question, options, correct, needs_confirm, created_at from training_questions where program_id = pid;
  return nid;
end $$;

create or replace function public.training_publish(pid uuid) returns void
language plpgsql security definer set search_path = public as $$
declare src training_programs; n int;
begin
  if my_role() is distinct from 'admin' then raise exception 'Yetkisiz.'; end if;
  select * into src from training_programs where id = pid and status = 'draft' for update;
  if not found then raise exception 'Taslak bulunamadı.'; end if;
  if not exists (select 1 from training_items where program_id = pid) then raise exception 'Programda madde yok.'; end if;
  select (select count(*) from training_items where program_id = pid and needs_confirm)
       + (select count(*) from training_scenarios where program_id = pid and needs_confirm)
       + (select count(*) from training_questions where program_id = pid and needs_confirm) into n;
  if n > 0 then raise exception '% kayıt yönetim onayı bekliyor. Onaylanmadan yayınlanamaz.', n; end if;
  update training_programs set status = 'archived' where position = src.position and status = 'published';
  update training_programs set status = 'published', published_by = auth.uid(), published_at = now() where id = pid;
end $$;

-- Devam eden atama; evaluator = true ise çağıran eğitmen / yönetici olmalı, değilse personelin kendisi
create function public.training_active(eid uuid, evaluator boolean) returns public.training_enrollments
language plpgsql security definer set search_path = public as $$
declare e training_enrollments;
begin
  select * into e from training_enrollments where id = eid and status = 'active' for update;
  if not found or my_role() is null then raise exception 'Yetkisiz.'; end if;
  if evaluator then
    if e.user_id = auth.uid() or not (e.mentor_id is not distinct from auth.uid() or my_role() in ('admin','supervisor')) then raise exception 'Yetkisiz.'; end if;
  elsif e.user_id <> auth.uid() then raise exception 'Yetkisiz.';
  end if;
  return e;
end $$;

create function public.training_set_test(eid uuid, p_open boolean) returns void
language plpgsql security definer set search_path = public as $$
declare e training_enrollments;
begin
  e := training_active(eid, true);
  if p_open and not exists (select 1 from training_questions where program_id = e.program_id) then raise exception 'Bu programda soru yok.'; end if;
  update training_enrollments set test_open = p_open where id = eid;
end $$;

create function public.training_test_questions(eid uuid) returns table (id uuid, question text, options text[])
language plpgsql security definer set search_path = public as $$
declare e training_enrollments;
begin
  e := training_active(eid, false);
  if not e.test_open then raise exception 'Test henüz açılmadı.'; end if;
  return query select q.id, q.question, q.options from training_questions q where q.program_id = e.program_id order by q.created_at, q.id;
end $$;

create function public.training_test_submit(eid uuid, p_answers jsonb) returns int
language plpgsql security definer set search_path = public as $$
declare e training_enrollments; n int; ok int; score int;
begin
  e := training_active(eid, false);
  if not e.test_open then raise exception 'Test açık değil.'; end if;
  select count(*), count(*) filter (where p_answers->>(q.id::text) = q.correct::text) into n, ok from training_questions q where q.program_id = e.program_id;
  if n = 0 then raise exception 'Bu programda soru yok.'; end if;
  score := round(ok * 100.0 / n);
  insert into training_test_attempts (enrollment_id, correct, total, pct, answers) values (eid, ok, n, score, p_answers);
  update training_enrollments set test_open = false where id = eid;
  return score;
end $$;

create function public.training_self_assess(eid uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform training_active(eid, false);
  insert into training_self_assessments (enrollment_id, knowledge, technical, guest, sop, team, comment)
    values (eid, (p->>'knowledge')::int, (p->>'technical')::int, (p->>'guest')::int, (p->>'sop')::int, (p->>'team')::int, nullif(trim(p->>'comment'), ''));
end $$;

create function public.training_scenario_result(eid uuid, sid uuid, p_passed boolean, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare e training_enrollments; t text;
begin
  e := training_active(eid, true);
  select title into t from training_scenarios where id = sid and program_id = e.program_id;
  if not found then raise exception 'Senaryo bulunamadı.'; end if;
  insert into training_scenario_results (enrollment_id, scenario_id, title, passed, note, evaluator_id)
    values (eid, sid, t, p_passed, nullif(trim(p_note), ''), auth.uid());
end $$;

-- Final değerlendirme öncesi eksikler (boş dizi = hazır)
create function public.training_missing(eid uuid) returns text[]
language plpgsql stable security definer set search_path = public as $$
declare e training_enrollments; r text[] := '{}'; n int;
begin
  select * into e from training_enrollments where id = eid;
  if not found or my_role() is null or not coalesce(my_role() in ('admin','supervisor') or auth.uid() = e.user_id or auth.uid() = e.mentor_id, false) then raise exception 'Yetkisiz.'; end if;
  if not (select confirmed from training_settings) then r := r || 'Değerlendirme kuralları yönetim tarafından onaylanmadı'::text; end if;
  select count(*) into n from training_items i where i.program_id = e.program_id
    and not exists (select 1 from training_progress p where p.enrollment_id = eid and p.item_id = i.id and p.approved_at is not null);
  if n > 0 then r := r || format('%s eğitim maddesi onaysız', n); end if;
  if exists (select 1 from training_questions where program_id = e.program_id)
     and not exists (select 1 from training_test_attempts where enrollment_id = eid) then r := r || 'Yazılı test yapılmadı'::text; end if;
  select count(*) into n from training_scenarios s where s.program_id = e.program_id
    and not coalesce((select passed from training_scenario_results x where x.enrollment_id = eid and x.scenario_id = s.id order by x.id desc limit 1), false);
  if n > 0 then r := r || format('%s senaryo başarıyla tamamlanmadı', n); end if;
  return r;
end $$;

create function public.training_assess(eid uuid, p jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
declare s training_settings; k int := (p->>'knowledge')::int; t int := (p->>'technical')::int; g int := (p->>'guest')::int;
  o int := (p->>'sop')::int; m int := (p->>'team')::int; crit text := nullif(trim(p->>'critical'), ''); res boolean; miss text[];
begin
  perform training_active(eid, true);
  miss := training_missing(eid);
  if cardinality(miss) > 0 then raise exception '%', array_to_string(miss, ' · '); end if;
  if exists (select 1 from training_assessments where enrollment_id = eid and passed and decision is null) then
    raise exception 'Müdür onayı bekleyen bir değerlendirme var.';
  end if;
  select * into s from training_settings;
  if k is null or t is null or g is null or o is null or m is null then raise exception 'Tüm bölümleri puanlayın.'; end if;
  res := crit is null and k + t + g + o + m >= s.pass_score
    and k * 100 >= 20 * s.section_min_pct and t * 100 >= 25 * s.section_min_pct and g * 100 >= 20 * s.section_min_pct
    and o * 100 >= 20 * s.section_min_pct and m * 100 >= 15 * s.section_min_pct;
  insert into training_assessments (enrollment_id, knowledge, technical, guest, sop, team, critical, note, pass_score, passed, evaluator_id)
    values (eid, k, t, g, o, m, crit, nullif(trim(p->>'note'), ''), s.pass_score, res, auth.uid());
  return res;
end $$;

-- Departman müdürü onayı: yalnızca Admin / Manager; değerlendiren kişi kendi değerlendirmesini onaylayamaz
create function public.training_decide(aid bigint, p_approve boolean, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare a training_assessments; e training_enrollments;
begin
  if my_role() is distinct from 'admin' then raise exception 'Final onay yalnızca Admin / Manager tarafından verilir.'; end if;
  select * into a from training_assessments where id = aid and passed and decision is null for update;
  if not found then raise exception 'Onay bekleyen değerlendirme bulunamadı.'; end if;
  e := training_active(a.enrollment_id, true);
  if a.evaluator_id = auth.uid() then raise exception 'Kendi yaptığınız değerlendirmeyi onaylayamazsınız.'; end if;
  if not p_approve and nullif(trim(p_note), '') is null then raise exception 'Geri gönderme nedeni gerekli.'; end if;
  if p_approve and cardinality(training_missing(e.id)) > 0 then raise exception '%', array_to_string(training_missing(e.id), ' · '); end if;
  update training_assessments set decision = case when p_approve then 'approved' else 'returned' end,
    decided_by = auth.uid(), decided_at = now(), decision_note = nullif(trim(p_note), '') where id = aid;
  if p_approve then update training_enrollments set status = 'completed', completed_at = now(), test_open = false where id = e.id; end if;
end $$;

revoke execute on function public.training_active(uuid, boolean) from public, anon, authenticated;
do $$
declare fn text;
begin
  foreach fn in array array['training_set_test(uuid,boolean)','training_test_questions(uuid)','training_test_submit(uuid,jsonb)','training_self_assess(uuid,jsonb)',
    'training_scenario_result(uuid,uuid,boolean,text)','training_missing(uuid)','training_assess(uuid,jsonb)','training_decide(bigint,boolean,text)'] loop
    execute format('revoke execute on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;

alter publication supabase_realtime add table public.training_settings, public.training_scenarios, public.training_questions,
  public.training_test_attempts, public.training_self_assessments, public.training_scenario_results, public.training_assessments;

commit;

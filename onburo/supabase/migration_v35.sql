-- v35: Eğitim modülü Faz 3 (30. gün değerlendirmesi, bekleyen iş sayıları). v34'ten sonra bir kez çalıştırın.
begin;

create table public.training_followups (
  id bigint generated always as identity primary key,
  enrollment_id uuid not null references public.training_enrollments(id) on delete cascade,
  knowledge int not null check (knowledge between 0 and 20),
  technical int not null check (technical between 0 and 25),
  guest int not null check (guest between 0 and 20),
  sop int not null check (sop between 0 and 20),
  team int not null check (team between 0 and 15),
  total int generated always as (knowledge + technical + guest + sop + team) stored,
  strengths text, improve text, action text,
  outcome text not null check (outcome in ('ok','support')),
  evaluator_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  ack_at timestamptz, ack_comment text
);
create index on public.training_followups (enrollment_id);
grant select on public.training_followups to authenticated;
grant all on public.training_followups to service_role;
alter table public.training_followups enable row level security;
create policy tf_read on public.training_followups for select to authenticated
  using (exists (select 1 from public.training_enrollments e where e.id = enrollment_id));

-- Sıradaki 30. gün değerlendirmesinin tarihi; gerekmiyorsa null. "Destek gerekli" sonucu 30 gün sonrasına yenisini açar.
create function public.training_followup_due(eid uuid) returns date
language sql stable security invoker set search_path = public as $$
  select case when f.outcome = 'ok' then null
    else (coalesce(f.created_at, e.completed_at) at time zone 'Europe/Nicosia')::date + 30 end
  from training_enrollments e
  left join lateral (select outcome, created_at from training_followups where enrollment_id = e.id order by id desc limit 1) f on true
  where e.id = eid and e.status = 'completed'
$$;

create function public.training_followup(eid uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare e training_enrollments; due date; res text := p->>'outcome'; act text := nullif(trim(p->>'action'), '');
begin
  select * into e from training_enrollments where id = eid and status = 'completed' for update;
  if not found or my_role() is null or e.user_id = auth.uid()
     or not coalesce(my_role() in ('admin','supervisor') or e.mentor_id = auth.uid(), false) then raise exception 'Yetkisiz.'; end if;
  due := training_followup_due(eid);
  if due is null then raise exception '30. gün değerlendirmesi tamamlanmış.'; end if;
  if (now() at time zone 'Europe/Nicosia')::date < due - 7 then raise exception 'Değerlendirme % tarihinden itibaren yapılabilir.', to_char(due - 7, 'DD.MM.YYYY'); end if;
  if res = 'support' and act is null then raise exception 'Destek gerekliyse eylem planını yazın.'; end if;
  insert into training_followups (enrollment_id, knowledge, technical, guest, sop, team, strengths, improve, action, outcome, evaluator_id)
    values (eid, (p->>'knowledge')::int, (p->>'technical')::int, (p->>'guest')::int, (p->>'sop')::int, (p->>'team')::int,
      nullif(trim(p->>'strengths'), ''), nullif(trim(p->>'improve'), ''), act, res, auth.uid());
end $$;

create function public.training_followup_ack(fid bigint, p_comment text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  update training_followups f set ack_at = now(), ack_comment = nullif(trim(p_comment), '')
  where f.id = fid and f.ack_at is null and my_role() is not null
    and exists (select 1 from training_enrollments e where e.id = f.enrollment_id and e.user_id = auth.uid());
  if not found then raise exception 'Yetkisiz.'; end if;
end $$;

-- Menü rozeti ve Görevlerim uyarısı için bana düşen işler
create function public.training_todo() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); r text := my_role(); today date := (now() at time zone 'Europe/Nicosia')::date;
begin
  if r is null then return '{}'::jsonb; end if;
  return jsonb_build_object(
    'test', (select count(*) from training_enrollments where user_id = me and status = 'active' and test_open),
    'ack', (select count(*) from training_followups f join training_enrollments e on e.id = f.enrollment_id where e.user_id = me and f.ack_at is null),
    'approve', (select count(*) from training_progress p join training_enrollments e on e.id = p.enrollment_id
       where e.status = 'active' and e.mentor_id = me and p.self_done_at is not null and p.approved_at is null),
    'followup', (select count(*) from training_enrollments e where e.status = 'completed' and e.user_id <> me
       and (e.mentor_id = me or r in ('admin','supervisor')) and training_followup_due(e.id) <= today),
    'decide', (select count(*) from training_assessments a join training_enrollments e on e.id = a.enrollment_id
       where r = 'admin' and e.status = 'active' and a.passed and a.decision is null and e.user_id <> me and a.evaluator_id is distinct from me));
end $$;

do $$
declare fn text;
begin
  foreach fn in array array['training_followup_due(uuid)','training_followup(uuid,jsonb)','training_followup_ack(bigint,text)','training_todo()'] loop
    execute format('revoke execute on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;

alter publication supabase_realtime add table public.training_followups;

commit;

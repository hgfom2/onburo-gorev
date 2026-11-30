-- v18: Resepsiyonist, derecesi uygun her görevi tamamlayabilir; görevi kimin tamamladığı kaydedilir
begin;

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

commit;

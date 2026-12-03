-- v23: Vardiya planına göre otomatik görev atama
-- Şablondan üretilen, atanmamış görevleri ve alt maddeleri o günkü vardiya planındaki kişilere dağıtır.
-- UYGULAMA SIRASI: 1) bu SQL (Supabase > SQL Editor), 2) kodu yayınla (deploy). Eski kod yeni sütunları kullanmaz, bozulmaz.
-- Migration sonrası özellik KAPALIDIR (assign_settings.enabled = false). Vardiya planı > "Otomatik atama" ekranından açılır.
begin;

-- Sistemin atadığını elle atanandan ayırmak için işaret. Elle atama ya da atamayı kaldırma işareti kendiliğinden siler.
alter table tasks add column auto_assigned boolean not null default false;
alter table task_items add column auto_assigned boolean not null default false;

-- Tek satırlık ayar tablosu (id = 1). Yalnızca admin / süpervizör okur ve değiştirir.
create table assign_settings (
  id int primary key default 1 check (id = 1),
  enabled boolean not null default false,
  departments text[] not null default array['Resepsiyon'] check (cardinality(departments) <= 20)
);
insert into assign_settings (id) values (1);

revoke all on assign_settings from anon, authenticated;
grant select on assign_settings to authenticated;
grant update (enabled, departments) on assign_settings to authenticated;
grant all on assign_settings to service_role;
alter table assign_settings enable row level security;
create policy assign_read on assign_settings for select to authenticated using (my_role() in ('admin', 'supervisor'));
create policy assign_update on assign_settings for update to authenticated
  using (my_role() in ('admin', 'supervisor')) with check (my_role() in ('admin', 'supervisor'));
create trigger audit_assign_settings after update on assign_settings for each row execute function audit_row();

-- İşaret yalnızca apply_plan_assignments() tarafından yazılır. Diğer herkes için:
--   yeni satır => false; atanan değişirse => false; aksi halde eski değer korunur (istemci işareti açıp kapatamaz).
-- Ad sırası önemli: BEFORE tetikleyicileri alfabetik çalışır (tasks_check_assignee < tasks_flag_auto < tasks_guard).
create function flag_auto_assign() returns trigger language plpgsql set search_path = public as $$
begin
  if coalesce(current_setting('app.auto_assign', true), '') = '1' and current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  if tg_op = 'INSERT' then new.auto_assigned := false;
  elsif new.assignee is distinct from old.assignee then new.auto_assigned := false;
  else new.auto_assigned := old.auto_assigned;
  end if;
  return new;
end $$;
revoke execute on function flag_auto_assign() from public, anon, authenticated;
create trigger tasks_flag_auto before insert or update on tasks for each row execute function flag_auto_assign();
create trigger task_items_flag_auto before insert or update on task_items for each row execute function flag_auto_assign();

-- Denetim kaydı: otomatik atamalar "Sistem (vardiya planı)" adıyla yazılır (v20 sürümüne tek fark: nm / actor)
create or replace function audit_row() returns trigger language plpgsql security definer set search_path = public as $$
declare o jsonb; n jsonb; d jsonb; src jsonb; k text; rid uuid; nm text; lbl text; tt text;
  sys boolean := coalesce(current_setting('app.auto_assign', true), '') = '1';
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
  if sys then nm := 'Sistem (vardiya planı)';
  else select full_name into nm from profiles where id = auth.uid();
  end if;
  insert into audit_log(actor, actor_name, action, table_name, row_id, label, details)
    values (case when sys then null else auth.uid() end, nm, tg_op, tg_table_name, rid, lbl, d);
  return null;
end $$;

-- Vardiya planına göre otomatik atama.
--  * Kimler: staff.active, uygulama hesabı (profile_id) bağlı ve aktif, bölümü ayarlardaki listede, o gün izinli değil.
--  * Vardiya eşlemesi: kişinin plan saatleri (ör. D 12-20, E 09-18, M 18-02) A / B / C pencereleriyle kesiştirilir;
--    en çok örtüşen vardiya seçilir, eşitlikte erken vardiya. Kişi günde tek vardiyaya sayılır.
--  * Ne: şablondan üretilmiş (template_id dolu, grup değil), açık görevler ve açık görevlerin tamamlanmamış alt maddeleri.
--    Yalnızca atanmamış olanlar ya da sistemin kendi atadıkları (auto_assigned) işlenir. Elle atanana dokunulmaz.
--  * Seçim: o günkü yükü (görev + alt madde) en az olan; kişinin rol gücü >= görev derecesi; yönetime özel kategori resepsiyoniste verilmez.
--    Eşitlikte düşük rol gücü, sonra personel sırası.
--  * Kararlılık: sistemin önceki ataması geçerliyse (kişi hâlâ o vardiyada ve yetkili) yerinde kalır; yeniden dağıtılmaz.
--  * Bitmiş vardiyaların görevlerine dokunulmaz.
-- p_from / p_to boşsa: şu anki operasyon günü (08:00'e kadar dünün C vardiyası sürer) .. bugün. En çok 15 gün.
-- Çağıranlar: admin / süpervizör (arayüz) ve service_role (cron).
create function apply_plan_assignments(p_from date default null, p_to date default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  cfg assign_settings%rowtype;
  v_now timestamp := now() at time zone 'Europe/Nicosia';
  v_day date; pool jsonb; work jsonb; loads jsonb; tgt jsonb;
  r record; v_pick uuid; v_new uuid; v_key text; v_uid text;
  n_days int := 0; n_tasks int := 0; n_items int := 0; n_kept int := 0; n_cleared int := 0; n_none int := 0;
begin
  if auth.uid() is not null and coalesce(my_role(), '') not in ('admin', 'supervisor') then
    raise exception 'Bu işlem için yetkiniz yok.';
  end if;
  select * into cfg from assign_settings where id = 1;
  if not found or not cfg.enabled then return jsonb_build_object('enabled', false); end if;

  p_from := coalesce(p_from, ((v_now - interval '8 hours'))::date);
  p_to := coalesce(p_to, v_now::date);
  if p_to < p_from or p_to - p_from > 14 then raise exception 'Tarih aralığı geçersiz.'; end if;

  perform pg_advisory_xact_lock(hashtext('apply_plan_assignments'));
  perform set_config('app.auto_assign', '1', true);

  for v_day in select g::date from generate_series(p_from::timestamp, p_to::timestamp, interval '1 day') g loop
    n_days := n_days + 1;

    -- 1) O gün çalışan kişiler ve en çok örtüştükleri vardiya
    select coalesce(jsonb_agg(jsonb_build_object('uid', pk.uid, 'shift', pk.shift, 'pw', pk.pw, 'role', pk.role, 'ord', pk.sort_order)), '[]'::jsonb)
      into pool
    from (
      select distinct on (ov.staff_id) ov.staff_id, ov.uid, ov.sort_order, ov.role, ov.pw, ov.shift
      from (
        select iv.staff_id, iv.uid, iv.sort_order, iv.role, iv.pw, w.code as shift,
               extract(epoch from least(iv.e_at, (v_day + w.end_offset) + w.end_time)
                                - greatest(iv.s_at, (v_day + w.start_offset) + w.start_time)) as secs
        from (
          select s.id as staff_id, s.profile_id as uid, s.sort_order, pr.role,
                 case when pr.role = 'admin' then 5 else pr.power end as pw,
                 (v_day + a.start_offset) + a.start_time as s_at,
                 (v_day + b.end_offset) + b.end_time as e_at
          from staff_plan sp
          join staff s on s.id = sp.staff_id and s.active and s.profile_id is not null and s.department = any (cfg.departments)
          join profiles pr on pr.id = s.profile_id and pr.active
          join shift_types a on a.code = sp.start_code
          join shift_types b on b.code = sp.end_code
          where sp.plan_date = v_day and sp.absence_code is null
        ) iv
        cross join shift_types w
        where w.code in ('A', 'B', 'C')
      ) ov
      where ov.secs > 0
      order by ov.staff_id, ov.secs desc, ov.shift
    ) pk;

    -- 2) İşlenecek görevler ve maddeler (zor olandan kolaya, süreye göre sıralı)
    select coalesce(jsonb_agg(to_jsonb(z) order by z.ord), '[]'::jsonb)
      into work
    from (
      select w.*, (row_number() over (order by w.lvl desc, w.due_at nulls last, w.title, w.kind, w.sort, w.id))::int as ord
      from (
        select 't' as kind, x.id, x.shift, x.level as lvl, coalesce(k.mgr_only, false) as mgr_only,
               x.assignee, x.auto_assigned as auto, x.due_at, x.title, 0 as sort
        from tasks x
        join shift_types sh on sh.code = x.shift
        left join categories k on k.id = x.category_id
        where x.due_date = v_day and x.status = 'open' and x.template_id is not null and x.group_id is null
          and (v_day + sh.end_offset) + sh.end_time > v_now
        union all
        select 'i', i.id, x.shift, x.level, coalesce(k.mgr_only, false), i.assignee, i.auto_assigned, x.due_at, x.title, i.sort
        from task_items i
        join tasks x on x.id = i.task_id
        join shift_types sh on sh.code = x.shift
        left join categories k on k.id = x.category_id
        where x.due_date = v_day and x.status = 'open' and x.template_id is not null and x.group_id is null
          and not i.done and (v_day + sh.end_offset) + sh.end_time > v_now
      ) w
    ) z;

    -- 3) O günkü mevcut yük: iptal edilmemiş tüm atanmış görevler ve maddeler (elle atananlar ve tamamlananlar dahil)
    select coalesce(jsonb_object_agg(l.uid::text, l.n), '{}'::jsonb)
      into loads
    from (
      select u.uid, count(*) as n
      from (
        select x.assignee as uid from tasks x
        where x.due_date = v_day and x.status <> 'cancelled' and x.assignee is not null
        union all
        select i.assignee from task_items i join tasks x on x.id = i.task_id
        where x.due_date = v_day and x.status <> 'cancelled' and i.assignee is not null
      ) u
      group by u.uid
    ) l;

    tgt := '{}'::jsonb;

    -- 4) Sistemin önceki ataması hâlâ geçerliyse kalır; geçersizse yük düşer ve yeniden seçilecek
    for r in select q.kind, q.id, q.shift, q.lvl, q.mgr_only, q.assignee
             from jsonb_to_recordset(work) as q(kind text, id uuid, shift text, lvl int, mgr_only boolean, assignee uuid, auto boolean)
             where q.auto and q.assignee is not null loop
      if exists (select 1 from jsonb_to_recordset(pool) as c(uid uuid, shift text, pw int, role text, ord int)
                 where c.uid = r.assignee and c.shift = r.shift and c.pw >= r.lvl and not (r.mgr_only and c.role = 'receptionist')) then
        tgt := tgt || jsonb_build_object(r.kind || ':' || r.id::text, r.assignee);
      else
        v_uid := r.assignee::text;
        loads := jsonb_set(loads, array[v_uid], to_jsonb(greatest(coalesce((loads ->> v_uid)::int, 0) - 1, 0)), true);
      end if;
    end loop;

    -- 5) Atanmamış (ya da yeniden seçilecek) her satır için en az yüklü uygun kişi
    for r in select q.kind, q.id, q.shift, q.lvl, q.mgr_only
             from jsonb_to_recordset(work) as q(kind text, id uuid, shift text, lvl int, mgr_only boolean, assignee uuid, auto boolean, ord int)
             where (q.assignee is null or q.auto)
             order by q.ord loop
      v_key := r.kind || ':' || r.id::text;
      if tgt ? v_key then continue; end if;
      v_pick := null;
      select c.uid into v_pick
      from jsonb_to_recordset(pool) as c(uid uuid, shift text, pw int, role text, ord int)
      where c.shift = r.shift and c.pw >= r.lvl and not (r.mgr_only and c.role = 'receptionist')
      order by coalesce((loads ->> c.uid::text)::int, 0), c.pw, c.ord, c.uid
      limit 1;
      tgt := tgt || jsonb_build_object(v_key, v_pick);
      if v_pick is not null then
        v_uid := v_pick::text;
        loads := jsonb_set(loads, array[v_uid], to_jsonb(coalesce((loads ->> v_uid)::int, 0) + 1), true);
      end if;
    end loop;

    -- 6) Yalnızca değişenler yazılır
    for r in select q.kind, q.id, q.assignee, q.auto
             from jsonb_to_recordset(work) as q(kind text, id uuid, assignee uuid, auto boolean)
             where tgt ? (q.kind || ':' || q.id::text) loop
      v_new := (tgt ->> (r.kind || ':' || r.id::text))::uuid;
      if v_new is null then
        if r.auto then
          if r.kind = 't' then update tasks set assignee = null, auto_assigned = false where id = r.id;
          else update task_items set assignee = null, auto_assigned = false where id = r.id; end if;
          n_cleared := n_cleared + 1;
        else
          n_none := n_none + 1;
        end if;
      elsif r.auto and r.assignee = v_new then
        n_kept := n_kept + 1;
      else
        if r.kind = 't' then
          update tasks set assignee = v_new, auto_assigned = true where id = r.id;
          n_tasks := n_tasks + 1;
        else
          update task_items set assignee = v_new, auto_assigned = true where id = r.id;
          n_items := n_items + 1;
        end if;
      end if;
    end loop;
  end loop;

  perform set_config('app.auto_assign', '', true);
  return jsonb_build_object('enabled', true, 'days', n_days, 'tasks', n_tasks, 'items', n_items,
                            'kept', n_kept, 'cleared', n_cleared, 'unassigned', n_none);
end $$;
revoke execute on function apply_plan_assignments(date, date) from public, anon;
grant execute on function apply_plan_assignments(date, date) to authenticated, service_role;

commit;

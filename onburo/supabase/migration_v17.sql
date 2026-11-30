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

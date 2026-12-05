-- v40: Süpervizör rol gücü sabit 5; otomatik atama admin / manager'a görev vermez.
-- Supabase > SQL Editor'de bir kez çalıştırın. Kodu yayınlamadan ÖNCE çalıştırılmalı.
begin;

-- Admin, Manager (role = 'admin') ve Süpervizör: rol gücü her zaman 5, görev derecesi sınırlamaz
create or replace function power_of(uid uuid) returns int language sql stable security definer set search_path = public as $$
  select case when role in ('admin','supervisor') then 5 else power end from profiles where id = uid $$;
create or replace function my_power() returns int language sql stable security definer set search_path = public as $$
  select case when role in ('admin','supervisor') then 5 else power end from profiles where id = auth.uid() and active $$;
update profiles set power = 5 where role in ('admin','supervisor') and power <> 5;

-- Otomatik atama havuzundan admin ve manager çıkarılır (ikisinin de role değeri 'admin').
do $do$
declare def text; patched text;
begin
  def := pg_get_functiondef('public.apply_plan_assignments(date,date)'::regprocedure);
  patched := replace(def, 'join profiles pr on pr.id = s.profile_id and pr.active',
                          $r$join profiles pr on pr.id = s.profile_id and pr.active and pr.role <> 'admin'$r$);
  if patched = def then raise exception 'apply_plan_assignments beklenen biçimde değil.'; end if;
  execute patched;
end $do$;

commit;

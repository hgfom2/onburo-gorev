-- v26: Yeni kullanıcı grupları + off / izin talepleri. Supabase > SQL Editor'de bir kez çalıştırın.
begin;

alter table profiles drop constraint profiles_user_group_check;
alter table profiles add constraint profiles_user_group_check
  check (user_group in ('admin','manager','supervisor','receptionist','santralist','rezidans','bellboy','buggy','trainee'));

create table leave_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  code text not null references absence_types(code) check (code <> 'CITY'),
  date_from date not null,
  date_to date not null,
  note text check (char_length(note) <= 300),
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  decision_note text check (char_length(decision_note) <= 300),
  decided_by uuid references profiles(id) on delete set null,
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  check (date_to >= date_from and date_to - date_from < 60)
);
create index on leave_requests (date_from, date_to);

create function guard_leave() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    if new.date_from < (now() at time zone 'Europe/Nicosia')::date then raise exception 'Geçmiş tarih için talep açılamaz.'; end if;
    perform pg_advisory_xact_lock(hashtext(new.user_id::text));
    if exists (select 1 from leave_requests r where r.user_id = new.user_id and r.status in ('pending','approved')
               and r.date_from <= new.date_to and r.date_to >= new.date_from) then
      raise exception 'Bu tarihler için bekleyen veya onaylı bir talep zaten var.';
    end if;
  elsif new.status is distinct from old.status then
    if old.status = 'cancelled' then raise exception 'Geri çekilen talep değiştirilemez.'; end if;
    if new.status = 'cancelled' then new.decided_by := null; new.decided_at := null;
    else new.decided_by := auth.uid(); new.decided_at := now(); end if;
  end if;
  return new;
end $$;
revoke execute on function guard_leave() from public, anon, authenticated;
create trigger leave_guard before insert or update on leave_requests for each row execute function guard_leave();

alter table leave_requests enable row level security;
revoke all on leave_requests from anon, authenticated;
grant select on leave_requests to authenticated;
grant insert (code, date_from, date_to, note) on leave_requests to authenticated;
grant update (status, decision_note) on leave_requests to authenticated;
grant all on leave_requests to service_role;

create policy leave_read on leave_requests for select to authenticated
  using (my_role() is not null and (user_id = auth.uid() or my_role() = 'admin'));
create policy leave_insert on leave_requests for insert to authenticated
  with check (my_role() is not null and user_id = auth.uid() and status = 'pending');
create policy leave_decide on leave_requests for update to authenticated
  using (my_role() = 'admin') with check (my_role() = 'admin');
create policy leave_cancel on leave_requests for update to authenticated
  using (my_role() is not null and user_id = auth.uid() and status = 'pending')
  with check (user_id = auth.uid() and status = 'cancelled');

alter publication supabase_realtime add table leave_requests;

commit;

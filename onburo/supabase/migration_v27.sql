-- v27: Rol yetkileri tablosu (canlı veritabanına uygulandı).
create table public.role_permissions (
  user_group text not null check (user_group in
    ('supervisor','receptionist','santralist','rezidans','bellboy','buggy','trainee')),
  module text not null check (module in
    ('gorevlerim','vardiya','vardiya_plani','bilgilendirmeler','gruplar')),
  can_view boolean not null default false,
  can_add boolean not null default false,
  can_edit boolean not null default false,
  can_delete boolean not null default false,
  primary key (user_group, module),
  check (can_view or not (can_add or can_edit or can_delete))
);

alter table public.role_permissions enable row level security;
create policy rp_read on public.role_permissions for select to authenticated using (public.my_role() is not null);
create policy rp_write on public.role_permissions for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

create function public.has_perm(m text, act text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select p.user_group in ('admin','manager') or coalesce(case act
      when 'view' then r.can_view when 'add' then r.can_add
      when 'edit' then r.can_edit when 'delete' then r.can_delete end, false)
    from profiles p
    left join role_permissions r on r.user_group = p.user_group and r.module = m
    where p.id = auth.uid() and p.active), false)
$$;
revoke execute on function public.has_perm(text, text) from public, anon;
grant execute on function public.has_perm(text, text) to authenticated;

insert into public.role_permissions (user_group, module, can_view, can_add, can_edit, can_delete)
select g, m, true,
  case when g = 'supervisor' then m <> 'vardiya_plani' else g in ('receptionist','santralist') and m in ('gorevlerim','vardiya') end,
  case when g = 'supervisor' then m <> 'vardiya_plani' else g in ('receptionist','santralist') and m in ('gorevlerim','vardiya') end,
  g = 'supervisor' and m in ('gorevlerim','vardiya','gruplar')
from unnest(array['supervisor','receptionist','santralist','rezidans','bellboy','buggy','trainee']) g
cross join unnest(array['gorevlerim','vardiya','vardiya_plani','bilgilendirmeler','gruplar']) m;

-- v31: VIP misafir kuralları
create table if not exists public.hotel_vip_rules (
  field text not null check (field in ('vip', 'special', 'voucher')),
  value text not null check (btrim(value) <> ''),
  primary key (field, value)
);
alter table public.hotel_vip_rules enable row level security;
drop policy if exists hotel_vip_rules_read on public.hotel_vip_rules;
create policy hotel_vip_rules_read on public.hotel_vip_rules for select to authenticated using (public.my_role() is not null);
drop policy if exists hotel_vip_rules_write on public.hotel_vip_rules;
create policy hotel_vip_rules_write on public.hotel_vip_rules for all to authenticated using (public.my_role() = 'admin') with check (public.my_role() = 'admin');
grant select, insert, update, delete on public.hotel_vip_rules to authenticated;

-- mevcut davranış başlangıç kuralı olarak
insert into public.hotel_vip_rules (field, value) values
  ('vip', 'VIP 1'), ('vip', 'VIP 2'), ('vip', 'VIP 3'), ('voucher', 'OGUN OZATA')
on conflict do nothing;

do $$ begin
  alter publication supabase_realtime add table public.hotel_vip_rules;
exception when duplicate_object then null; end $$;

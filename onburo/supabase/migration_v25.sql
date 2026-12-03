-- v25: Kullanıcı ayarları (Ayarlarım sayfası). Supabase > SQL Editor'de bir kez çalıştırın.
begin;

create table user_prefs (
  user_id uuid primary key references profiles(id) on delete cascade,
  theme text not null default 'system' check (theme in ('system','light','dark')),
  bg text not null default 'default' check (bg in ('default','cream','blue','green','gray','rose')),
  font text not null default 'normal' check (font in ('normal','large')),
  start_page text not null default 'mine' check (start_page in ('mine','shift','handover'))
);
alter table user_prefs enable row level security;
revoke all on user_prefs from anon;
grant select, insert, update on user_prefs to authenticated;
grant all on user_prefs to service_role;
create policy "prefs_own" on user_prefs for all to authenticated
  using (user_id = auth.uid() and my_role() is not null)
  with check (user_id = auth.uid() and my_role() is not null);

commit;

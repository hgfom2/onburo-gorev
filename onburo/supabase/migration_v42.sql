-- v42: Kullanım takibi (uygulama açıkken otomatik "buradayım" kaydı).
-- Supabase > SQL Editor'de bir kez çalıştırın. Kodu yayınlamadan ÖNCE çalıştırılmalı.
begin;

-- Kişi başına 5 dakikalık dilimde tek satır; 30 günden eskiler cron ile silinir
create table app_presence (
  user_id uuid not null references profiles(id) on delete cascade,
  slot timestamptz not null,
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  primary key (user_id, slot)
);
create index on app_presence (slot);
create index on app_presence (first_seen);
alter table app_presence enable row level security;
create policy app_presence_read on app_presence for select to authenticated using (my_role() in ('admin','supervisor'));
revoke all on app_presence from anon, authenticated;
grant select on app_presence to authenticated;      -- yazma yalnızca touch_presence() ile
grant all on app_presence to service_role;

-- Kullanıcı ve saat sunucuda belirlenir; pasif hesap kayıt bırakmaz
create function touch_presence() returns void language sql security definer set search_path = public as $$
  insert into app_presence (user_id, slot)
  select id, to_timestamp(floor(extract(epoch from now()) / 300) * 300) from profiles where id = auth.uid() and active
  on conflict (user_id, slot) do update set last_seen = now()
$$;
revoke execute on function touch_presence() from public, anon;
grant execute on function touch_presence() to authenticated;

commit;

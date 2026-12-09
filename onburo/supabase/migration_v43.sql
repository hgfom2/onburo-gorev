-- v43: Görev görünürlüğü (hangi gruplar görsün) ve yeni kullanıcı grubu "Bellcaptain".
-- Supabase > SQL Editor'de bir kez çalıştırın. Kodu yayınlamadan ÖNCE çalıştırılmalı
-- (yeni kod tasks/templates.audience sütununu yazar; sütun yoksa görev kaydı hata verir).
begin;

-- Bellcaptain: profiles ve role_permissions grup kısıtları
alter table profiles drop constraint profiles_user_group_check;
alter table profiles add constraint profiles_user_group_check
  check (user_group in ('admin','manager','supervisor','receptionist','santralist','rezidans','bellboy','bellcaptain','buggy','trainee'));
alter table role_permissions drop constraint role_permissions_user_group_check;
alter table role_permissions add constraint role_permissions_user_group_check
  check (user_group in ('supervisor','receptionist','santralist','rezidans','bellboy','bellcaptain','buggy','trainee'));

-- Görünürlük: null = hepsi; dolu ise yalnızca seçili ekipler (yönetici/manager/süpervizör her zaman görür)
alter table tasks add column audience text[]
  check (audience is null or (cardinality(audience) > 0 and audience <@ array['resepsiyon','bellboy_buggy','rezidans']));
alter table templates add column audience text[]
  check (audience is null or (cardinality(audience) > 0 and audience <@ array['resepsiyon','bellboy_buggy','rezidans']));

commit;

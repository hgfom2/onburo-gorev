-- v44: Tekrarlayan görevde "vardiya başladıktan N dakika sonra" bitiş süresi.
-- Supabase > SQL Editor'de bir kez çalıştırın. Kodu yayınlamadan ÖNCE çalıştırılmalı
-- (yeni kod templates.due_after_min sütununu yazar; sütun yoksa tekrarlayan görev kaydı hata verir).
begin;
alter table templates add column due_after_min int check (due_after_min is null or due_after_min between 1 and 480);
commit;

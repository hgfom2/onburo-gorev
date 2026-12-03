-- v24: Grup görevleri B vardiyasında. Supabase > SQL Editor'de bir kez çalıştırın.
begin;

alter table group_rules alter column shift set default 'B';
update group_rules set shift = 'B' where shift <> 'B';

-- Mevcut grupların bugün ve sonrasındaki açık görevleri B vardiyasına taşınır
update tasks set shift = 'B', due_at = (due_date + time '23:59') at time zone 'Europe/Nicosia'
  where group_id is not null and rule_id is not null and status = 'open' and shift <> 'B'
    and due_date >= (now() at time zone 'Europe/Nicosia')::date;

commit;

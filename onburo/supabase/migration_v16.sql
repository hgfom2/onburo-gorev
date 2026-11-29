-- v16: Grup bilgilerini (bileklik rengi, not dahil) yalnızca admin/süpervizör güncelleyebilir.
-- tasks için REPLICA IDENTITY FULL: canlı güncellemede eski satır da gelir ("görev bana yeni atandı" bildirimi için).
drop policy groups_update on beo_groups;
create policy groups_update on beo_groups for update to authenticated
  using (my_role() in ('admin','supervisor')) with check (my_role() in ('admin','supervisor'));
alter table tasks replica identity full;

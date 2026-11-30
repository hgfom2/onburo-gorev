-- v19: Denetim kaydını süpervizör de okuyabilir
drop policy audit_read on audit_log;
create policy audit_read on audit_log for select to authenticated using (my_role() in ('admin','supervisor'));

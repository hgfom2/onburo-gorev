-- v22: Vardiya planı notları yalnızca admin ve süpervizör tarafından görülür
drop policy notes_read on plan_notes;
create policy notes_read on plan_notes for select to authenticated using (my_role() in ('admin', 'supervisor'));

-- v38: Taslak eğitim programlarındaki [HOTEL MANAGEMENT TO CONFIRM] maddeleri yönetimce onaylandı. v37'den sonra çalıştırın.
begin;

update training_items i set activity = replace(i.activity, '[HOTEL MANAGEMENT TO CONFIRM]:', 'Eğitmen aktarır:'), needs_confirm = false
from training_programs p
where p.id = i.program_id and p.status = 'draft' and (i.needs_confirm or i.activity like '%[HOTEL MANAGEMENT TO CONFIRM]:%');

update training_scenarios s set needs_confirm = false
from training_programs p where p.id = s.program_id and p.status = 'draft' and s.needs_confirm;

update training_questions q set needs_confirm = false
from training_programs p where p.id = q.program_id and p.status = 'draft' and q.needs_confirm;

commit;

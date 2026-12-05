-- v39: Eğitim modülü veritabanından kaldırılır (v33–v38 geri alınır). Eğitim verileri kalıcı olarak silinir.
begin;

drop table if exists
  public.training_followups, public.training_assessments, public.training_scenario_results,
  public.training_self_assessments, public.training_test_attempts, public.training_questions,
  public.training_scenarios, public.training_settings, public.training_progress,
  public.training_enrollments, public.training_items, public.training_programs cascade;

drop function if exists
  public.training_active(uuid, boolean), public.training_approve(uuid, uuid, boolean, text), public.training_assess(uuid, jsonb),
  public.training_copy_handbook(), public.training_decide(bigint, boolean, text), public.training_enroll(uuid, uuid, uuid, date),
  public.training_followup(uuid, jsonb), public.training_followup_ack(bigint, text), public.training_followup_due(uuid),
  public.training_mark(uuid, uuid, boolean), public.training_missing(uuid), public.training_new_version(uuid),
  public.training_publish(uuid), public.training_scenario_result(uuid, uuid, boolean, text), public.training_self_assess(uuid, jsonb),
  public.training_set_test(uuid, boolean), public.training_taking(uuid), public.training_test_questions(uuid),
  public.training_test_submit(uuid, jsonb), public.training_todo(), public.training_update_enrollment(uuid, uuid, text);

commit;

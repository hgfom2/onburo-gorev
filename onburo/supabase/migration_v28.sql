-- v28: Gruplar ve Bilgilendirme yetkileri role_permissions'a bağlanır. Supabase > SQL Editor'de bir kez çalıştırın.
begin;

update role_permissions set can_add = true, can_edit = true, can_delete = true
  where user_group = 'supervisor' and module in ('gruplar','bilgilendirmeler');

-- Gruplar
drop policy groups_insert on beo_groups;
drop policy groups_update on beo_groups;
drop policy groups_delete on beo_groups;
create policy groups_insert on beo_groups for insert to authenticated with check (has_perm('gruplar','add'));
create policy groups_update on beo_groups for update to authenticated
  using (has_perm('gruplar','edit') or has_perm('gruplar','delete'))
  with check (has_perm('gruplar','edit') or has_perm('gruplar','delete'));
create policy groups_delete on beo_groups for delete to authenticated using (has_perm('gruplar','delete'));

create or replace function guard_group_update() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if new.status is distinct from old.status and not has_perm('gruplar','delete') then
    raise exception 'Grubu iptal etme / yeniden açma yetkiniz yok.';
  end if;
  if (to_jsonb(new) - 'status') is distinct from (to_jsonb(old) - 'status') and not has_perm('gruplar','edit') then
    raise exception 'Grubu değiştirme yetkiniz yok.';
  end if;
  return new;
end $$;

-- Görev üretimi: yetki kontrolü değişir; üretim sırasında resepsiyonist görev korumaları atlanır
do $do$
declare fn text; def text; patched text;
begin
  def := pg_get_functiondef('public.generate_group_tasks(uuid)'::regprocedure);
  patched := replace(def, $a$if my_role() is null or my_role() not in ('admin','supervisor') then raise exception 'Yetkisiz.'; end if;$a$,
    $b$if not (has_perm('gruplar','add') or has_perm('gruplar','edit') or has_perm('gruplar','delete')) then raise exception 'Yetkisiz.'; end if;
  perform set_config('app.group_gen', '1', true);$b$);
  if patched = def then raise exception 'generate_group_tasks beklenen biçimde değil.'; end if;
  execute patched;

  foreach fn in array array['guard_task_update','guard_task_others'] loop
    def := pg_get_functiondef(format('public.%I()', fn)::regprocedure);
    patched := regexp_replace(def, '\mbegin\M', E'begin\n  if current_setting(''app.group_gen'', true) = ''1'' then return new; end if;', '');
    if patched = def then raise exception '% güncellenemedi.', fn; end if;
    execute patched;
  end loop;
end $do$;

-- Bilgilendirme: yönetici tümünü, diğerleri yalnızca kendi yazdığını değiştirir / arşivler
drop policy ann_insert on announcements;
drop policy ann_update on announcements;
create policy ann_insert on announcements for insert to authenticated
  with check (has_perm('bilgilendirmeler','add') and created_by = auth.uid());
create policy ann_update on announcements for update to authenticated
  using (my_role() = 'admin' or (created_by = auth.uid() and (has_perm('bilgilendirmeler','edit') or has_perm('bilgilendirmeler','delete'))))
  with check (my_role() = 'admin' or (created_by = auth.uid() and (has_perm('bilgilendirmeler','edit') or has_perm('bilgilendirmeler','delete'))));

create function guard_announcement() returns trigger language plpgsql security definer set search_path = public as $$
declare meta text[] := array['archived_at','archived_by','updated_at','updated_by'];
begin
  if auth.uid() is null then return new; end if;
  if (new.archived_at is null) <> (old.archived_at is null) and not has_perm('bilgilendirmeler','delete') then
    raise exception 'Arşivleme yetkiniz yok.';
  end if;
  if ((to_jsonb(new) - meta) is distinct from (to_jsonb(old) - meta) or new.updated_at is distinct from old.updated_at)
     and not has_perm('bilgilendirmeler','edit') then
    raise exception 'Bilgilendirmeyi değiştirme yetkiniz yok.';
  end if;
  return new;
end $$;
revoke execute on function guard_announcement() from public, anon, authenticated;
-- ad sırası: announcements_stamp'tan önce çalışır
create trigger announcements_guard before update on announcements for each row execute function guard_announcement();

create or replace function can_edit_announcement(aid uuid) returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select my_role() = 'admin' or (a.created_by = auth.uid() and (has_perm('bilgilendirmeler','add') or has_perm('bilgilendirmeler','edit')))
                   from announcements a where a.id = aid), false) $$;

drop policy bilgi_ek_insert on storage.objects;
drop policy bilgi_ek_delete on storage.objects;
create policy bilgi_ek_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'bilgilendirme-ekleri' and exists (select 1 from public.announcements a
    where a.id::text = split_part(objects.name, '/', 1) and public.can_edit_announcement(a.id)));
create policy bilgi_ek_delete on storage.objects for delete to authenticated
  using (bucket_id = 'bilgilendirme-ekleri' and exists (select 1 from public.announcements a
    where a.id::text = split_part(objects.name, '/', 1) and public.can_edit_announcement(a.id)));

commit;

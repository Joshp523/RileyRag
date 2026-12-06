-- The Riley Rag: editors can delete an issue (e.g. one posted with the wrong date).
-- Run once in Supabase (the Riley Rag project): SQL Editor > New query > paste > Run. Safe to re-run.

-- Removes the issue and everything attached to it (comments, reactions, reads, ...).
create or replace function rr_delete_issue(iid bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  if not is_editor() then raise exception 'Only editors can delete issues.'; end if;
  for r in
    select c.conrelid::regclass as t, a.attname as col
    from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.issues'::regclass
  loop
    execute format('delete from %s where %I = $1', r.t, r.col) using iid;
  end loop;
  delete from issues where id = iid;
end $$;
revoke all on function rr_delete_issue(bigint) from public, anon;
grant execute on function rr_delete_issue(bigint) to authenticated;

-- Let editors remove the issue's PDF and picture from storage too.
drop policy if exists "editor deletes files" on storage.objects;
create policy "editor deletes files" on storage.objects for delete to authenticated using (bucket_id = 'issues' and is_editor());

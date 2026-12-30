-- Disciline: what the app keeps in Supabase. Run it once in the SQL editor of the
-- project; running it again changes nothing and loses nothing.
--
-- Every account reaches its own rows and its own pictures only. That is enforced here,
-- by row-level security, and not in the app: the key the app carries is public.
-- What the app expects of this is in docs/sync-design.md.

-- Records ------------------------------------------------------------------------------

create table if not exists public.sync_records (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  -- The kind of record and its key within the kind.
  kind text not null check (length(kind) between 1 and 60),
  id text not null check (length(id) between 1 and 200),
  -- The app's version of the record. Only ever compared for equality here.
  version text not null check (length(version) between 1 and 100),
  -- The schema version of the app that wrote the body.
  schema integer not null,
  -- The record as the app wrote it, JSON as text; null once it is gone for good. Text,
  -- because PostgreSQL's own JSON refuses characters that a note may hold. To look into
  -- one: body::json ->> 'title'.
  body text,
  -- The place of the last change in the account's one order of changes.
  place bigint not null,
  primary key (user_id, kind, id)
);

create unique index if not exists sync_records_place on public.sync_records (user_id, place);

alter table public.sync_records enable row level security;

drop policy if exists "Own records: read" on public.sync_records;
create policy "Own records: read" on public.sync_records
  for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "Own records: add" on public.sync_records;
create policy "Own records: add" on public.sync_records
  for insert to authenticated with check (user_id = (select auth.uid()));

drop policy if exists "Own records: change" on public.sync_records;
create policy "Own records: change" on public.sync_records
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- No policy to delete: a removed record stays as a row without a body, or devices that
-- were away would never hear of it. Deleting the account deletes its rows.

revoke all on table public.sync_records from public, anon, authenticated;
grant select, insert, update on table public.sync_records to authenticated;

-- Takes in each of `changes` whose record is absent, still at `base`, or already at the
-- version sent. Returns the others as they are here.
--   changes: [{ kind, id, version, schema, body, base }], the body as text
create or replace function public.sync_push(changes json) returns json
language plpgsql volatile security invoker set search_path = ''
as $$
declare
  account uuid := auth.uid();
  change json;
  present public.sync_records%rowtype;
  next_place bigint;
  refused json[] := '{}';
begin
  if account is null then
    raise exception 'Not signed in' using errcode = '28000';
  end if;
  -- One push at a time for each account. A place then never shows before a lower one.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(account::text, 0));
  select coalesce(max(r.place), 0) into next_place
    from public.sync_records r where r.user_id = account;

  for change in select value from pg_catalog.json_array_elements(changes) loop
    select * into present from public.sync_records r
      where r.user_id = account and r.kind = change ->> 'kind' and r.id = change ->> 'id';
    if found and present.version = change ->> 'version' then
      continue;
    end if;
    if found and present.version is distinct from change ->> 'base' then
      refused := refused || pg_catalog.json_build_object(
        'kind', present.kind, 'id', present.id, 'version', present.version,
        'schema', present.schema, 'body', present.body);
      continue;
    end if;
    next_place := next_place + 1;
    insert into public.sync_records as r (user_id, kind, id, version, schema, body, place)
      values (
        account, change ->> 'kind', change ->> 'id', change ->> 'version',
        (change ->> 'schema')::integer,
        change ->> 'body',
        next_place)
      on conflict (user_id, kind, id) do update
        set version = excluded.version, schema = excluded.schema, body = excluded.body,
            place = excluded.place;
  end loop;
  return pg_catalog.array_to_json(refused);
end;
$$;

-- The records changed after the place `after`, in order: at most `max_rows`, and fewer
-- when they are large. At least one, if there is any.
create or replace function public.sync_pull(after bigint default 0, max_rows integer default 500)
returns json
language sql stable security invoker set search_path = ''
as $$
  with candidates as (
    select r.kind, r.id, r.version, r.schema, r.body, r.place,
           sum(coalesce(pg_catalog.octet_length(r.body), 0)) over (order by r.place) as bytes,
           row_number() over (order by r.place) as nr
    from (
      select * from public.sync_records s
      where s.user_id = (select auth.uid()) and s.place > after
      order by s.place
      limit least(greatest(max_rows, 1), 1000)
    ) r
  ), page as (
    select * from candidates where nr = 1 or bytes <= 4000000
  )
  select pg_catalog.json_build_object(
    'changes', coalesce((
      select pg_catalog.json_agg(pg_catalog.json_build_object(
        'kind', p.kind, 'id', p.id, 'version', p.version, 'schema', p.schema, 'body', p.body)
        order by p.place)
      from page p), '[]'::json),
    'cursor', coalesce((select max(p.place) from page p), after)::text,
    'has_more', exists (
      select 1 from public.sync_records s
      where s.user_id = (select auth.uid())
        and s.place > coalesce((select max(p.place) from page p), after)),
    'server_time', pg_catalog.now());
$$;

revoke all on function public.sync_push(json) from public, anon;
revoke all on function public.sync_pull(bigint, integer) from public, anon;
grant execute on function public.sync_push(json) to authenticated;
grant execute on function public.sync_pull(bigint, integer) to authenticated;

-- Pictures in notes --------------------------------------------------------------------
-- One private file for each picture, under the id of the account: <user id>/<picture id>.

insert into storage.buckets (id, name, public, file_size_limit)
values ('note-pictures', 'note-pictures', false, 26214400)
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit;

drop policy if exists "Own note pictures: read" on storage.objects;
create policy "Own note pictures: read" on storage.objects
  for select to authenticated
  using (bucket_id = 'note-pictures' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "Own note pictures: add" on storage.objects;
create policy "Own note pictures: add" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'note-pictures' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- A picture never changes, so there is no policy to update one. The app does not delete
-- any yet; this lets it do so later.
drop policy if exists "Own note pictures: remove" on storage.objects;
create policy "Own note pictures: remove" on storage.objects
  for delete to authenticated
  using (bucket_id = 'note-pictures' and (storage.foldername(name))[1] = (select auth.uid())::text);

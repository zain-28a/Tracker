-- Disciline: what the app keeps in Supabase. Run it once in the SQL editor of the
-- project; running it again changes nothing and loses nothing.
--
-- Every account reaches its own rows and its own pictures only. That is enforced here,
-- by row-level security, and not in the app: the key the app carries is public.
-- What the app expects of this is in docs/sync-design.md, and what it protects against in
-- docs/security.md.

-- What the API does not show: only `public` is reachable from outside.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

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

-- How much each account holds, so that no account can fill the project for the others. Far
-- above what a person writes in years.
create table if not exists private.sync_usage (
  user_id uuid primary key references auth.users (id) on delete cascade,
  records bigint not null,
  bytes bigint not null
);
alter table private.sync_usage enable row level security;
revoke all on table private.sync_usage from public, anon, authenticated;

-- Counts every write, whichever way it came in, and refuses one that goes over a limit
-- with 54000, which the API answers with 413. An account that is full can still shrink.
create or replace function private.count_sync_usage() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  max_record constant bigint := 16 * 1024 * 1024;
  max_records constant bigint := 200000;
  max_bytes constant bigint := 100 * 1024 * 1024;
  more_records bigint := 0;
  more_bytes bigint := coalesce(pg_catalog.octet_length(new.body), 0);
  used private.sync_usage%rowtype;
begin
  if more_bytes > max_record then
    raise exception 'The record is too large' using errcode = '54000';
  end if;
  if tg_op = 'INSERT' then
    more_records := 1;
  else
    more_bytes := more_bytes - coalesce(pg_catalog.octet_length(old.body), 0);
  end if;
  insert into private.sync_usage as u (user_id, records, bytes)
    values (new.user_id, more_records, more_bytes)
    on conflict (user_id) do update
      set records = u.records + excluded.records, bytes = u.bytes + excluded.bytes
    returning * into used;
  if (more_records > 0 and used.records > max_records)
      or (more_bytes > 0 and used.bytes > max_bytes) then
    raise exception 'The account is full' using errcode = '54000';
  end if;
  return null;
end;
$$;
revoke all on function private.count_sync_usage() from public, anon, authenticated;

-- In one step, so that no write slips in between: the trigger, and the records from before.
do $$ begin
  lock table public.sync_records in share row exclusive mode;
  drop trigger if exists count_usage on public.sync_records;
  create trigger count_usage after insert or update on public.sync_records
    for each row execute function private.count_sync_usage();
  delete from private.sync_usage;
  insert into private.sync_usage (user_id, records, bytes)
    select r.user_id, count(*), coalesce(sum(pg_catalog.octet_length(r.body)), 0)
    from public.sync_records r group by r.user_id;
end $$;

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
  -- The app sends 200 at a time.
  if pg_catalog.json_array_length(changes) > 1000 then
    raise exception 'Too many changes at once' using errcode = '54000';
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

-- The app sends them all as plain bytes, so nothing here is ever served as a page.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('note-pictures', 'note-pictures', false, 26214400, array['application/octet-stream'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Own note pictures: read" on storage.objects;
create policy "Own note pictures: read" on storage.objects
  for select to authenticated
  using (bucket_id = 'note-pictures' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Whether the account still exists: the token of a deleted one is good for up to an hour.
create or replace function private.account_exists() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from auth.users u where u.id = (select auth.uid())) $$;
revoke all on function private.account_exists() from public, anon;
grant execute on function private.account_exists() to authenticated;

-- Whether the account may add the file `name`: in its own folder, under a plain id, and
-- within 5000 pictures and 500 MB. It counts with the rights of the account, which sees its
-- own pictures only.
create or replace function private.may_add_picture(name text) returns boolean
language sql stable security invoker set search_path = ''
as $$
  select name ~ ('^' || (select auth.uid())::text || '/[A-Za-z0-9_-]{1,80}$')
    and private.account_exists()
    and (
      select count(*) < 5000
        and coalesce(sum((o.metadata ->> 'size')::bigint), 0) < 500 * 1024 * 1024
      from storage.objects o where o.bucket_id = 'note-pictures')
$$;
revoke all on function private.may_add_picture(text) from public, anon;
grant execute on function private.may_add_picture(text) to authenticated;

drop policy if exists "Own note pictures: add" on storage.objects;
create policy "Own note pictures: add" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'note-pictures' and private.may_add_picture(name));

-- A picture never changes, so there is no policy to update one. The app deletes them only
-- along with the account.
drop policy if exists "Own note pictures: remove" on storage.objects;
create policy "Own note pictures: remove" on storage.objects
  for delete to authenticated
  using (bucket_id = 'note-pictures' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Deleting the account -----------------------------------------------------------------
-- The app asks for the password, signs in with it anew, deletes the pictures over the
-- Storage API (deleting their rows here would leave the files behind), and then calls this.

-- Needs the rights of the owner, because it reaches into `auth`. It takes no argument: an
-- account can only ever delete itself, and only from a session signed in to just now.
create or replace function private.delete_account() returns void
language plpgsql volatile security definer set search_path = ''
as $$
declare
  account uuid := auth.uid();
begin
  if account is null then
    raise exception 'Not signed in' using errcode = '28000';
  end if;
  if not exists (
    select 1 from auth.sessions s
    where s.id = nullif(auth.jwt() ->> 'session_id', '')::uuid
      and s.user_id = account
      and s.created_at > pg_catalog.now() - interval '10 minutes'
  ) then
    raise exception 'Sign in again first' using errcode = '28000';
  end if;
  -- The records, sessions and identities go with it.
  delete from auth.users u where u.id = account;
end;
$$;
revoke all on function private.delete_account() from public, anon;
grant execute on function private.delete_account() to authenticated;

create or replace function public.delete_account() returns void
language plpgsql volatile security invoker set search_path = ''
as $$
begin
  if exists (select 1 from storage.objects o where o.bucket_id = 'note-pictures') then
    raise exception 'The pictures have to be deleted first' using errcode = '55000';
  end if;
  perform private.delete_account();
end;
$$;
revoke all on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;

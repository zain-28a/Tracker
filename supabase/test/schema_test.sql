-- Checks schema.sql: what a push takes and refuses, and that accounts are apart.
\set ON_ERROR_STOP on

create schema checks;
create function checks.throws(statement text, code text) returns void language plpgsql as $$
begin
  execute statement;
  raise exception 'Not refused: %', statement;
exception when others then
  if sqlstate <> code then raise; end if;
end $$;
grant usage on schema checks to public;

set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$
declare
  answer json;
  odd constant text := '{"id":"n","title":"\u0000 \ud83d alone","w":1.0}';
begin
  assert (public.sync_pull() ->> 'cursor') = '0';
  answer := public.sync_push(json_build_array(
    json_build_object('kind', 'trackers', 'id', 't', 'version', 'v1', 'schema', 4,
                      'body', '{"id":"t"}', 'base', null),
    json_build_object('kind', 'notes', 'id', 'n', 'version', 'v1', 'schema', 4,
                      'body', odd, 'base', null)));
  assert json_array_length(answer) = 0, answer;
  answer := public.sync_pull();
  assert (answer ->> 'cursor') = '2' and not (answer ->> 'has_more')::boolean, answer;
  assert (answer -> 'changes' -> 0 ->> 'kind') = 'trackers', answer;
  assert (answer -> 'changes' -> 1 ->> 'body') = odd, answer;
  assert (answer ->> 'server_time') is not null;

  -- The same again is taken, and moves nothing.
  answer := public.sync_push('[{"kind":"trackers","id":"t","version":"v1","schema":4,"body":"{}","base":null}]');
  assert json_array_length(answer) = 0, answer;
  assert json_array_length(public.sync_pull(2) -> 'changes') = 0;

  -- Made on another version than the one here: refused, and told.
  answer := public.sync_push('[{"kind":"trackers","id":"t","version":"v3","schema":4,"body":"{}","base":"v0"}]');
  assert (answer -> 0 ->> 'version') = 'v1' and (answer -> 0 ->> 'body') = '{"id":"t"}', answer;
  answer := public.sync_push('[{"kind":"trackers","id":"t","version":"v3","schema":4,"body":"{}","base":null}]');
  assert json_array_length(answer) = 1, answer;

  -- Made on the one here: taken. A record that is gone keeps its row.
  answer := public.sync_push('[{"kind":"trackers","id":"t","version":"v2","schema":5,"body":null,"base":"v1"}]');
  assert json_array_length(answer) = 0, answer;
  answer := public.sync_pull(2);
  assert json_array_length(answer -> 'changes') = 1 and (answer ->> 'cursor') = '3', answer;
  assert json_typeof(answer -> 'changes' -> 0 -> 'body') = 'null', answer;

  -- Pages.
  answer := public.sync_pull(0, 1);
  assert (answer ->> 'has_more')::boolean and (answer ->> 'cursor') = '2', answer;
  perform public.sync_push(json_build_array(
    json_build_object('kind', 'notes', 'id', 'big1', 'version', 'v', 'schema', 4,
                      'body', repeat('x', 3000000)),
    json_build_object('kind', 'notes', 'id', 'big2', 'version', 'v', 'schema', 4,
                      'body', repeat('x', 3000000))));
  answer := public.sync_pull(3);
  assert json_array_length(answer -> 'changes') = 1 and (answer ->> 'has_more')::boolean;
  answer := public.sync_pull(4);
  assert json_array_length(answer -> 'changes') = 1 and not (answer ->> 'has_more')::boolean;
end $$;
insert into storage.objects values ('note-pictures', '00000000-0000-0000-0000-00000000000a/p');

-- Another account sees nothing of it, and cannot write into it.
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$
declare moved integer;
begin
  assert (select count(*) from public.sync_records) = 0;
  assert json_array_length(public.sync_pull() -> 'changes') = 0;
  update public.sync_records set version = 'x';
  get diagnostics moved = row_count;
  assert moved = 0;
  assert (select count(*) from storage.objects) = 0;
  delete from storage.objects;
  get diagnostics moved = row_count;
  assert moved = 0;
  -- The same key in another account is another record.
  assert json_array_length(public.sync_push(
    '[{"kind":"trackers","id":"t","version":"b1","schema":4,"body":"{}","base":null}]')) = 0;
end $$;
select checks.throws($$insert into public.sync_records (user_id, kind, id, version, schema, place)
  values ('00000000-0000-0000-0000-00000000000a', 'k', 'i', 'v', 4, 99)$$, '42501');
select checks.throws($$insert into storage.objects
  values ('note-pictures', '00000000-0000-0000-0000-00000000000a/q')$$, '42501');
select checks.throws($$insert into storage.objects values ('note-pictures', 'q')$$, '42501');
select checks.throws($$delete from public.sync_records$$, '42501');
select checks.throws($$update public.sync_records
  set user_id = '00000000-0000-0000-0000-00000000000a'$$, '42501');

-- Nobody signed in: nothing at all.
set request.jwt.claim.sub = '';
select checks.throws($$select public.sync_push('[]')$$, '28000');
set role anon;
select checks.throws($$select * from public.sync_records$$, '42501');
select checks.throws($$select public.sync_push('[]')$$, '42501');
select checks.throws($$select public.sync_pull()$$, '42501');

reset role;
do $$ begin
  assert (select count(*) from public.sync_records where version = 'v2') = 1;
  delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
  assert (select count(*) from public.sync_records) = 1, 'the rows go with the account';
end $$;
\echo schema.sql: all checks passed

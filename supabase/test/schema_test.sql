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
select checks.throws($$insert into storage.objects
  values ('note-pictures', '00000000-0000-0000-0000-00000000000b/x/y')$$, '42501');
select checks.throws($$delete from public.sync_records$$, '42501');
select checks.throws($$select * from private.sync_usage$$, '42501');
select checks.throws($$select * from auth.users$$, '42501');
select checks.throws($$update public.sync_records
  set user_id = '00000000-0000-0000-0000-00000000000a'$$, '42501');

-- Nobody signed in: nothing at all.
set request.jwt.claim.sub = '';
select checks.throws($$select public.sync_push('[]')$$, '28000');
set role anon;
select checks.throws($$select * from public.sync_records$$, '42501');
select checks.throws($$select public.sync_push('[]')$$, '42501');
select checks.throws($$select public.sync_pull()$$, '42501');
select checks.throws($$select public.delete_account()$$, '42501');
select checks.throws($$select private.delete_account()$$, '42501');

-- Limits. The count is right after all of the above, on every way to write.
reset role;
create function checks.is_counted() returns boolean language sql as $$
  select not exists (
    select user_id, count(*), coalesce(sum(octet_length(body)), 0) from public.sync_records group by 1
    except select user_id, records, bytes from private.sync_usage)
$$;
do $$ begin assert checks.is_counted(); end $$;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select checks.throws($$select public.sync_push(json_build_array(json_build_object('kind', 'k',
  'id', 'i', 'version', 'v', 'schema', 4, 'body', repeat('x', 17000000))))$$, '54000');
select checks.throws($$select public.sync_push((select json_agg(1) from generate_series(1, 1001)))$$, '54000');
insert into public.sync_records (kind, id, version, schema, body, place) values ('k', 'd', 'v', 4, 'abc', 90);
update public.sync_records set body = 'abcdef' where id = 'd';
reset role;
do $$ begin assert checks.is_counted(); end $$;
update private.sync_usage set bytes = 104857600 where user_id = '00000000-0000-0000-0000-00000000000b';
set role authenticated;
select checks.throws($$select public.sync_push(
  '[{"kind":"k","id":"i","version":"v","schema":4,"body":"{}"}]')$$, '54000');
select checks.throws($$insert into public.sync_records (kind, id, version, schema, body, place)
  values ('k', 'i', 'v', 4, '{}', 91)$$, '54000');
-- What makes it smaller is still taken.
do $$ begin
  assert json_array_length(public.sync_push(
    '[{"kind":"k","id":"d","version":"w","schema":4,"body":null,"base":"v"}]')) = 0;
end $$;
insert into storage.objects values
  ('note-pictures', '00000000-0000-0000-0000-00000000000b/p', '{"size": 524288000}');
select checks.throws($$insert into storage.objects
  values ('note-pictures', '00000000-0000-0000-0000-00000000000b/q')$$, '42501');
delete from storage.objects;

-- Deleting an account: signed in just now, its pictures gone, and never another one.
reset role;
insert into auth.users values ('00000000-0000-0000-0000-00000000000c');
insert into auth.sessions values
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000000c', now() - interval '1 day'),
  ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-00000000000c', now()),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000000b', now());
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
insert into storage.objects values ('note-pictures', '00000000-0000-0000-0000-00000000000c/p');
select public.sync_push('[{"kind":"k","id":"i","version":"v","schema":4,"body":"{}"}]');
set request.jwt.claim.session_id = '00000000-0000-0000-0000-0000000000c2';
select checks.throws($$select public.delete_account()$$, '55000');
delete from storage.objects;
set request.jwt.claim.session_id = '';
select checks.throws($$select public.delete_account()$$, '28000');
set request.jwt.claim.session_id = '00000000-0000-0000-0000-0000000000c1';
select checks.throws($$select public.delete_account()$$, '28000');
set request.jwt.claim.session_id = '00000000-0000-0000-0000-0000000000b1';
select checks.throws($$select public.delete_account()$$, '28000');
set request.jwt.claim.session_id = '00000000-0000-0000-0000-0000000000c2';
select public.delete_account();
-- Its token goes on for a while, and can leave nothing behind.
select checks.throws($$insert into storage.objects
  values ('note-pictures', '00000000-0000-0000-0000-00000000000c/p')$$, '42501');
select checks.throws($$select public.sync_push(
  '[{"kind":"k","id":"i","version":"v","schema":4,"body":"{}"}]')$$, '23503');

reset role;
do $$ begin
  assert not exists (select 1 from auth.users where id = '00000000-0000-0000-0000-00000000000c');
  assert not exists (select 1 from auth.sessions where user_id = '00000000-0000-0000-0000-00000000000c');
  assert not exists (select 1 from public.sync_records where user_id = '00000000-0000-0000-0000-00000000000c');
  assert exists (select 1 from auth.users where id = '00000000-0000-0000-0000-00000000000b');
end $$;
delete from public.sync_records where kind = 'k';
delete from private.sync_usage;
do $$ begin
  assert (select count(*) from public.sync_records where version = 'v2') = 1;
  delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
  assert (select count(*) from public.sync_records) = 1, 'the rows go with the account';
end $$;
\echo schema.sql: all checks passed

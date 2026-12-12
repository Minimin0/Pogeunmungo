begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

insert into auth.users (id, email) values
  ('11111111-1111-4111-8111-111111111111', 'h-a@example.invalid'),
  ('22222222-2222-4222-8222-222222222222', 'h-b@example.invalid');
insert into auth.sessions (id, user_id) values
  ('aaaaaaaa-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111'),
  ('bbbbbbbb-0000-4000-8000-000000000002', '22222222-2222-4222-8222-222222222222');

-- Fictional fixture books (no real catalog content).
insert into public.books (id, title, author, reading_burden, summary, recommendation_reasons,
                          review_status, is_active, catalog_version, withdrawn_at, withdrawn_reason) values
  ('b0000000-0000-4000-8000-000000000001', 'fixture reviewed', 'fixture', 'light', 's', '{"default":"r"}', 'reviewed', true, 'v1', null, null),
  ('b0000000-0000-4000-8000-000000000002', 'fixture draft', 'fixture', 'light', 's', '{"default":"r"}', 'draft', true, 'v1', null, null),
  ('b0000000-0000-4000-8000-000000000003', 'fixture inactive', 'fixture', 'light', 's', '{"default":"r"}', 'reviewed', false, 'v1', null, null),
  ('b0000000-0000-4000-8000-000000000004', 'fixture withdrawn', 'fixture', 'light', 's', '{"default":"r"}', 'reviewed', true, 'v1', now(), 'rights'),
  ('b0000000-0000-4000-8000-000000000005', 'fixture second', 'fixture', 'light', 's', '{"default":"r"}', 'reviewed', true, 'v1', null, null);

select has_table('public', 'recommendation_history', 'recommendation_history exists');
select ok((select relrowsecurity from pg_class where oid = 'public.recommendation_history'::regclass),
  'RLS is on');
select ok(not has_table_privilege('anon', 'public.recommendation_history', 'SELECT'), 'anon cannot read history');
select ok(not has_table_privilege('authenticated', 'public.recommendation_history', 'UPDATE')
  and has_column_privilege('authenticated', 'public.recommendation_history', 'response', 'UPDATE')
  and not has_column_privilege('authenticated', 'public.recommendation_history', 'book_id', 'UPDATE'),
  'only response is updatable');

set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","session_id":"aaaaaaaa-0000-4000-8000-000000000001"}';

select lives_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000001', 'v1', 'c0000000-0000-4000-8000-000000000001')$$,
  'A records an offer of a reviewed book');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000001', 'v1', 'c0000000-0000-4000-8000-000000000001')$$,
  '23505', null, 'a retried request id does not create a second row');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-000000000001')$$,
  '23505', null, 'reusing a request id for a different book is rejected');
select is((select book_id::text from public.recommendation_history
  where request_id = 'c0000000-0000-4000-8000-000000000001'), 'b0000000-0000-4000-8000-000000000001',
  'the original offer is unchanged by a conflicting reuse');
select is((select count(*)::int from public.recommendation_history
  where request_id = 'c0000000-0000-4000-8000-000000000001'), 1, 'a retry leaves exactly one row');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000002', 'v1', 'c0000000-0000-4000-8000-000000000002')$$,
  '23514', null, 'draft book rejected');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000003', 'v1', 'c0000000-0000-4000-8000-000000000003')$$,
  '23514', null, 'inactive book is not newly offered');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000004', 'v1', 'c0000000-0000-4000-8000-000000000004')$$,
  '23514', null, 'withdrawn book rejected');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'old', 'c0000000-0000-4000-8000-000000000005')$$,
  '23514', null, 'stale catalog version rejected');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-0000000000ff', 'v1', 'c0000000-0000-4000-8000-000000000006')$$,
  '23514', null, 'unknown book rejected');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('22222222-2222-4222-8222-222222222222', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-000000000007')$$,
  '42501', null, 'A cannot write into B history');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id, response) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-000000000008', 'accepted')$$,
  '42501', null, 'client cannot insert an answered offer');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id, recommended_at) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-000000000009', now())$$,
  '42501', null, 'client cannot choose recommended_at');

-- Answer once; nothing else may change.
select lives_ok($$update public.recommendation_history set response = 'declined'
  where request_id = 'c0000000-0000-4000-8000-000000000001'$$, 'A answers the offer once');
select throws_ok($$update public.recommendation_history set response = 'accepted'
  where request_id = 'c0000000-0000-4000-8000-000000000001'$$, '23514', null, 'a second answer is rejected');
select throws_ok($$update public.recommendation_history set book_id = 'b0000000-0000-4000-8000-000000000005'
  where request_id = 'c0000000-0000-4000-8000-000000000001'$$, '42501', null, 'book_id cannot be changed');
select throws_ok($$update public.recommendation_history set response = 'maybe'
  where request_id = 'c0000000-0000-4000-8000-000000000001'$$, '23514', null, 'unknown response rejected');

-- B cannot see or touch A's history.
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","session_id":"bbbbbbbb-0000-4000-8000-000000000002"}';
select is((select count(*)::int from public.recommendation_history), 0, 'B cannot read A history');
delete from public.recommendation_history
  where user_id = '11111111-1111-4111-8111-111111111111'
    and request_id = 'c0000000-0000-4000-8000-000000000001';
reset role;
select is((select count(*)::int from public.recommendation_history
  where user_id = '11111111-1111-4111-8111-111111111111'
    and request_id = 'c0000000-0000-4000-8000-000000000001'), 1, 'B cannot delete A history');

-- A can delete their own history.
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","session_id":"aaaaaaaa-0000-4000-8000-000000000001"}';
delete from public.recommendation_history
  where user_id = '11111111-1111-4111-8111-111111111111'
    and request_id = 'c0000000-0000-4000-8000-000000000001';
reset role;
select is((select count(*)::int from public.recommendation_history
  where user_id = '11111111-1111-4111-8111-111111111111'
    and request_id = 'c0000000-0000-4000-8000-000000000001'), 0, 'A deletes their own history');

-- Signed out: a still-valid JWT with a deleted session reads and writes nothing.
reset role;
delete from auth.sessions where id = 'aaaaaaaa-0000-4000-8000-000000000001';
set local role authenticated;
select is((select count(*)::int from public.recommendation_history), 0, 'ended session reads nothing');
select throws_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-00000000000a')$$,
  '42501', null, 'ended session cannot record an offer');

-- A book with history cannot be physically deleted (RESTRICT).
reset role;
insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('22222222-2222-4222-8222-222222222222', 'b0000000-0000-4000-8000-000000000005', 'v1', 'c0000000-0000-4000-8000-00000000000b');
select throws_ok($$delete from public.books where id = 'b0000000-0000-4000-8000-000000000005'$$,
  '23503', null, 'offered book cannot be hard deleted');

-- The same request id is only unique per user, so another user may reuse the value.
set local role authenticated;
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","session_id":"bbbbbbbb-0000-4000-8000-000000000002"}';
select lives_ok($$insert into public.recommendation_history (user_id, book_id, catalog_version, request_id) values
  ('22222222-2222-4222-8222-222222222222', 'b0000000-0000-4000-8000-000000000001', 'v1', 'c0000000-0000-4000-8000-000000000001')$$,
  'request id uniqueness is scoped to the user');

select * from finish();
rollback;

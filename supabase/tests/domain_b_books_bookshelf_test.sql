begin;
create extension if not exists pgtap with schema extensions;
select plan(26);

insert into auth.users (id, email) values
  ('11111111-1111-4111-8111-111111111111', 'b-a@example.invalid'),
  ('22222222-2222-4222-8222-222222222222', 'b-b@example.invalid');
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

select has_table('public', 'books', 'books exists');
select has_table('public', 'bookshelf_items', 'bookshelf_items exists');
select is((select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relname in ('books', 'bookshelf_items') and c.relrowsecurity), 2,
  'RLS on both Domain B tables');
select ok(not has_table_privilege('anon', 'public.bookshelf_items', 'SELECT'), 'anon cannot read shelves');
select ok(has_table_privilege('anon', 'public.books', 'SELECT'), 'anon can read books');
select ok(not has_table_privilege('anon', 'public.books', 'INSERT'), 'anon cannot write books');
select ok(not has_table_privilege('authenticated', 'public.books', 'INSERT')
  and not has_table_privilege('authenticated', 'public.books', 'UPDATE')
  and not has_table_privilege('authenticated', 'public.books', 'DELETE'), 'users cannot write books');
select ok(not has_table_privilege('authenticated', 'public.bookshelf_items', 'UPDATE'), 'shelf rows are immutable');

-- Guest: only reviewed, active, not withdrawn books.
set local role anon;
-- 검수 도서 시드(supabase/seed.sql)가 함께 들어 있어도 결과가 바뀌지 않도록,
-- 이 테스트가 만든 fixture(b0000000-... 접두)만 세어 공개 조건을 검증한다.
select is((select count(*)::int from public.books where title like 'fixture %'), 2,
  'guest sees only the two public fixture books');
select is((select array_agg(title order by title) from public.books where title like 'fixture %'),
  array['fixture reviewed', 'fixture second'], 'guest sees exactly the reviewed active fixtures');
select is((select count(*)::int from public.books where review_status <> 'reviewed'), 0, 'guest never sees drafts');

set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","session_id":"aaaaaaaa-0000-4000-8000-000000000001"}';
select lives_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000001', 'v1')$$, 'A saves a reviewed book');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000002', 'v1')$$,
  '23514', null, 'draft book rejected');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000003', 'v1')$$,
  '23514', null, 'inactive book cannot be newly saved');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000004', 'v1')$$,
  '23514', null, 'withdrawn book rejected');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'old')$$,
  '23514', null, 'stale catalog version rejected');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-0000000000ff', 'v1')$$,
  '23514', null, 'unknown book rejected');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('22222222-2222-4222-8222-222222222222', 'b0000000-0000-4000-8000-000000000005', 'v1')$$,
  '42501', null, 'A cannot save into B shelf');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version, saved_at) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1', now())$$,
  '42501', null, 'client cannot choose saved_at');

-- B cannot see A's shelf or A's retired book.
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","session_id":"bbbbbbbb-0000-4000-8000-000000000002"}';
select is((select count(*)::int from public.bookshelf_items), 0, 'B cannot read A shelf');

-- Retire A's book as the table owner: A still sees it, B and guests do not.
reset role;
update public.books set is_active = false where id = 'b0000000-0000-4000-8000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","session_id":"aaaaaaaa-0000-4000-8000-000000000001"}';
select is((select count(*)::int from public.books where id = 'b0000000-0000-4000-8000-000000000001'), 1,
  'A still sees a retired book on the shelf');
set local request.jwt.claims = '{"sub":"22222222-2222-4222-8222-222222222222","session_id":"bbbbbbbb-0000-4000-8000-000000000002"}';
select is((select count(*)::int from public.books where id = 'b0000000-0000-4000-8000-000000000001'), 0,
  'B does not see the retired book');

-- Withdrawal hides the book even from the person who saved it.
reset role;
update public.books set withdrawn_at = now(), withdrawn_reason = 'safety'
  where id = 'b0000000-0000-4000-8000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub":"11111111-1111-4111-8111-111111111111","session_id":"aaaaaaaa-0000-4000-8000-000000000001"}';
select is((select count(*)::int from public.books where id = 'b0000000-0000-4000-8000-000000000001'), 0,
  'withdrawn book is hidden from its saver');

-- Signed out: a still-valid JWT with a deleted session reads nothing.
reset role;
delete from auth.sessions where id = 'aaaaaaaa-0000-4000-8000-000000000001';
set local role authenticated;
select is((select count(*)::int from public.bookshelf_items), 0, 'ended session reads no shelf rows');
select throws_ok($$insert into public.bookshelf_items (user_id, book_id, catalog_version) values
  ('11111111-1111-4111-8111-111111111111', 'b0000000-0000-4000-8000-000000000005', 'v1')$$,
  '42501', null, 'ended session cannot save');

-- A book that is on a shelf cannot be physically deleted.
reset role;
select throws_ok($$delete from public.books where id = 'b0000000-0000-4000-8000-000000000001'$$,
  '23503', null, 'shelved book cannot be hard deleted');

select * from finish();
rollback;

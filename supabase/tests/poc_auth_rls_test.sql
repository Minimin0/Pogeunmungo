begin;
create extension if not exists pgtap with schema extensions;
select plan(18);
insert into auth.users (id,email) values
  ('11111111-1111-4111-8111-111111111111','poc-a@example.invalid'),
  ('22222222-2222-4222-8222-222222222222','poc-b@example.invalid');

select is((select count(*)::int from pg_class c join pg_namespace n on n.oid=c.relnamespace
  where n.nspname='public' and c.relname like 'poc_%' and c.relrowsecurity),5,
  'all POC tables have RLS');
select is((select count(*)::int from information_schema.role_table_grants
  where grantee='anon' and table_schema='public' and table_name like 'poc_%'),0,
  'anon has no POC grants');

set local role authenticated;
set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
select throws_ok($$insert into public.poc_conversations(id,user_id) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111')$$,
  '42501',null,'conversation requires consent');
select lives_ok($$insert into public.poc_consent(user_id,save_conversations) values
  ('11111111-1111-4111-8111-111111111111',true)$$,'A grants consent');
select lives_ok($$insert into public.poc_conversations(id,user_id) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111')$$,
  'A creates conversation');
select lives_ok($$insert into public.poc_messages(id,conversation_id,user_id,body) values
  ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
   '11111111-1111-4111-8111-111111111111','fictional fixture')$$,'A creates message');
select lives_ok($$insert into public.poc_recommendations(user_id,book_id) values
  ('11111111-1111-4111-8111-111111111111','fixture-book-a')$$,'A records recommendation');
select lives_ok($$insert into public.poc_bookshelf(user_id,book_id) values
  ('11111111-1111-4111-8111-111111111111','fixture-book-a')$$,'A records bookshelf item');

set local request.jwt.claim.sub='22222222-2222-4222-8222-222222222222';
select is((select count(*)::int from public.poc_conversations),0,'B cannot read A conversation');
select is((select count(*)::int from public.poc_messages),0,'B cannot read A message');
select is((select count(*)::int from public.poc_recommendations),0,'B cannot read A recommendation');
select is((select count(*)::int from public.poc_bookshelf),0,'B cannot read A bookshelf');
select throws_ok($$insert into public.poc_consent(user_id,save_conversations) values
  ('11111111-1111-4111-8111-111111111111',true)$$,'42501',null,'B cannot forge A ID');
select lives_ok($$insert into public.poc_consent(user_id,save_conversations) values
  ('22222222-2222-4222-8222-222222222222',true)$$,'B grants own consent');
select throws_ok($$insert into public.poc_messages(conversation_id,user_id,body) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','22222222-2222-4222-8222-222222222222','forged')$$,
  '23503',null,'B cannot attach to A conversation');

set local request.jwt.claim.sub='11111111-1111-4111-8111-111111111111';
update public.poc_consent set save_conversations=false
  where user_id='11111111-1111-4111-8111-111111111111';
select throws_ok($$insert into public.poc_messages(conversation_id,user_id,body) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111','after revoke')$$,
  '42501',null,'new message blocked after consent revoke');
select throws_ok($$update public.poc_messages set body='after revoke'
  where id='cccccccc-cccc-4ccc-8ccc-cccccccccccc'$$,
  '42501',null,'message replacement blocked after consent revoke');
delete from public.poc_conversations where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
select is((select count(*)::int from public.poc_messages),0,'conversation delete cascades');
select * from finish();
rollback;

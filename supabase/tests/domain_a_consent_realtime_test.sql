begin;
create extension if not exists pgtap with schema extensions;
select plan(2);

select is(
  (select count(*)::int from pg_publication_tables
   where pubname = 'supabase_realtime' and schemaname = 'public'
     and tablename = 'user_preferences'),
  1, 'preferences publish consent changes');
select is(
  (select count(*)::int from pg_publication_tables
   where pubname = 'supabase_realtime' and schemaname = 'public'
     and tablename in ('conversations', 'conversation_messages')),
  0, 'plaintext tables never publish realtime changes');

select * from finish();
rollback;

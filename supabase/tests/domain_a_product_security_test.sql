begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

select has_table('public', 'user_preferences', 'preferences exists');
select has_table('public', 'conversations', 'conversations exists');
select has_table('public', 'conversation_messages', 'messages exist');
select is((select count(*)::int from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relname in
    ('user_preferences', 'conversations', 'conversation_messages') and c.relrowsecurity), 3,
  'RLS on every Domain A personal table');
select is((select count(*)::int from pg_policies where schemaname = 'public' and tablename in
  ('user_preferences', 'conversations', 'conversation_messages')), 6,
  'only the six intended owner policies');
select ok(not has_table_privilege('anon', 'public.user_preferences', 'SELECT'), 'anon cannot read preferences');
select ok(not has_table_privilege('anon', 'public.conversations', 'SELECT'), 'anon cannot read conversations');
select ok(not has_table_privilege('anon', 'public.conversation_messages', 'SELECT'), 'anon cannot read messages');
select ok(not has_table_privilege('authenticated', 'public.conversations', 'INSERT'),
  'direct conversation insert prohibited');
select ok(not has_table_privilege('authenticated', 'public.conversation_messages', 'INSERT'),
  'direct message insert prohibited');
select ok(not has_function_privilege('anon', 'public.save_conversation(uuid,jsonb)', 'EXECUTE'),
  'anon cannot call save RPC');
select ok(has_function_privilege('authenticated', 'public.save_conversation(uuid,jsonb)', 'EXECUTE'),
  'authenticated can call guarded save RPC');
select is((select column_default from information_schema.columns
  where table_schema = 'public' and table_name = 'user_preferences'
    and column_name = 'save_conversations'), 'false', 'consent defaults false');
select ok(to_regclass('public.recommendation_history') is not null
  and (select relrowsecurity from pg_class where oid = 'public.recommendation_history'::regclass),
  'recommendation history exists with RLS (Domain B migration)');
select ok((select count(*) from pg_constraint where conrelid = 'public.conversation_messages'::regclass
  and contype = 'f' and confdeltype = 'c') = 1, 'message parent deletes cascade');

select * from finish();
rollback;

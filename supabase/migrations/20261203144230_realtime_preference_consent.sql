-- Only preferences metadata is published; conversation content is not.
alter publication supabase_realtime add table public.user_preferences;

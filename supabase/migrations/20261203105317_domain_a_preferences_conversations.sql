-- Domain A product tables. Recommendation history waits for the reviewed books migration.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

-- A signed JWT is still usable after sign-out unless its session is checked.
create function private.active_session() returns boolean
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_session text := auth.jwt() ->> 'session_id';
begin
  if v_session is null or v_session !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return false;
  end if;
  return exists (
    select 1 from auth.sessions s
    where s.id = v_session::uuid and s.user_id = auth.uid()
      and (s.not_after is null or s.not_after > now())
  );
end;
$$;
revoke all on function private.active_session() from public, anon;
grant execute on function private.active_session() to authenticated;

create table public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  music_volume real not null default 0.4 check (music_volume >= 0 and music_volume <= 1),
  nature_volume real not null default 0.4 check (nature_volume >= 0 and nature_volume <= 1),
  sfx_volume real not null default 0.4 check (sfx_volume >= 0 and sfx_volume <= 1),
  voice_sfx_enabled boolean not null default true,
  save_conversations boolean not null default false,
  updated_at timestamptz not null default now()
);

create function private.stamp_preferences() returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
create trigger stamp_preferences before update on public.user_preferences
for each row execute function private.stamp_preferences();

create table public.conversations (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  saved_at timestamptz not null default now(),
  unique (id, user_id)
);
create index conversations_owner_saved_at on public.conversations (user_id, saved_at desc);

create table public.conversation_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null,
  user_id uuid not null,
  sequence_no integer not null check (sequence_no > 0),
  role text not null check (role in ('user', 'librarian')),
  content text not null check (char_length(btrim(content)) between 1 and 2000),
  created_at timestamptz not null default now(),
  unique (conversation_id, sequence_no),
  foreign key (conversation_id, user_id)
    references public.conversations (id, user_id) on delete cascade
);

alter table public.user_preferences enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_messages enable row level security;

revoke all on public.user_preferences, public.conversations, public.conversation_messages
  from public, anon, authenticated;
grant select, insert on public.user_preferences to authenticated;
grant update (music_volume, nature_volume, sfx_volume, voice_sfx_enabled, save_conversations)
  on public.user_preferences to authenticated;
grant select, delete on public.conversations to authenticated;
grant select on public.conversation_messages to authenticated;

create policy preferences_read on public.user_preferences for select to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));
create policy preferences_insert on public.user_preferences for insert to authenticated
  with check (user_id = (select auth.uid()) and save_conversations = false
    and (select private.active_session()));
create policy preferences_update on public.user_preferences for update to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()))
  with check (user_id = (select auth.uid()) and (select private.active_session()));
create policy conversations_read on public.conversations for select to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));
create policy conversations_delete on public.conversations for delete to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));
create policy messages_read on public.conversation_messages for select to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));

-- The only write path for a conversation: consent row lock and complete message
-- batch share one transaction. The public API has no direct INSERT grant.
create function public.save_conversation(p_request_id uuid, p_messages jsonb)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_consent boolean;
  v_item jsonb;
  v_number integer := 0;
begin
  if v_user is null or not private.active_session() then
    raise exception 'unauthenticated' using errcode = '42501';
  end if;
  if p_request_id is null or jsonb_typeof(p_messages) is distinct from 'array' then
    raise exception 'invalid request' using errcode = '22023';
  end if;
  if jsonb_array_length(p_messages) not between 1 and 50 then
    raise exception 'invalid request' using errcode = '22023';
  end if;

  select save_conversations into v_consent from public.user_preferences
    where user_id = v_user for update;
  if v_consent is distinct from true then
    raise exception 'consent required' using errcode = '42501';
  end if;

  -- Repeated request IDs return the original record without inserting messages.
  if exists (select 1 from public.conversations where id = p_request_id and user_id = v_user) then
    return p_request_id;
  end if;

  for v_item in select value from jsonb_array_elements(p_messages) loop
    if jsonb_typeof(v_item) is distinct from 'object'
       or v_item ->> 'role' not in ('user', 'librarian')
       or char_length(btrim(coalesce(v_item ->> 'content', ''))) not between 1 and 2000 then
      raise exception 'invalid message' using errcode = '22023';
    end if;
  end loop;

  insert into public.conversations (id, user_id) values (p_request_id, v_user);
  for v_item in select value from jsonb_array_elements(p_messages) loop
    v_number := v_number + 1;
    insert into public.conversation_messages (conversation_id, user_id, sequence_no, role, content)
      values (p_request_id, v_user, v_number, v_item ->> 'role', v_item ->> 'content');
  end loop;
  return p_request_id;
end;
$$;
revoke all on function public.save_conversation(uuid, jsonb) from public, anon;
grant execute on function public.save_conversation(uuid, jsonb) to authenticated;

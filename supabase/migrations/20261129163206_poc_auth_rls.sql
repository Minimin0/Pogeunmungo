-- Technical POC only. Product data contracts remain undecided.
create table public.poc_consent (
  user_id uuid primary key references auth.users(id) on delete cascade,
  save_conversations boolean not null default false
);

create table public.poc_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (id, user_id)
);

create table public.poc_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null,
  user_id uuid not null,
  body text not null check (length(body) between 1 and 4000),
  created_at timestamptz not null default now(),
  foreign key (conversation_id, user_id)
    references public.poc_conversations(id, user_id) on delete cascade
);

create table public.poc_recommendations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  book_id text not null check (length(book_id) between 1 and 100),
  created_at timestamptz not null default now()
);

create table public.poc_bookshelf (
  user_id uuid not null references auth.users(id) on delete cascade,
  book_id text not null check (length(book_id) between 1 and 100),
  primary key (user_id, book_id)
);

create index poc_conversations_user_id_idx on public.poc_conversations(user_id);
create index poc_messages_parent_idx on public.poc_messages(conversation_id, user_id);
create index poc_recommendations_user_id_idx on public.poc_recommendations(user_id);

alter table public.poc_consent enable row level security;
alter table public.poc_conversations enable row level security;
alter table public.poc_messages enable row level security;
alter table public.poc_recommendations enable row level security;
alter table public.poc_bookshelf enable row level security;

revoke all on public.poc_consent, public.poc_conversations,
  public.poc_messages, public.poc_recommendations, public.poc_bookshelf
  from anon, authenticated;
grant select, insert, update, delete on public.poc_consent,
  public.poc_conversations, public.poc_messages,
  public.poc_recommendations, public.poc_bookshelf to authenticated;

create policy consent_select on public.poc_consent for select to authenticated
  using ((select auth.uid()) = user_id);
create policy consent_insert on public.poc_consent for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy consent_update on public.poc_consent for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy consent_delete on public.poc_consent for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy conversations_select on public.poc_conversations for select to authenticated
  using ((select auth.uid()) = user_id);
create policy conversations_insert on public.poc_conversations for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.poc_consent c
      where c.user_id = (select auth.uid()) and c.save_conversations)
  );
create policy conversations_update on public.poc_conversations for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy conversations_delete on public.poc_conversations for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy messages_select on public.poc_messages for select to authenticated
  using ((select auth.uid()) = user_id);
create policy messages_insert on public.poc_messages for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.poc_consent c
      where c.user_id = (select auth.uid()) and c.save_conversations)
  );
create policy messages_update on public.poc_messages for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.poc_consent c
      where c.user_id = (select auth.uid()) and c.save_conversations)
  );
create policy messages_delete on public.poc_messages for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy recommendations_select on public.poc_recommendations for select to authenticated
  using ((select auth.uid()) = user_id);
create policy recommendations_insert on public.poc_recommendations for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy recommendations_update on public.poc_recommendations for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy recommendations_delete on public.poc_recommendations for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy bookshelf_select on public.poc_bookshelf for select to authenticated
  using ((select auth.uid()) = user_id);
create policy bookshelf_insert on public.poc_bookshelf for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy bookshelf_update on public.poc_bookshelf for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy bookshelf_delete on public.poc_bookshelf for delete to authenticated
  using ((select auth.uid()) = user_id);

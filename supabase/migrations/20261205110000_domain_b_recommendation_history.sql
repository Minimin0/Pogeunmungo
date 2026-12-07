-- Domain B: per-user recommendation history (offers made, answered at most once).
-- Depends on public.books (Domain B books migration) and private.active_session()
-- (Domain A migration). It never stores emotion text, conversation text or reasons.

create table public.recommendation_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  book_id uuid not null references public.books(id) on delete restrict,
  catalog_version text not null,
  recommended_at timestamptz not null default now(),
  response text check (response in ('accepted', 'declined')),
  -- A retried save carries the same request_id, so it cannot create a second row.
  request_id uuid not null,
  unique (user_id, request_id)
);
create index recommendation_history_owner_recent
  on public.recommendation_history (user_id, recommended_at desc);

-- The client cannot be trusted to send a valid book/version, so the database checks
-- it. The book row is locked so a concurrent retirement cannot slip in between.
create function private.validate_recommendation_offer() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  v_book public.books%rowtype;
begin
  select * into v_book from public.books where id = new.book_id for share;
  if not found or v_book.review_status <> 'reviewed' or not v_book.is_active
     or v_book.withdrawn_at is not null then
    raise exception 'book not available' using errcode = '23514';
  end if;
  if new.catalog_version is distinct from v_book.catalog_version then
    raise exception 'stale catalog version' using errcode = '23514';
  end if;
  if new.response is not null then
    raise exception 'offer starts unanswered' using errcode = '23514';
  end if;
  new.recommended_at := now();
  return new;
end;
$$;
revoke all on function private.validate_recommendation_offer() from public, anon, authenticated;
create trigger validate_recommendation_offer before insert on public.recommendation_history
for each row execute function private.validate_recommendation_offer();

-- RLS and column grants cannot express "null -> value once", so a trigger does.
create function private.guard_recommendation_response() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if old.response is not null then
    raise exception 'response already recorded' using errcode = '23514';
  end if;
  if new.response is null
     or new.id is distinct from old.id
     or new.user_id is distinct from old.user_id
     or new.book_id is distinct from old.book_id
     or new.catalog_version is distinct from old.catalog_version
     or new.recommended_at is distinct from old.recommended_at
     or new.request_id is distinct from old.request_id then
    raise exception 'only the response may be set' using errcode = '23514';
  end if;
  return new;
end;
$$;
create trigger guard_recommendation_response before update on public.recommendation_history
for each row execute function private.guard_recommendation_response();

alter table public.recommendation_history enable row level security;

revoke all on public.recommendation_history from public, anon, authenticated;
grant select, delete on public.recommendation_history to authenticated;
grant insert (user_id, book_id, catalog_version, request_id) on public.recommendation_history to authenticated;
grant update (response) on public.recommendation_history to authenticated;

create policy history_read on public.recommendation_history for select to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));
create policy history_insert on public.recommendation_history for insert to authenticated
  with check (user_id = (select auth.uid()) and response is null
    and (select private.active_session()));
create policy history_update on public.recommendation_history for update to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()))
  with check (user_id = (select auth.uid()) and (select private.active_session()));
create policy history_delete on public.recommendation_history for delete to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));

-- Domain B product tables: reviewed book catalog reference and the personal bookshelf.
-- Depends on private.active_session() from the Domain A migration.
-- The local JSON catalog stays the source of content; books here is the server-side
-- reference used to validate ids, catalog versions, review state and withdrawal.

create table public.books (
  id uuid primary key,
  title text not null check (char_length(btrim(title)) between 1 and 200),
  author text not null check (char_length(btrim(author)) between 1 and 200),
  publisher text check (publisher is null or char_length(btrim(publisher)) between 1 and 200),
  published_on date,
  isbn text check (isbn is null or isbn ~ '^[0-9]{10}([0-9]{3})?$'),
  genres text[] not null default '{}',
  themes text[] not null default '{}',
  keywords text[] not null default '{}',
  rest_goals text[] not null default '{}',
  reading_burden text not null check (reading_burden in ('light', 'medium', 'heavy')),
  summary text not null check (char_length(btrim(summary)) between 1 and 1000),
  recommendation_reasons jsonb not null
    check (jsonb_typeof(recommendation_reasons) = 'object'
           and jsonb_typeof(recommendation_reasons -> 'default') = 'string'),
  cover_asset text,
  review_status text not null default 'draft' check (review_status in ('draft', 'reviewed', 'rejected')),
  -- is_active=false: no longer newly recommended, still shown on shelves that hold it.
  is_active boolean not null default true,
  catalog_version text not null check (char_length(btrim(catalog_version)) between 1 and 64),
  -- Rights or safety withdrawal hides the book from every user, shelves included.
  withdrawn_at timestamptz,
  withdrawn_reason text check (withdrawn_reason in ('rights', 'safety')),
  check ((withdrawn_at is null) = (withdrawn_reason is null))
);
create unique index books_isbn_unique on public.books (isbn) where isbn is not null;

create table public.bookshelf_items (
  user_id uuid not null references auth.users(id) on delete cascade,
  book_id uuid not null references public.books(id) on delete restrict,
  catalog_version text not null,
  saved_at timestamptz not null default now(),
  primary key (user_id, book_id)
);

-- The API cannot be trusted to send a valid book/version, so the database checks it.
-- The book row is locked so a concurrent retirement cannot slip between check and insert.
create function private.validate_bookshelf_item() returns trigger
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
  new.saved_at := now();
  return new;
end;
$$;
revoke all on function private.validate_bookshelf_item() from public, anon, authenticated;
create trigger validate_bookshelf_item before insert on public.bookshelf_items
for each row execute function private.validate_bookshelf_item();

alter table public.books enable row level security;
alter table public.bookshelf_items enable row level security;

revoke all on public.books, public.bookshelf_items from public, anon, authenticated;
grant select on public.books to anon, authenticated;
grant select, delete on public.bookshelf_items to authenticated;
grant insert (user_id, book_id, catalog_version) on public.bookshelf_items to authenticated;

-- Everyone may read reviewed, active, not withdrawn books (guests browse the catalog).
create policy books_public_read on public.books for select to anon, authenticated
  using (review_status = 'reviewed' and is_active and withdrawn_at is null);

-- A retired book stays readable for the person who saved it. Withdrawn books never are.
create policy books_shelf_read on public.books for select to authenticated
  using (
    review_status = 'reviewed' and withdrawn_at is null
    and (select private.active_session())
    and exists (
      select 1 from public.bookshelf_items b
      where b.book_id = books.id and b.user_id = (select auth.uid())
    )
  );

create policy bookshelf_read on public.bookshelf_items for select to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));
create policy bookshelf_insert on public.bookshelf_items for insert to authenticated
  with check (user_id = (select auth.uid()) and (select private.active_session()));
create policy bookshelf_delete on public.bookshelf_items for delete to authenticated
  using (user_id = (select auth.uid()) and (select private.active_session()));

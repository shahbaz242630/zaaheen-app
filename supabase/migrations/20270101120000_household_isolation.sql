-- The isolation baseline. Every user-owned record will carry a household_id,
-- and a person can reach only the households they belong to. At launch each
-- household has exactly one member; family sharing can come later without
-- changing how records are isolated.

-- Nothing is reachable by default: each table must grant what it needs.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
-- Postgres grants EXECUTE to everyone globally, and only a global revoke undoes it.
alter default privileges revoke execute on functions from public;
alter default privileges in schema public revoke execute on functions from anon, authenticated;

create schema private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create table public.households (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

create table public.household_members (
  household_id uuid not null references public.households (id) on delete cascade,
  -- Unique: one household per person at launch.
  user_id uuid not null unique references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

alter table public.households enable row level security;
alter table public.households force row level security;
alter table public.household_members enable row level security;
alter table public.household_members force row level security;

-- Security definer, so a policy can look up membership without recursing into
-- the policies of household_members. It answers only for the caller.
create function private.my_household_ids()
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select household_id from public.household_members where user_id = (select auth.uid());
$$;

revoke all on function private.my_household_ids() from public;
grant execute on function private.my_household_ids() to authenticated;

create policy "members read their household" on public.households
  for select to authenticated
  using (id in (select private.my_household_ids()));

create policy "people read their own membership" on public.household_members
  for select to authenticated
  using (user_id = (select auth.uid()));

-- Read only. Households and memberships are created by the server, never by a client.
grant select on public.households, public.household_members to authenticated;

-- Each new account gets its own household.
create function private.create_household_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_household_id uuid;
begin
  insert into public.households default values returning id into new_household_id;
  insert into public.household_members (household_id, user_id) values (new_household_id, new.id);
  return new;
end;
$$;

revoke all on function private.create_household_for_new_user() from public;

create trigger create_household_after_signup
  after insert on auth.users
  for each row execute function private.create_household_for_new_user();

-- Deleting an account removes its household, and with it every record it holds.
create function private.delete_empty_household()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.households h
  where h.id = old.household_id
    and not exists (select 1 from public.household_members m where m.household_id = h.id);
  return old;
end;
$$;

revoke all on function private.delete_empty_household() from public;

create trigger delete_household_after_last_member
  after delete on public.household_members
  for each row execute function private.delete_empty_household();

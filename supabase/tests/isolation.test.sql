begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(19);

-- Rules for every table, present and future.
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
       and not (c.relrowsecurity and c.relforcerowsecurity) $$,
  'every public table has row-level security enabled and forced'
);
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
       and not exists (select 1 from pg_policy p where p.polrelid = c.oid) $$,
  'every public table has a policy'
);
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p')
       and c.relname <> 'households'
       and not exists (
         select 1 from pg_attribute a
         where a.attrelid = c.oid and a.attname = 'household_id' and a.attnotnull) $$,
  'every public table carries a required household_id'
);
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm')
       and (has_table_privilege('anon', c.oid, 'select, insert, update, delete, truncate, references, trigger')
         or has_any_column_privilege('anon', c.oid, 'select, insert, update, references')) $$,
  'signed-out visitors have no table or column privileges'
);
create function public.default_privilege_probe() returns int language sql as 'select 1';
select is_empty(
  $$ select p.proname from pg_proc p
     where p.pronamespace = 'public'::regnamespace and has_function_privilege('anon', p.oid, 'execute') $$,
  'signed-out visitors can run no function, new ones included'
);
drop function public.default_privilege_probe();
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and c.relname <> 'households'
       and not exists (
         select 1 from pg_constraint k
         where k.conrelid = c.oid and k.contype = 'f' and k.confdeltype = 'c'
           and k.confrelid = 'public.households'::regclass
           and k.conkey = array[(select a.attnum from pg_attribute a
                                 where a.attrelid = c.oid and a.attname = 'household_id')]) $$,
  'every public table is deleted with its household'
);
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
       and not coalesce(c.reloptions::text[] && array['security_invoker=true', 'security_invoker=on'], false) $$,
  'no view bypasses row-level security'
);

insert into auth.users (id, email) values
  ('00000000-0000-4000-8000-00000000000a', 'a@example.test'),
  ('00000000-0000-4000-8000-00000000000b', 'b@example.test');

select is((select count(*)::int from public.household_members), 2, 'each new account gets one membership');
select is((select count(distinct household_id)::int from public.household_members), 2, 'accounts never share a household');

create temporary table fixture on commit drop as
  select household_id as b_household from public.household_members
  where user_id = '00000000-0000-4000-8000-00000000000b';
grant select on fixture to authenticated;

-- Act as user A.
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}';

select is((select count(*)::int from public.households), 1, 'A sees one household');
select is((select count(*)::int from public.household_members), 1, 'A sees one membership');
select is_empty('select h.id from public.households h join fixture f on f.b_household = h.id', 'A cannot read B''s household');
select is_empty(
  'select m.user_id from public.household_members m join fixture f on f.b_household = m.household_id',
  'A cannot read B''s membership'
);
select throws_ok(
  $$ insert into public.household_members (household_id, user_id)
     select b_household, '00000000-0000-4000-8000-00000000000a' from fixture $$,
  '42501', null, 'A cannot join B''s household'
);
select throws_ok(
  $$ update public.household_members set household_id = (select b_household from fixture) $$,
  '42501', null, 'A cannot move into B''s household'
);
select throws_ok('delete from public.households', '42501', null, 'A cannot delete households');

-- Signed in with no identity.
set local request.jwt.claims = '{"role":"authenticated"}';
select is((select count(*)::int from public.households), 0, 'no identity means no rows');

-- Signed out.
set local role anon;
select throws_ok('select * from public.households', '42501', null, 'signed-out visitors are refused');

reset role;
delete from auth.users where id = '00000000-0000-4000-8000-00000000000b';
select is_empty(
  'select h.id from public.households h join fixture f on f.b_household = h.id',
  'deleting an account deletes its household'
);

select * from finish();
rollback;

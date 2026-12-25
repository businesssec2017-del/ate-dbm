-- ATE Finance (DBM) — roles, project scoping, activity log
-- 1) profiles: one row per auth user, carries the role
-- 2) profile_projects: which projects a Site Engineer may see
-- 3) activity_log: who did what, when

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  role text not null default 'Site Engineer'
    check (role in ('Admin','Accountant','Site Engineer')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.profile_projects (
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  project_id bigint not null references public.projects(id) on delete cascade,
  primary key (user_id, project_id)
);

create table if not exists public.activity_log (
  id bigint generated always as identity primary key,
  actor_email text,
  action text not null,          -- insert | update | delete | login | role_change
  entity text not null,          -- table name or 'auth'
  entity_id text,
  summary text,
  detail jsonb,
  created_at timestamptz not null default now()
);

create index if not exists activity_log_created_idx on public.activity_log (created_at desc);
create index if not exists activity_log_entity_idx on public.activity_log (entity, entity_id);

-- Role of the calling user. SECURITY DEFINER so it can read profiles
-- without recursing through profiles' own RLS policy.
create or replace function public.app_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select p.role from public.profiles p
      where p.user_id = auth.uid() and p.active),
    'none'
  );
$$;

create or replace function public.app_active()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select p.active from public.profiles p where p.user_id = auth.uid()),
    false
  );
$$;

-- Seed a profile for every existing auth user as Admin, so nobody is locked out.
insert into public.profiles (user_id, email, role, active)
select u.id, u.email, 'Admin', true
  from auth.users u
 where not exists (select 1 from public.profiles p where p.user_id = u.id);

alter table public.profiles enable row level security;
alter table public.profile_projects enable row level security;
alter table public.activity_log enable row level security;

-- profiles: everyone signed in can read the roster; only Admin writes.
drop policy if exists "profiles read" on public.profiles;
create policy "profiles read" on public.profiles
  for select to authenticated using (public.app_active());

drop policy if exists "profiles admin write" on public.profiles;
create policy "profiles admin write" on public.profiles
  for all to authenticated
  using (public.app_role() = 'Admin')
  with check (public.app_role() = 'Admin');

drop policy if exists "profile_projects read" on public.profile_projects;
create policy "profile_projects read" on public.profile_projects
  for select to authenticated using (public.app_active());

drop policy if exists "profile_projects admin write" on public.profile_projects;
create policy "profile_projects admin write" on public.profile_projects
  for all to authenticated
  using (public.app_role() = 'Admin')
  with check (public.app_role() = 'Admin');

-- activity_log: any active user may append; Admin and Accountant may read.
drop policy if exists "activity insert" on public.activity_log;
create policy "activity insert" on public.activity_log
  for insert to authenticated with check (public.app_active());

drop policy if exists "activity read" on public.activity_log;
create policy "activity read" on public.activity_log
  for select to authenticated
  using (public.app_role() in ('Admin','Accountant'));

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.profile_projects to authenticated;
grant select, insert on public.activity_log to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- ---- Role-aware policies on the data tables -------------------------------
-- Read: any active user; Site Engineer limited to assigned projects.
-- Write: Admin and Accountant only.
do $$
declare
  t text;
  child boolean;
begin
  foreach t in array array['projects','budget_lines','invoices','receipts','expenses',
                           'billing_milestones','quotations','project_initiations','quotation_docs'] loop
    child := (t <> 'projects');
    execute format('drop policy if exists "authenticated full access" on public.%I', t);
    execute format('drop policy if exists "role read" on public.%I', t);
    execute format('drop policy if exists "role write" on public.%I', t);

    if child then
      execute format($f$
        create policy "role read" on public.%I
          for select to authenticated
          using (
            public.app_active() and (
              public.app_role() <> 'Site Engineer'
              or project_id in (select project_id from public.profile_projects where user_id = auth.uid())
            )
          )$f$, t);
    else
      execute format($f$
        create policy "role read" on public.%I
          for select to authenticated
          using (
            public.app_active() and (
              public.app_role() <> 'Site Engineer'
              or id in (select project_id from public.profile_projects where user_id = auth.uid())
            )
          )$f$, t);
    end if;

    execute format($f$
      create policy "role write" on public.%I
        for all to authenticated
        using (public.app_role() in ('Admin','Accountant'))
        with check (public.app_role() in ('Admin','Accountant'))$f$, t);
  end loop;
end $$;

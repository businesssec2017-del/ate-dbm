-- Billing milestones per project (from ERP job list, colour-coded)
create table if not exists public.billing_milestones (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  seq int not null default 0,
  pct numeric(6,2) not null default 0,
  description text,
  status text not null default 'not_started',
  created_at timestamptz not null default now()
);

alter table public.billing_milestones enable row level security;
drop policy if exists "authenticated full access" on public.billing_milestones;
create policy "authenticated full access" on public.billing_milestones
  for all to authenticated using (true) with check (true);
grant select, insert, update, delete on public.billing_milestones to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- extra project fields from the ERP job list
alter table public.projects add column if not exists project_code text;
alter table public.projects add column if not exists sheet_name text;
alter table public.projects add column if not exists order_date text;
alter table public.projects add column if not exists last_bill_date text;
alter table public.projects add column if not exists total_pct numeric(6,2);
alter table public.projects add column if not exists billed_pct numeric(6,2);
alter table public.projects add column if not exists to_bill_pct numeric(6,2);
alter table public.projects add column if not exists source text;

-- ATE Finance (DBM) schema
create table if not exists public.projects (
  id bigint generated always as identity primary key,
  project_number text,
  name text not null,
  client text,
  project_lead text,
  location text,
  scope text,
  start_date date,
  target_date date,
  contract_value numeric(14,2) not null default 0,
  approved_budget numeric(14,2) not null default 0,
  status text not null default 'Planning',
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.budget_lines (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  category text not null,
  description text,
  estimated_cost numeric(14,2) not null default 0,
  approved_budget numeric(14,2) not null default 0,
  actual_cost numeric(14,2) not null default 0,
  approval_status text not null default 'Pending',
  approved_by text,
  remarks text,
  created_at timestamptz not null default now()
);

create table if not exists public.invoices (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  milestone text,
  milestone_pct numeric(6,2),
  invoice_number text,
  invoice_date date,
  amount numeric(14,2) not null default 0,
  tax numeric(14,2) not null default 0,
  due_date date,
  status text not null default 'Not Raised',
  remarks text,
  created_at timestamptz not null default now()
);

create table if not exists public.receipts (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  invoice_id bigint references public.invoices(id) on delete set null,
  receipt_date date,
  reference text,
  amount numeric(14,2) not null default 0,
  mode text,
  bank_ref text,
  recorded_by text,
  remarks text,
  created_at timestamptz not null default now()
);

create table if not exists public.expenses (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  expense_date date,
  category text,
  description text,
  vendor text,
  voucher_ref text,
  amount numeric(14,2) not null default 0,
  tax numeric(14,2) not null default 0,
  approval_status text not null default 'Pending',
  approved_by text,
  remarks text,
  created_at timestamptz not null default now()
);

alter table public.projects enable row level security;
alter table public.budget_lines enable row level security;
alter table public.invoices enable row level security;
alter table public.receipts enable row level security;
alter table public.expenses enable row level security;

do $$
declare t text;
begin
  foreach t in array array['projects','budget_lines','invoices','receipts','expenses'] loop
    execute format('drop policy if exists "authenticated full access" on public.%I', t);
    execute format('create policy "authenticated full access" on public.%I for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;

grant select, insert, update, delete on public.projects, public.budget_lines, public.invoices, public.receipts, public.expenses to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- New Project Initiation Form (DocuMan & ERP onboarding)
create table if not exists public.project_initiations (
  id bigint generated always as identity primary key,
  project_id bigint references public.projects(id) on delete set null,
  project_number text,
  enquiry_no text,
  initiation_date date,
  project_name text,
  location text,
  ptype text,
  subtype text,
  pstatus text,
  stage text,
  client_name text,
  architect_pmc text,
  project_manager text,
  area_sqft numeric(14,2),
  job_no text,
  po_wo_ref text,
  scopes text,
  dm_start date,
  dm_end date,
  quote_ref text,
  wo_received text,
  invoice_assigned_to text,
  payment_stages int,
  planned_manhours numeric(12,2),
  team jsonb,
  client_contact text,
  client_phone_email text,
  arch_contact text,
  arch_phone_email text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.project_initiations enable row level security;
drop policy if exists "authenticated full access" on public.project_initiations;
create policy "authenticated full access" on public.project_initiations
  for all to authenticated using (true) with check (true);
grant select, insert, update, delete on public.project_initiations to authenticated;
grant usage, select on all sequences in schema public to authenticated;

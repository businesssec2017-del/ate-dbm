-- Quotation document: header + scope matrix line items
create table if not exists public.quotation_docs (
  id bigint generated always as identity primary key,
  project_id bigint references public.projects(id) on delete set null,
  quotation_no text,
  quotation_date date,
  client_name text,
  client_address text,
  client_contact text,
  project_name text,
  subject text,
  reference text,
  scope_matrix jsonb,
  subtotal numeric(14,2) not null default 0,
  gst_pct numeric(6,2) not null default 18,
  gst_amount numeric(14,2) not null default 0,
  grand_total numeric(14,2) not null default 0,
  terms text,
  notes text,
  status text not null default 'Draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.quotation_docs enable row level security;
drop policy if exists "authenticated full access" on public.quotation_docs;
create policy "authenticated full access" on public.quotation_docs
  for all to authenticated using (true) with check (true);
grant select, insert, update, delete on public.quotation_docs to authenticated;
grant usage, select on all sequences in schema public to authenticated;

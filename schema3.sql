-- MD report: quotation -> scope matrix -> SOW
create table if not exists public.quotations (
  id bigint generated always as identity primary key,
  project_id bigint not null references public.projects(id) on delete cascade,
  quotation_no text,
  quotation_date date,
  scope_item text not null,
  sow_type text,
  amount numeric(14,2) not null default 0,
  status text not null default 'Draft',
  remarks text,
  created_at timestamptz not null default now()
);

alter table public.quotations enable row level security;
drop policy if exists "authenticated full access" on public.quotations;
create policy "authenticated full access" on public.quotations
  for all to authenticated using (true) with check (true);
grant select, insert, update, delete on public.quotations to authenticated;
grant usage, select on all sequences in schema public to authenticated;

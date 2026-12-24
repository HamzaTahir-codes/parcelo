-- Parcelo schema, part 5: money and admin content.
-- V22 payouts, A15 payout runs, A12 home sections, A17 email templates.
-- Every money row here is written by Edge Functions; people only read, and finance approves runs.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

create type public.ledger_kind as enum ('sale', 'commission', 'delivery_fee', 'refund', 'adjustment', 'payout');
create type public.payout_run_status as enum ('draft', 'approved', 'processing', 'completed', 'cancelled');
create type public.payout_status as enum ('pending', 'held', 'processing', 'paid', 'failed');
create type public.home_section_kind as enum ('deals_strip', 'category_row', 'product_list', 'store_list', 'notice');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- What each store is owed, line by line. Positive = owed to the store, negative = taken off.
-- A sale becomes payable 7 days after delivery (app_settings.payout_hold_days).
create table public.ledger_entries (
    id            uuid primary key default gen_random_uuid(),
    vendor_id     uuid not null references public.vendors (id),
    kind          public.ledger_kind not null,
    amount        numeric(12,2) not null,
    currency      char(3) not null,
    order_item_id uuid references public.order_items (id) on delete set null,
    parcel_id     uuid references public.parcels (id) on delete set null,
    refund_id     uuid references public.refunds (id) on delete set null,
    payout_id     uuid,
    available_at  timestamptz,     -- null until delivered
    description   text,
    created_at    timestamptz not null default now()
);
create index ledger_entries_vendor_idx on public.ledger_entries (vendor_id, created_at desc);
create index ledger_entries_unpaid_idx on public.ledger_entries (vendor_id, available_at) where payout_id is null;

create table public.payout_runs (
    id            uuid primary key default gen_random_uuid(),
    scheduled_for date not null,
    status        public.payout_run_status not null default 'draft',
    created_by    uuid references auth.users (id) on delete set null,
    approved_by   uuid references auth.users (id) on delete set null,
    approved_at   timestamptz,
    created_at    timestamptz not null default now(),
    updated_at    timestamptz not null default now()
);

create table public.payouts (
    id             uuid primary key default gen_random_uuid(),
    run_id         uuid references public.payout_runs (id) on delete set null,
    vendor_id      uuid not null references public.vendors (id),
    amount         numeric(12,2) not null,
    currency       char(3) not null,
    status         public.payout_status not null default 'pending',
    hold_reason    text,          -- A15, P16: bank changed, dispute open, store suspended
    failure_reason text,
    provider_ref   text,
    statement_path text,          -- V22 statement PDF
    paid_at        timestamptz,
    created_at     timestamptz not null default now(),
    updated_at     timestamptz not null default now()
);
create index payouts_vendor_idx on public.payouts (vendor_id, created_at desc);
create index payouts_run_idx on public.payouts (run_id);

alter table public.ledger_entries
    add constraint ledger_entries_payout_fk foreign key (payout_id) references public.payouts (id) on delete set null;

-- A12: home sections by region, on a schedule.
create table public.home_sections (
    id          uuid primary key default gen_random_uuid(),
    region_code char(2) references public.regions (code) on delete cascade,   -- null = every region
    kind        public.home_section_kind not null,
    title       text,
    payload     jsonb not null default '{}',
    position    integer not null default 0,
    starts_at   timestamptz not null default now(),
    ends_at     timestamptz,
    is_active   boolean not null default true,
    created_at  timestamptz not null default now(),
    updated_at  timestamptz not null default now()
);
create index home_sections_live_idx on public.home_sections (region_code, position) where is_active;

-- A17: one row per message and language. Edge Functions render and send them.
create table public.email_templates (
    key        text not null,     -- 'order_confirmed', matches the M table
    language   text not null default 'en',
    subject    text not null,
    body_html  text not null,
    body_text  text,
    updated_by uuid references auth.users (id) on delete set null,
    updated_at timestamptz not null default now(),
    primary key (key, language)
);

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

-- Finance approves a run (A15); the person and time are recorded.
create function private.stamp_payout_run() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.status = 'approved' and old.status is distinct from 'approved' then
        new.approved_by = (select auth.uid());
        new.approved_at = now();
    end if;
    return new;
end;
$$;

create trigger payout_runs_stamp before update on public.payout_runs
    for each row execute function private.stamp_payout_run();
create trigger payout_runs_updated_at before update on public.payout_runs
    for each row execute function private.set_updated_at();
create trigger payout_runs_audit after insert or update on public.payout_runs
    for each row execute function private.audit();

create trigger payouts_updated_at before update on public.payouts
    for each row execute function private.set_updated_at();
create trigger payouts_audit after insert or update on public.payouts
    for each row execute function private.audit();

create trigger home_sections_updated_at before update on public.home_sections
    for each row execute function private.set_updated_at();
create trigger email_templates_updated_at before update on public.email_templates
    for each row execute function private.set_updated_at();
create trigger email_templates_audit after insert or update or delete on public.email_templates
    for each row execute function private.audit('key');

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.ledger_entries enable row level security;
alter table public.payout_runs enable row level security;
alter table public.payouts enable row level security;
alter table public.home_sections enable row level security;
alter table public.email_templates enable row level security;

create policy "Managers and finance see the ledger" on public.ledger_entries
    for select to authenticated
    using (private.is_vendor_manager(vendor_id) or private.has_staff_role('finance'));

create policy "Finance sees payout runs" on public.payout_runs
    for select to authenticated using (private.has_staff_role('finance'));
create policy "Finance approves payout runs" on public.payout_runs
    for update to authenticated
    using (private.has_staff_role('finance')) with check (private.has_staff_role('finance'));

create policy "Managers and finance see payouts" on public.payouts
    for select to authenticated
    using (private.is_vendor_manager(vendor_id) or private.has_staff_role('finance'));
create policy "Finance holds and releases payouts" on public.payouts
    for update to authenticated
    using (private.has_staff_role('finance')) with check (private.has_staff_role('finance'));

create policy "Live home sections are public" on public.home_sections
    for select to anon, authenticated
    using ((is_active and now() >= starts_at and (ends_at is null or now() < ends_at)) or private.is_staff());
create policy "Admins manage home sections" on public.home_sections
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

create policy "Staff read email templates" on public.email_templates
    for select to authenticated using (private.is_staff());
create policy "Admins edit email templates" on public.email_templates
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

-- ---------------------------------------------------------------------------
-- Column grants
-- ---------------------------------------------------------------------------

revoke all on public.ledger_entries, public.payout_runs, public.payouts, public.email_templates from anon;
revoke insert, update, delete on public.home_sections from anon;
revoke insert, update, delete on public.ledger_entries, public.payout_runs, public.payouts from authenticated;

grant update (status) on public.payout_runs to authenticated;
grant update (status, hold_reason) on public.payouts to authenticated;

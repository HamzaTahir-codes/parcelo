-- Parcelo schema, part 2: vendors and catalogue.
-- V1–V9 joining, V10–V15 products, V25–V27 team and store, A2–A5 approvals, A11 categories, A14 commission.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

create type public.vendor_status as enum (
    'draft',              -- filling in the application (V2–V6, saved as they go)
    'submitted',          -- waiting for a reviewer (V7)
    'in_review',          -- a reviewer has it
    'changes_requested',  -- V8: fix only what was asked, then submit again
    'approved',           -- can sell
    'rejected',           -- can appeal within 30 days
    'suspended',          -- A8: sales paused, payouts held
    'closed'              -- V27
);

create type public.vendor_member_role as enum ('owner', 'manager', 'staff');

create type public.document_kind as enum ('identity', 'registration', 'tax', 'address', 'licence', 'other');
create type public.document_status as enum ('pending', 'accepted', 'rejected');

create type public.vendor_decision as enum ('approved', 'changes_requested', 'rejected', 'suspended', 'reinstated');

create type public.product_status as enum ('draft', 'in_review', 'live', 'rejected', 'archived');

create type public.attribute_type as enum ('text', 'number', 'boolean', 'choice');

-- ---------------------------------------------------------------------------
-- Vendors
-- ---------------------------------------------------------------------------

create table public.vendors (
    id                  uuid primary key default gen_random_uuid(),
    owner_id            uuid not null default auth.uid() references auth.users (id),
    status              public.vendor_status not null default 'draft',

    -- V2 business details
    business_type       text check (business_type in ('individual', 'company')),
    legal_name          text,
    registration_number text,
    business_address    jsonb,     -- shown on the store page (S26, trader details)
    contact_email       text,

    -- V5 store setup
    store_name          text,
    slug                text unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    logo_path           text,
    banner_path         text,
    description         text,
    ship_from_country   char(2),
    returns_policy      text,
    return_window_days  integer not null default 30 check (return_window_days between 0 and 365),
    handling_days       integer not null default 2 check (handling_days between 0 and 30),

    -- V26 store settings
    shipping_zones      jsonb not null default '[]',
    opening_hours       jsonb,
    holiday_mode        boolean not null default false,
    holiday_message     text,

    -- Kept up to date by triggers and Edge Functions
    rating_avg          numeric(3,2) not null default 0,
    rating_count        integer not null default 0,
    follower_count      integer not null default 0,

    submitted_at        timestamptz,
    approved_at         timestamptz,
    closed_at           timestamptz,
    created_at          timestamptz not null default now(),
    updated_at          timestamptz not null default now()
);
create index vendors_owner_idx on public.vendors (owner_id);
create index vendors_status_idx on public.vendors (status, submitted_at);

-- V25 team. The owner is added automatically.
create table public.vendor_members (
    vendor_id  uuid not null references public.vendors (id) on delete cascade,
    user_id    uuid not null references auth.users (id) on delete cascade,
    role       public.vendor_member_role not null default 'staff',
    created_at timestamptz not null default now(),
    primary key (vendor_id, user_id)
);
create index vendor_members_user_idx on public.vendor_members (user_id);

-- Details that are never public: only the store's managers and reviewers see them.
create table public.vendor_private (
    vendor_id     uuid primary key references public.vendors (id) on delete cascade,
    tax_number    text,
    contact_phone text,
    date_of_birth date,          -- individuals, for seller verification
    home_address  jsonb,
    updated_at    timestamptz not null default now()
);

-- V4 payout account, checked by the payment provider. Written only by Edge Functions.
-- A bank change starts a payout hold (P16).
create table public.vendor_payout_accounts (
    vendor_id           uuid primary key references public.vendors (id) on delete cascade,
    provider            text not null,
    external_account_id text not null,
    bank_name           text,
    account_last4       text,
    is_verified         boolean not null default false,
    hold_payouts_until  timestamptz,
    updated_at          timestamptz not null default now()
);

-- V3 identity and documents, stored in the private vendor-documents bucket.
create table public.vendor_documents (
    id            uuid primary key default gen_random_uuid(),
    vendor_id     uuid not null references public.vendors (id) on delete cascade,
    kind          public.document_kind not null,
    storage_path  text not null,
    file_name     text,
    status        public.document_status not null default 'pending',
    checks        jsonb,     -- A3 automatic checks
    reviewer_note text,
    uploaded_by   uuid default auth.uid() references auth.users (id) on delete set null,
    reviewed_by   uuid references auth.users (id) on delete set null,
    reviewed_at   timestamptz,
    created_at    timestamptz not null default now()
);
create index vendor_documents_vendor_idx on public.vendor_documents (vendor_id);

-- A4 decisions. Inserting one moves the vendor to the matching status; the vendor is emailed (M14, M15).
create table public.vendor_decisions (
    id             uuid primary key default gen_random_uuid(),
    vendor_id      uuid not null references public.vendors (id) on delete cascade,
    decision       public.vendor_decision not null,
    reason         text,
    fields_to_fix  text[] not null default '{}',
    note           text,
    decided_by     uuid not null default auth.uid() references auth.users (id),
    created_at     timestamptz not null default now(),
    check (decision not in ('rejected', 'changes_requested', 'suspended') or reason is not null)
);
create index vendor_decisions_vendor_idx on public.vendor_decisions (vendor_id, created_at desc);

-- S26 follow a store
create table public.vendor_followers (
    user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
    vendor_id  uuid not null references public.vendors (id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (user_id, vendor_id)
);
create index vendor_followers_vendor_idx on public.vendor_followers (vendor_id);

-- V19 saved replies
create table public.saved_replies (
    id         uuid primary key default gen_random_uuid(),
    vendor_id  uuid not null references public.vendors (id) on delete cascade,
    title      text not null,
    body       text not null,
    created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Catalogue
-- ---------------------------------------------------------------------------

-- A11 category tree
create table public.categories (
    id         uuid primary key default gen_random_uuid(),
    parent_id  uuid references public.categories (id) on delete restrict,
    name       text not null,
    slug       text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
    icon       text,
    position   integer not null default 0,
    is_active  boolean not null default true,
    created_at timestamptz not null default now()
);
create index categories_parent_idx on public.categories (parent_id, position);

-- A11 required fields per category; S15 filters use is_filterable.
create table public.category_attributes (
    id            uuid primary key default gen_random_uuid(),
    category_id   uuid not null references public.categories (id) on delete cascade,
    key           text not null check (key ~ '^[a-z][a-z0-9_]*$'),
    label         text not null,
    data_type     public.attribute_type not null default 'text',
    options       jsonb,
    unit          text,
    is_required   boolean not null default false,
    is_filterable boolean not null default false,
    position      integer not null default 0,
    unique (category_id, key)
);

create table public.products (
    id             uuid primary key default gen_random_uuid(),
    vendor_id      uuid not null references public.vendors (id) on delete cascade,
    category_id    uuid references public.categories (id) on delete set null,
    status         public.product_status not null default 'draft',
    title          text not null,
    slug           text,
    brand          text,
    description    text,
    attributes     jsonb not null default '{}',     -- values for category_attributes, by key
    specifications jsonb not null default '[]',     -- S21 expandable sections
    currency       char(3) not null check (currency = upper(currency)),

    -- Kept up to date by triggers
    price_min      numeric(12,2),
    price_max      numeric(12,2),
    compare_at_max numeric(12,2),
    in_stock       boolean not null default false,
    rating_avg     numeric(3,2) not null default 0,
    rating_count   integer not null default 0,
    sold_count     integer not null default 0,

    review_note    text,     -- A5 reason when rejected
    search         tsvector generated always as (
                       setweight(to_tsvector('simple'::regconfig, coalesce(title, '')), 'A') ||
                       setweight(to_tsvector('simple'::regconfig, coalesce(brand, '')), 'B') ||
                       setweight(to_tsvector('simple'::regconfig, coalesce(description, '')), 'C')
                   ) stored,

    submitted_at   timestamptz,
    published_at   timestamptz,
    created_at     timestamptz not null default now(),
    updated_at     timestamptz not null default now(),
    unique (vendor_id, slug)
);
create index products_vendor_idx on public.products (vendor_id, status);
create index products_category_idx on public.products (category_id, status);
create index products_review_queue_idx on public.products (submitted_at) where status = 'in_review';
create index products_search_idx on public.products using gin (search);
create index products_title_trgm_idx on public.products using gin (title extensions.gin_trgm_ops);  -- S11 typos

-- S18 gallery. Files in the public product-images bucket under <vendor_id>/<product_id>/.
create table public.product_images (
    id           uuid primary key default gen_random_uuid(),
    product_id   uuid not null references public.products (id) on delete cascade,
    storage_path text not null,
    alt_text     text,
    width        integer,
    height       integer,
    position     integer not null default 0,
    created_at   timestamptz not null default now()
);
create index product_images_product_idx on public.product_images (product_id, position);

-- S19, V13, V15: one row per size/colour combination.
create table public.product_variants (
    id                  uuid primary key default gen_random_uuid(),
    product_id          uuid not null references public.products (id) on delete cascade,
    sku                 text not null,
    options             jsonb not null default '{}',   -- {"size": "M", "colour": "Blue"}
    price               numeric(12,2) not null check (price >= 0),
    compare_at_price    numeric(12,2) check (compare_at_price is null or compare_at_price >= 0),
    stock               integer not null default 0 check (stock >= 0),
    reserved            integer not null default 0 check (reserved >= 0),   -- P9 holds, Edge Functions only
    low_stock_threshold integer not null default 5 check (low_stock_threshold >= 0),
    weight_grams        integer check (weight_grams is null or weight_grams >= 0),
    is_active           boolean not null default true,
    position            integer not null default 0,
    created_at          timestamptz not null default now(),
    updated_at          timestamptz not null default now(),
    unique (product_id, sku)
);
create index product_variants_product_idx on public.product_variants (product_id, position);
create index product_variants_low_stock_idx on public.product_variants (product_id)
    where stock - reserved <= low_stock_threshold;

-- A14: 12% by default, editable per country, category and vendor. Most specific rule wins.
create table public.commission_rules (
    id           uuid primary key default gen_random_uuid(),
    rate         numeric(5,4) not null check (rate between 0 and 1),
    country_code char(2),
    category_id  uuid references public.categories (id) on delete cascade,
    vendor_id    uuid references public.vendors (id) on delete cascade,
    starts_at    timestamptz not null default now(),
    ends_at      timestamptz,
    note         text,
    created_by   uuid default auth.uid() references auth.users (id) on delete set null,
    created_at   timestamptz not null default now(),
    check (ends_at is null or ends_at > starts_at)
);

-- ---------------------------------------------------------------------------
-- Helper functions
-- ---------------------------------------------------------------------------

create function private.is_vendor_member(vendor uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.vendor_members m
        where m.vendor_id = vendor and m.user_id = (select auth.uid())
    )
$$;

-- Owners and managers: store settings, team, money.
create function private.is_vendor_manager(vendor uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.vendor_members m
        where m.vendor_id = vendor and m.user_id = (select auth.uid()) and m.role in ('owner', 'manager')
    )
$$;

create function private.is_vendor_approved(vendor uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (select 1 from public.vendors v where v.id = vendor and v.status = 'approved')
$$;

-- Shoppers see a product when it is live and its store is approved.
create function private.can_see_product(product uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.products p
        join public.vendors v on v.id = p.vendor_id
        where p.id = product
          and ((p.status = 'live' and v.status = 'approved')
               or private.is_vendor_member(p.vendor_id)
               or private.is_staff())
    )
$$;

create function private.product_vendor(product uuid) returns uuid
language sql stable security definer
set search_path = ''
as $$
    select p.vendor_id from public.products p where p.id = product
$$;

grant execute on all functions in schema private to anon, authenticated, service_role;

-- Commission for one sale. Edge Functions call this when an order is placed and store the rate on the item.
create function public.commission_rate_for(vendor uuid, category uuid, country char(2))
returns numeric
language sql stable security definer
set search_path = ''
as $$
    select coalesce(
        (select r.rate from public.commission_rules r
          where now() >= r.starts_at and (r.ends_at is null or now() < r.ends_at)
            and (r.vendor_id is null or r.vendor_id = vendor)
            and (r.category_id is null or r.category_id = category)
            and (r.country_code is null or r.country_code = country)
          order by (r.vendor_id is not null) desc,
                   (r.category_id is not null) desc,
                   (r.country_code is not null) desc,
                   r.starts_at desc
          limit 1),
        0.12)
$$;
revoke execute on function public.commission_rate_for(uuid, uuid, char) from public, anon, authenticated;
grant execute on function public.commission_rate_for(uuid, uuid, char) to service_role;

-- ---------------------------------------------------------------------------
-- Trigger functions
-- ---------------------------------------------------------------------------

-- Adds the applicant as owner of their new store.
create function private.add_vendor_owner() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    insert into public.vendor_members (vendor_id, user_id, role) values (new.id, new.owner_id, 'owner');
    return new;
end;
$$;

-- Vendors may only submit their application. Staff and Edge Functions decide everything else.
create function private.guard_vendor_status() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.status is distinct from old.status then
        if not private.is_trusted() then
            if not (new.status = 'submitted' and old.status in ('draft', 'changes_requested')) then
                raise exception 'A store can''t change from % to % here.', old.status, new.status
                    using errcode = '42501';
            end if;
        end if;
        if new.status = 'submitted' then
            new.submitted_at = now();
        elsif new.status = 'approved' and new.approved_at is null then
            new.approved_at = now();
        elsif new.status = 'closed' then
            new.closed_at = now();
        end if;
    end if;
    return new;
end;
$$;

-- A decision moves the store to the matching status.
create function private.apply_vendor_decision() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    update public.vendors
       set status = case new.decision
                        when 'approved'          then 'approved'::public.vendor_status
                        when 'changes_requested' then 'changes_requested'::public.vendor_status
                        when 'rejected'          then 'rejected'::public.vendor_status
                        when 'suspended'         then 'suspended'::public.vendor_status
                        when 'reinstated'        then 'approved'::public.vendor_status
                    end
     where id = new.vendor_id;
    return new;
end;
$$;

-- Vendors move products between draft, in review and archived. Going live or being rejected is A5's call.
create function private.guard_product_status() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if tg_op = 'INSERT' or new.status is distinct from old.status then
        if not private.is_trusted() then
            if new.status not in ('draft', 'in_review', 'archived') then
                raise exception 'Only a reviewer can set a product to %.', new.status using errcode = '42501';
            end if;
            if new.status = 'in_review' and not private.is_vendor_approved(new.vendor_id) then
                raise exception 'The store must be approved before products go for review.' using errcode = '42501';
            end if;
        end if;
        if new.status = 'in_review' then
            new.submitted_at = now();
        elsif new.status = 'live' and (tg_op = 'INSERT' or old.published_at is null) then
            new.published_at = now();
        end if;
    end if;
    return new;
end;
$$;

-- Keeps the product's price range and stock flag in step with its variants.
create function private.refresh_product_prices() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    pid uuid = coalesce(new.product_id, old.product_id);
begin
    update public.products p
       set price_min      = s.price_min,
           price_max      = s.price_max,
           compare_at_max = s.compare_at_max,
           in_stock       = coalesce(s.in_stock, false)
      from (select min(v.price) as price_min,
                   max(v.price) as price_max,
                   max(v.compare_at_price) as compare_at_max,
                   bool_or(v.stock - v.reserved > 0) as in_stock
              from public.product_variants v
             where v.product_id = pid and v.is_active) s
     where p.id = pid;
    return null;
end;
$$;

create function private.refresh_follower_count() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    vid uuid = coalesce(new.vendor_id, old.vendor_id);
begin
    update public.vendors
       set follower_count = (select count(*) from public.vendor_followers f where f.vendor_id = vid)
     where id = vid;
    return null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create trigger vendors_add_owner after insert on public.vendors
    for each row execute function private.add_vendor_owner();
create trigger vendors_guard_status before update on public.vendors
    for each row execute function private.guard_vendor_status();
create trigger vendors_updated_at before update on public.vendors
    for each row execute function private.set_updated_at();
create trigger vendors_audit after update on public.vendors
    for each row when (old.status is distinct from new.status)
    execute function private.audit();

create trigger vendor_decisions_apply after insert on public.vendor_decisions
    for each row execute function private.apply_vendor_decision();
create trigger vendor_decisions_audit after insert on public.vendor_decisions
    for each row execute function private.audit();

create trigger vendor_members_audit after insert or update or delete on public.vendor_members
    for each row execute function private.audit('vendor_id');

create trigger vendor_private_updated_at before update on public.vendor_private
    for each row execute function private.set_updated_at();

create trigger vendor_payout_accounts_updated_at before update on public.vendor_payout_accounts
    for each row execute function private.set_updated_at();
create trigger vendor_payout_accounts_audit after insert or update or delete on public.vendor_payout_accounts
    for each row execute function private.audit('vendor_id');

create trigger vendor_followers_count after insert or delete on public.vendor_followers
    for each row execute function private.refresh_follower_count();

create trigger products_guard_status before insert or update on public.products
    for each row execute function private.guard_product_status();
create trigger products_updated_at before update on public.products
    for each row execute function private.set_updated_at();
create trigger products_audit after update on public.products
    for each row when (old.status is distinct from new.status)
    execute function private.audit();

create trigger product_variants_updated_at before update on public.product_variants
    for each row execute function private.set_updated_at();
create trigger product_variants_prices after insert or update or delete on public.product_variants
    for each row execute function private.refresh_product_prices();

create trigger commission_rules_audit after insert or update or delete on public.commission_rules
    for each row execute function private.audit();

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.vendors enable row level security;
alter table public.vendor_members enable row level security;
alter table public.vendor_private enable row level security;
alter table public.vendor_payout_accounts enable row level security;
alter table public.vendor_documents enable row level security;
alter table public.vendor_decisions enable row level security;
alter table public.vendor_followers enable row level security;
alter table public.saved_replies enable row level security;
alter table public.categories enable row level security;
alter table public.category_attributes enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.product_variants enable row level security;
alter table public.commission_rules enable row level security;

-- Approved stores are public (S26 shows verified business details). Applicants see their own.
create policy "Approved stores are public" on public.vendors
    for select to anon, authenticated
    using (status = 'approved' or owner_id = (select auth.uid())
           or private.is_vendor_member(id) or private.is_staff());
create policy "People start a store application" on public.vendors
    for insert to authenticated
    with check (owner_id = (select auth.uid()) and status = 'draft');
create policy "Owners and managers edit their store" on public.vendors
    for update to authenticated
    using (private.is_vendor_manager(id) or private.is_staff())
    with check (private.is_vendor_manager(id) or private.is_staff());

create policy "Members see their team" on public.vendor_members
    for select to authenticated
    using (user_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Managers manage the team" on public.vendor_members
    for all to authenticated
    using (private.is_vendor_manager(vendor_id) and role <> 'owner')
    with check (private.is_vendor_manager(vendor_id) and role <> 'owner');

create policy "Managers and reviewers see private details" on public.vendor_private
    for select to authenticated
    using (private.is_vendor_manager(vendor_id) or private.has_staff_role('reviewer'));
create policy "Managers add private details" on public.vendor_private
    for insert to authenticated with check (private.is_vendor_manager(vendor_id));
create policy "Managers edit private details" on public.vendor_private
    for update to authenticated
    using (private.is_vendor_manager(vendor_id)) with check (private.is_vendor_manager(vendor_id));

create policy "Managers and finance see the payout account" on public.vendor_payout_accounts
    for select to authenticated
    using (private.is_vendor_manager(vendor_id) or private.has_staff_role('finance'));

create policy "Members and reviewers see documents" on public.vendor_documents
    for select to authenticated
    using (private.is_vendor_member(vendor_id) or private.has_staff_role('reviewer'));
create policy "Members upload documents" on public.vendor_documents
    for insert to authenticated
    with check (private.is_vendor_manager(vendor_id) and status = 'pending');
create policy "Members remove pending documents" on public.vendor_documents
    for delete to authenticated
    using (private.is_vendor_manager(vendor_id) and status = 'pending');
create policy "Reviewers mark documents" on public.vendor_documents
    for update to authenticated
    using (private.has_staff_role('reviewer')) with check (private.has_staff_role('reviewer'));

create policy "Members and staff see decisions" on public.vendor_decisions
    for select to authenticated using (private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Reviewers decide" on public.vendor_decisions
    for insert to authenticated
    with check (private.has_staff_role('reviewer') and decided_by = (select auth.uid()));

create policy "People manage who they follow" on public.vendor_followers
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "Members use saved replies" on public.saved_replies
    for all to authenticated
    using (private.is_vendor_member(vendor_id)) with check (private.is_vendor_member(vendor_id));

create policy "Categories are public" on public.categories
    for select to anon, authenticated using (is_active or private.is_staff());
create policy "Admins manage categories" on public.categories
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

create policy "Category fields are public" on public.category_attributes
    for select to anon, authenticated using (true);
create policy "Admins manage category fields" on public.category_attributes
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

create policy "Live products are public" on public.products
    for select to anon, authenticated
    using ((status = 'live' and private.is_vendor_approved(vendor_id))
           or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Members add products" on public.products
    for insert to authenticated with check (private.is_vendor_member(vendor_id));
create policy "Members and reviewers edit products" on public.products
    for update to authenticated
    using (private.is_vendor_member(vendor_id) or private.has_staff_role('reviewer'))
    with check (private.is_vendor_member(vendor_id) or private.has_staff_role('reviewer'));
create policy "Members delete draft products" on public.products
    for delete to authenticated using (private.is_vendor_member(vendor_id) and status = 'draft');

create policy "Images follow their product" on public.product_images
    for select to anon, authenticated using (private.can_see_product(product_id));
create policy "Members manage images" on public.product_images
    for all to authenticated
    using (private.is_vendor_member(private.product_vendor(product_id)))
    with check (private.is_vendor_member(private.product_vendor(product_id)));

create policy "Variants follow their product" on public.product_variants
    for select to anon, authenticated using (private.can_see_product(product_id));
create policy "Members manage variants" on public.product_variants
    for all to authenticated
    using (private.is_vendor_member(private.product_vendor(product_id)))
    with check (private.is_vendor_member(private.product_vendor(product_id)));

create policy "Finance and admins see commission" on public.commission_rules
    for select to authenticated
    using (private.has_staff_role('finance') or private.is_vendor_member(vendor_id));
create policy "Admins set commission" on public.commission_rules
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

-- ---------------------------------------------------------------------------
-- Column grants
-- ---------------------------------------------------------------------------

revoke insert, update, delete on public.vendors, public.vendor_members, public.vendor_payout_accounts,
    public.vendor_documents, public.vendor_decisions, public.products, public.product_variants
    from anon, authenticated;
revoke all on public.vendor_private from anon;
revoke delete on public.vendor_private from authenticated;
revoke insert, update, delete on public.vendor_followers, public.saved_replies, public.categories,
    public.category_attributes, public.product_images, public.commission_rules from anon;

-- Vendors: everything they fill in; status only to submit (trigger checks). Ratings and dates are system-set.
grant insert (business_type, legal_name, registration_number, business_address,
              contact_email, store_name, slug, logo_path, banner_path, description,
              ship_from_country, returns_policy, return_window_days, handling_days)
    on public.vendors to authenticated;
grant update (status, business_type, legal_name, registration_number, business_address,
              contact_email, store_name, slug, logo_path, banner_path, description,
              ship_from_country, returns_policy, return_window_days, handling_days,
              shipping_zones, opening_hours, holiday_mode, holiday_message)
    on public.vendors to authenticated;

grant insert, update (role), delete on public.vendor_members to authenticated;

grant insert (vendor_id, kind, storage_path, file_name), delete on public.vendor_documents to authenticated;
grant update (status, checks, reviewer_note, reviewed_by, reviewed_at) on public.vendor_documents to authenticated;

grant insert (vendor_id, decision, reason, fields_to_fix, note) on public.vendor_decisions to authenticated;

grant insert (vendor_id, category_id, status, title, slug, brand, description, attributes, specifications, currency),
      delete
    on public.products to authenticated;
grant update (category_id, status, title, slug, brand, description, attributes, specifications, review_note)
    on public.products to authenticated;

grant insert (product_id, sku, options, price, compare_at_price, stock, low_stock_threshold, weight_grams,
              is_active, position),
      delete
    on public.product_variants to authenticated;
grant update (sku, options, price, compare_at_price, stock, low_stock_threshold, weight_grams, is_active, position)
    on public.product_variants to authenticated;

-- ---------------------------------------------------------------------------
-- Seed: the 12% default (decision 2026-12-23)
-- ---------------------------------------------------------------------------

insert into public.commission_rules (rate, note, created_by)
values (0.12, 'Default commission. Admins can override it per country, category and vendor.', null);

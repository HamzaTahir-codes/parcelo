-- Parcelo schema, part 3: shopping and orders.
-- S17 recently viewed, S27 wishlists, S28 stock alerts, S30–S39 cart and checkout, S40–S42 orders and
-- tracking, V16–V17 fulfilment, V20 coupons, P8 no double orders, P9 stock holds.
--
-- One order can hold parcels from several stores; each parcel moves through its stages on its own
-- (docs/design/JourneyOrder.dc.html). Vendors deliver and add a tracking number (decision 2026-12-23).
-- Orders, items, holds and redemptions are written only by the checkout Edge Function.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

create type public.order_status as enum ('pending_payment', 'payment_failed', 'placed', 'completed', 'cancelled');

create type public.parcel_status as enum (
    'awaiting_payment', 'new', 'accepted', 'packing', 'shipped', 'out_for_delivery', 'delivered', 'cancelled'
);

create type public.delivery_option as enum ('standard', 'express', 'pickup_point', 'time_slot');

create type public.coupon_kind as enum ('percent', 'fixed', 'free_delivery');

-- ---------------------------------------------------------------------------
-- Before buying
-- ---------------------------------------------------------------------------

-- S30, S31. Guests use an anonymous sign-in, so they have a cart too.
create table public.cart_items (
    id              uuid primary key default gen_random_uuid(),
    user_id         uuid not null default auth.uid() references auth.users (id) on delete cascade,
    variant_id      uuid not null references public.product_variants (id) on delete cascade,
    quantity        integer not null default 1 check (quantity between 1 and 99),
    saved_for_later boolean not null default false,
    added_at        timestamptz not null default now(),
    unique (user_id, variant_id)
);

-- S27: several lists, price drop alerts, sharing.
create table public.wishlists (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
    name        text not null default 'Saved',
    is_default  boolean not null default false,
    share_token uuid unique,
    created_at  timestamptz not null default now()
);
create unique index wishlists_one_default_idx on public.wishlists (user_id) where is_default;

create table public.wishlist_items (
    wishlist_id       uuid not null references public.wishlists (id) on delete cascade,
    product_id        uuid not null references public.products (id) on delete cascade,
    variant_id        uuid references public.product_variants (id) on delete set null,
    price_when_added  numeric(12,2),
    notify_price_drop boolean not null default true,
    added_at          timestamptz not null default now(),
    primary key (wishlist_id, product_id)
);
create index wishlist_items_product_idx on public.wishlist_items (product_id);

-- S28 back in stock (M12)
create table public.stock_alerts (
    user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
    variant_id  uuid not null references public.product_variants (id) on delete cascade,
    created_at  timestamptz not null default now(),
    notified_at timestamptz,
    primary key (user_id, variant_id)
);
create index stock_alerts_waiting_idx on public.stock_alerts (variant_id) where notified_at is null;

-- S17
create table public.recently_viewed (
    user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
    product_id uuid not null references public.products (id) on delete cascade,
    viewed_at  timestamptz not null default now(),
    primary key (user_id, product_id)
);
create index recently_viewed_user_idx on public.recently_viewed (user_id, viewed_at desc);

-- S33, V20. vendor_id null = a platform coupon.
create table public.coupons (
    id               uuid primary key default gen_random_uuid(),
    vendor_id        uuid references public.vendors (id) on delete cascade,
    code             text not null check (code = upper(code) and code ~ '^[A-Z0-9-]{3,32}$'),
    description      text,
    kind             public.coupon_kind not null,
    value            numeric(12,2) not null default 0 check (value >= 0),
    currency         char(3),     -- required for fixed amounts
    min_subtotal     numeric(12,2),
    starts_at        timestamptz not null default now(),
    ends_at          timestamptz,
    max_redemptions  integer,
    per_user_limit   integer not null default 1,
    redemption_count integer not null default 0,
    is_active        boolean not null default true,
    created_at       timestamptz not null default now(),
    check (kind <> 'percent' or value <= 100),
    check (kind <> 'fixed' or currency is not null),
    check (ends_at is null or ends_at > starts_at)
);
create unique index coupons_code_idx
    on public.coupons (coalesce(vendor_id, '00000000-0000-0000-0000-000000000000'::uuid), code);

-- ---------------------------------------------------------------------------
-- Orders
-- ---------------------------------------------------------------------------

create table public.orders (
    id                   uuid primary key default gen_random_uuid(),
    number               bigint generated always as identity (start with 100001) unique,  -- shown to people
    shopper_id           uuid not null references auth.users (id),
    status               public.order_status not null default 'pending_payment',
    idempotency_key      uuid not null unique,   -- P8: the app sends one per checkout attempt
    region_code          char(2) not null references public.regions (code),
    currency             char(3) not null,
    subtotal             numeric(12,2) not null,
    delivery_total       numeric(12,2) not null default 0,
    tax_total            numeric(12,2) not null default 0,
    discount_total       numeric(12,2) not null default 0,
    grand_total          numeric(12,2) not null,
    shipping_address     jsonb not null,   -- snapshot at checkout
    billing_address      jsonb,
    contact_email        text,
    contact_phone        text,
    payment_method       text,             -- card, apple_pay, google_pay, wallet, instalments
    payment_provider_ref text,
    payment_failure      text,             -- S38 reason shown to the shopper
    risk_score           numeric(5,2),     -- P16
    held_for_review      boolean not null default false,
    placed_at            timestamptz,
    cancelled_at         timestamptz,
    created_at           timestamptz not null default now(),
    updated_at           timestamptz not null default now(),
    check (grand_total >= 0)
);
create index orders_shopper_idx on public.orders (shopper_id, created_at desc);
create index orders_status_idx on public.orders (status, created_at desc);

-- One per store in the order.
create table public.parcels (
    id              uuid primary key default gen_random_uuid(),
    order_id        uuid not null references public.orders (id) on delete cascade,
    vendor_id       uuid not null references public.vendors (id),
    status          public.parcel_status not null default 'awaiting_payment',
    delivery_option public.delivery_option not null default 'standard',
    delivery_slot   tstzrange,
    delivery_fee    numeric(12,2) not null default 0,
    ship_to         jsonb not null,   -- what the vendor needs to send it; vendors never read orders
    carrier         text,
    tracking_number text,
    tracking_url    text,
    promised_from   date,
    promised_by     date,             -- S20 arrival date
    ship_by         timestamptz,      -- V16 late if not shipped by then (M17)
    accepted_at     timestamptz,
    shipped_at      timestamptz,
    delivered_at    timestamptz,
    cancelled_at    timestamptz,
    cancel_reason   text,
    created_at      timestamptz not null default now(),
    updated_at      timestamptz not null default now(),
    unique (order_id, vendor_id)
);
create index parcels_vendor_idx on public.parcels (vendor_id, status, created_at desc);
create index parcels_late_idx on public.parcels (ship_by) where status in ('new', 'accepted', 'packing');

-- S42 timeline. Added by trigger on every status change.
create table public.parcel_events (
    id         uuid primary key default gen_random_uuid(),
    parcel_id  uuid not null references public.parcels (id) on delete cascade,
    status     public.parcel_status not null,
    note       text,
    created_by uuid,
    created_at timestamptz not null default now()
);
create index parcel_events_parcel_idx on public.parcel_events (parcel_id, created_at);

create table public.order_items (
    id                uuid primary key default gen_random_uuid(),
    order_id          uuid not null references public.orders (id) on delete cascade,
    parcel_id         uuid not null references public.parcels (id) on delete cascade,
    product_id        uuid references public.products (id) on delete set null,
    variant_id        uuid references public.product_variants (id) on delete set null,
    product_title     text not null,   -- snapshots: the order reads the same if the listing changes
    variant_label     text,
    image_path        text,
    unit_price        numeric(12,2) not null check (unit_price >= 0),
    quantity          integer not null check (quantity > 0),
    discount          numeric(12,2) not null default 0,
    tax               numeric(12,2) not null default 0,
    line_total        numeric(12,2) not null,
    commission_rate   numeric(5,4) not null,   -- from commission_rate_for() at checkout
    commission_amount numeric(12,2) not null,
    created_at        timestamptz not null default now()
);
create index order_items_order_idx on public.order_items (order_id);
create index order_items_parcel_idx on public.order_items (parcel_id);
create index order_items_product_idx on public.order_items (product_id);

-- P9: stock held for 15 minutes once payment starts.
create table public.stock_holds (
    id          uuid primary key default gen_random_uuid(),
    variant_id  uuid not null references public.product_variants (id) on delete cascade,
    order_id    uuid not null references public.orders (id) on delete cascade,
    quantity    integer not null check (quantity > 0),
    expires_at  timestamptz not null,
    released_at timestamptz,
    created_at  timestamptz not null default now()
);
create index stock_holds_open_idx on public.stock_holds (expires_at) where released_at is null;

create table public.coupon_redemptions (
    coupon_id  uuid not null references public.coupons (id) on delete cascade,
    order_id   uuid not null references public.orders (id) on delete cascade,
    user_id    uuid not null references auth.users (id),
    amount     numeric(12,2) not null,
    created_at timestamptz not null default now(),
    primary key (coupon_id, order_id)
);
create index coupon_redemptions_user_idx on public.coupon_redemptions (coupon_id, user_id);

-- ---------------------------------------------------------------------------
-- Helper functions
-- ---------------------------------------------------------------------------

create function private.owns_order(target uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (select 1 from public.orders o where o.id = target and o.shopper_id = (select auth.uid()))
$$;

create function private.can_see_parcel(target uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.parcels p
        join public.orders o on o.id = p.order_id
        where p.id = target
          and (o.shopper_id = (select auth.uid())
               or private.is_vendor_member(p.vendor_id)
               or private.is_staff())
    )
$$;

create function private.owns_wishlist(target uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (select 1 from public.wishlists w where w.id = target and w.user_id = (select auth.uid()))
$$;

grant execute on all functions in schema private to anon, authenticated, service_role;

-- S27 sharing: anyone with the link sees the list, without listing everyone's lists.
create function public.shared_wishlist(token uuid)
returns table (name text, product_id uuid, variant_id uuid, added_at timestamptz)
language sql stable security definer
set search_path = ''
as $$
    select w.name, i.product_id, i.variant_id, i.added_at
      from public.wishlists w
      join public.wishlist_items i on i.wishlist_id = w.id
     where w.share_token = token
       and private.can_see_product(i.product_id)
$$;
grant execute on function public.shared_wishlist(uuid) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Trigger functions
-- ---------------------------------------------------------------------------

-- Vendors move a parcel forward (V17); the timeline gets an event for each step.
create function private.guard_parcel_status() returns trigger
language plpgsql
set search_path = ''
as $$
declare
    steps constant public.parcel_status[] =
        array['new', 'accepted', 'packing', 'shipped', 'out_for_delivery', 'delivered']::public.parcel_status[];
begin
    if new.status is distinct from old.status then
        if not private.is_trusted() then
            if new.status in ('awaiting_payment', 'cancelled') or old.status in ('awaiting_payment', 'delivered', 'cancelled')
               or array_position(steps, new.status) < array_position(steps, old.status) then
                raise exception 'A parcel can''t move from % to % here.', old.status, new.status
                    using errcode = '42501';
            end if;
        end if;
        if new.status = 'shipped' and coalesce(trim(new.tracking_number), '') = '' then
            raise exception 'Add a tracking number before marking the parcel shipped.' using errcode = '23514';
        end if;
        case new.status
            when 'accepted'  then new.accepted_at  = coalesce(new.accepted_at, now());
            when 'shipped'   then new.shipped_at   = coalesce(new.shipped_at, now());
            when 'delivered' then new.delivered_at = coalesce(new.delivered_at, now());
            when 'cancelled' then new.cancelled_at = coalesce(new.cancelled_at, now());
            else null;
        end case;
    end if;
    return new;
end;
$$;

create function private.log_parcel_event() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    if tg_op = 'INSERT' or new.status is distinct from old.status then
        insert into public.parcel_events (parcel_id, status, created_by)
        values (new.id, new.status, (select auth.uid()));
    end if;
    return null;
end;
$$;

-- When every parcel is delivered or cancelled, the order is complete.
create function private.complete_order() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    if new.status in ('delivered', 'cancelled') and new.status is distinct from old.status then
        update public.orders o
           set status = 'completed'
         where o.id = new.order_id
           and o.status = 'placed'
           and not exists (select 1 from public.parcels p
                            where p.order_id = o.id and p.status not in ('delivered', 'cancelled'));
    end if;
    return null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create trigger orders_updated_at before update on public.orders
    for each row execute function private.set_updated_at();
create trigger orders_audit after update on public.orders
    for each row when (old.status is distinct from new.status)
    execute function private.audit();

create trigger parcels_guard_status before update on public.parcels
    for each row execute function private.guard_parcel_status();
create trigger parcels_updated_at before update on public.parcels
    for each row execute function private.set_updated_at();
create trigger parcels_log_event after insert or update on public.parcels
    for each row execute function private.log_parcel_event();
create trigger parcels_complete_order after update on public.parcels
    for each row execute function private.complete_order();

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.cart_items enable row level security;
alter table public.wishlists enable row level security;
alter table public.wishlist_items enable row level security;
alter table public.stock_alerts enable row level security;
alter table public.recently_viewed enable row level security;
alter table public.coupons enable row level security;
alter table public.orders enable row level security;
alter table public.parcels enable row level security;
alter table public.parcel_events enable row level security;
alter table public.order_items enable row level security;
alter table public.stock_holds enable row level security;
alter table public.coupon_redemptions enable row level security;

create policy "People manage their own cart" on public.cart_items
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People manage their own wishlists" on public.wishlists
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People manage their own wishlist items" on public.wishlist_items
    for all to authenticated
    using (private.owns_wishlist(wishlist_id)) with check (private.owns_wishlist(wishlist_id));

create policy "People manage their own stock alerts" on public.stock_alerts
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People manage their own history" on public.recently_viewed
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Active coupons are visible so the cart can suggest the best one (S33).
create policy "Active coupons are visible" on public.coupons
    for select to anon, authenticated
    using ((is_active and now() >= starts_at and (ends_at is null or now() < ends_at))
           or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Managers create store coupons" on public.coupons
    for insert to authenticated
    with check ((vendor_id is not null and private.is_vendor_manager(vendor_id))
                or (vendor_id is null and private.is_admin()));
create policy "Managers edit store coupons" on public.coupons
    for update to authenticated
    using ((vendor_id is not null and private.is_vendor_manager(vendor_id)) or (vendor_id is null and private.is_admin()))
    with check ((vendor_id is not null and private.is_vendor_manager(vendor_id)) or (vendor_id is null and private.is_admin()));

create policy "Shoppers and staff see orders" on public.orders
    for select to authenticated using (shopper_id = (select auth.uid()) or private.is_staff());

create policy "Shoppers, the store and staff see a parcel" on public.parcels
    for select to authenticated
    using (private.owns_order(order_id) or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "The store and staff update a parcel" on public.parcels
    for update to authenticated
    using (private.is_vendor_member(vendor_id) or private.has_staff_role('support'))
    with check (private.is_vendor_member(vendor_id) or private.has_staff_role('support'));

create policy "Parcel events follow the parcel" on public.parcel_events
    for select to authenticated using (private.can_see_parcel(parcel_id));

create policy "Order items follow the parcel" on public.order_items
    for select to authenticated using (private.can_see_parcel(parcel_id));

create policy "Staff see stock holds" on public.stock_holds
    for select to authenticated using (private.is_staff());

create policy "People see their own redemptions" on public.coupon_redemptions
    for select to authenticated using (user_id = (select auth.uid()) or private.is_staff());

-- ---------------------------------------------------------------------------
-- Column grants
-- ---------------------------------------------------------------------------

revoke all on public.cart_items, public.wishlists, public.wishlist_items, public.stock_alerts,
    public.recently_viewed from anon;
revoke insert, update, delete on public.coupons, public.orders, public.parcels, public.parcel_events,
    public.order_items, public.stock_holds, public.coupon_redemptions from anon, authenticated;
revoke select on public.orders, public.parcels, public.parcel_events, public.order_items,
    public.stock_holds, public.coupon_redemptions from anon;

grant insert (vendor_id, code, description, kind, value, currency, min_subtotal, starts_at, ends_at,
              max_redemptions, per_user_limit, is_active)
    on public.coupons to authenticated;
grant update (description, value, min_subtotal, starts_at, ends_at, max_redemptions, per_user_limit, is_active)
    on public.coupons to authenticated;

-- V17: the store moves the parcel on and adds tracking. Money and addresses stay as checkout set them.
grant update (status, carrier, tracking_number, tracking_url, cancel_reason) on public.parcels to authenticated;

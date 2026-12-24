-- Parcelo schema, part 4: after the sale.
-- S43–S48 returns, refunds, reviews, chat, help; V18 vendor returns, V19 messages, V21 reviews;
-- A6 review moderation, A7 disputes; S29 reports.

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

create type public.return_reason as enum (
    'damaged', 'wrong_item', 'not_as_described', 'size_or_fit', 'changed_mind', 'other'
);
create type public.return_resolution as enum ('refund', 'exchange');
create type public.return_method as enum ('pickup', 'drop_off');
create type public.return_status as enum (
    'requested',    -- vendor answers within 24 hours
    'approved',
    'rejected',
    'in_transit',
    'received',     -- vendor inspects (V18)
    'refunded',
    'exchanged',
    'escalated',    -- no agreement: Parcelo decides (A7)
    'closed'
);

create type public.refund_status as enum ('pending', 'processing', 'sent', 'failed');

create type public.case_kind as enum ('help', 'dispute');
create type public.case_status as enum (
    'open', 'waiting_on_vendor', 'waiting_on_shopper', 'with_parcelo', 'resolved', 'closed'
);

create type public.review_status as enum ('visible', 'hidden', 'removed');
create type public.report_status as enum ('open', 'actioned', 'dismissed');

-- ---------------------------------------------------------------------------
-- Returns and refunds
-- ---------------------------------------------------------------------------

create table public.returns (
    id            uuid primary key default gen_random_uuid(),
    order_item_id uuid not null references public.order_items (id) on delete cascade,
    parcel_id     uuid not null references public.parcels (id) on delete cascade,
    shopper_id    uuid not null default auth.uid() references auth.users (id),
    vendor_id     uuid not null references public.vendors (id),
    quantity      integer not null default 1 check (quantity > 0),
    reason        public.return_reason not null,
    details       text,
    photo_paths   text[] not null default '{}',
    resolution    public.return_resolution not null default 'refund',
    method        public.return_method not null default 'drop_off',
    status        public.return_status not null default 'requested',
    vendor_note   text,
    respond_by    timestamptz not null default now() + interval '24 hours',
    created_at    timestamptz not null default now(),
    updated_at    timestamptz not null default now()
);
create index returns_shopper_idx on public.returns (shopper_id, created_at desc);
create index returns_vendor_idx on public.returns (vendor_id, status, created_at desc);

-- S44. Written by Edge Functions; the money comes from the vendor's next payout.
create table public.refunds (
    id           uuid primary key default gen_random_uuid(),
    order_id     uuid not null references public.orders (id) on delete cascade,
    return_id    uuid references public.returns (id) on delete set null,
    amount       numeric(12,2) not null check (amount > 0),
    currency     char(3) not null,
    status       public.refund_status not null default 'pending',
    method       text,
    provider_ref text,
    expected_at  date,
    sent_at      timestamptz,
    created_at   timestamptz not null default now(),
    updated_at   timestamptz not null default now()
);
create index refunds_order_idx on public.refunds (order_id);

-- ---------------------------------------------------------------------------
-- Help, disputes and chat
-- ---------------------------------------------------------------------------

-- S47, S48, A7. A dispute is a case Parcelo decides when the shopper and store don't agree.
create table public.support_cases (
    id              uuid primary key default gen_random_uuid(),
    number          bigint generated always as identity (start with 20001) unique,
    kind            public.case_kind not null default 'help',
    status          public.case_status not null default 'open',
    opened_by       uuid not null default auth.uid() references auth.users (id),
    vendor_id       uuid references public.vendors (id),
    order_id        uuid references public.orders (id) on delete set null,
    parcel_id       uuid references public.parcels (id) on delete set null,
    return_id       uuid references public.returns (id) on delete set null,
    topic           text,
    subject         text not null,
    assigned_to     uuid references auth.users (id) on delete set null,
    decision        text,
    decision_reason text,
    deadline_at     timestamptz,
    resolved_at     timestamptz,
    created_at      timestamptz not null default now(),
    updated_at      timestamptz not null default now()
);
create index support_cases_opened_by_idx on public.support_cases (opened_by, created_at desc);
create index support_cases_queue_idx on public.support_cases (status, deadline_at);
create index support_cases_vendor_idx on public.support_cases (vendor_id, status);

create table public.case_messages (
    id               uuid primary key default gen_random_uuid(),
    case_id          uuid not null references public.support_cases (id) on delete cascade,
    sender_id        uuid not null default auth.uid() references auth.users (id),
    body             text not null,
    attachment_paths text[] not null default '{}',
    is_internal      boolean not null default false,   -- staff notes, never shown to shopper or store
    created_at       timestamptz not null default now()
);
create index case_messages_case_idx on public.case_messages (case_id, created_at);

-- S46, V19: shopper and store, about an order or a product.
create table public.conversations (
    id              uuid primary key default gen_random_uuid(),
    shopper_id      uuid not null default auth.uid() references auth.users (id),
    vendor_id       uuid not null references public.vendors (id) on delete cascade,
    order_id        uuid references public.orders (id) on delete set null,
    product_id      uuid references public.products (id) on delete set null,
    last_message_at timestamptz,
    created_at      timestamptz not null default now()
);
create index conversations_shopper_idx on public.conversations (shopper_id, last_message_at desc);
create index conversations_vendor_idx on public.conversations (vendor_id, last_message_at desc);

create table public.messages (
    id               uuid primary key default gen_random_uuid(),
    conversation_id  uuid not null references public.conversations (id) on delete cascade,
    sender_id        uuid not null default auth.uid() references auth.users (id),
    body             text not null check (length(body) between 1 and 4000),
    attachment_paths text[] not null default '{}',
    read_at          timestamptz,
    created_at       timestamptz not null default now()
);
create index messages_conversation_idx on public.messages (conversation_id, created_at);

-- ---------------------------------------------------------------------------
-- Reviews and reports
-- ---------------------------------------------------------------------------

-- S22, S45, V21. One review per item bought; vendor_id, product_id and the name are set by trigger.
create table public.reviews (
    id                uuid primary key default gen_random_uuid(),
    order_item_id     uuid not null unique references public.order_items (id) on delete cascade,
    product_id        uuid not null references public.products (id) on delete cascade,
    vendor_id         uuid not null references public.vendors (id) on delete cascade,
    user_id           uuid not null default auth.uid() references auth.users (id) on delete cascade,
    reviewer_name     text,
    rating            smallint not null check (rating between 1 and 5),
    title             text,
    body              text,
    fit               text check (fit in ('small', 'true_to_size', 'large')),
    photo_paths       text[] not null default '{}',
    is_verified       boolean not null default true,
    status            public.review_status not null default 'visible',
    vendor_reply      text,
    vendor_replied_at timestamptz,
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now()
);
create index reviews_product_idx on public.reviews (product_id, created_at desc) where status = 'visible';
create index reviews_vendor_idx on public.reviews (vendor_id, created_at desc);

create table public.review_reports (
    id          uuid primary key default gen_random_uuid(),
    review_id   uuid not null references public.reviews (id) on delete cascade,
    reporter_id uuid not null default auth.uid() references auth.users (id),
    reason      text not null,
    status      public.report_status not null default 'open',
    resolved_by uuid references auth.users (id) on delete set null,
    resolved_at timestamptz,
    created_at  timestamptz not null default now(),
    unique (review_id, reporter_id)
);

-- S29 report a listing or a store
create table public.listing_reports (
    id          uuid primary key default gen_random_uuid(),
    product_id  uuid references public.products (id) on delete cascade,
    vendor_id   uuid references public.vendors (id) on delete cascade,
    reporter_id uuid not null default auth.uid() references auth.users (id),
    reason      text not null,
    details     text,
    status      public.report_status not null default 'open',
    resolved_by uuid references auth.users (id) on delete set null,
    resolved_at timestamptz,
    created_at  timestamptz not null default now(),
    check (product_id is not null or vendor_id is not null)
);

-- ---------------------------------------------------------------------------
-- Helper functions
-- ---------------------------------------------------------------------------

create function private.is_case_party(target uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.support_cases c
        where c.id = target
          and (c.opened_by = (select auth.uid())
               or (c.vendor_id is not null and private.is_vendor_member(c.vendor_id))
               or private.is_staff())
    )
$$;

create function private.is_conversation_party(target uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.conversations c
        where c.id = target
          and (c.shopper_id = (select auth.uid()) or private.is_vendor_member(c.vendor_id) or private.is_staff())
    )
$$;

grant execute on all functions in schema private to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Trigger functions
-- ---------------------------------------------------------------------------

-- A return is for an item the shopper bought, from a delivered parcel, inside the store's return window.
create function private.prepare_return() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    item record;
begin
    select i.id, i.parcel_id, i.quantity, p.vendor_id, p.status, p.delivered_at, o.shopper_id, v.return_window_days
      into item
      from public.order_items i
      join public.parcels p on p.id = i.parcel_id
      join public.orders o on o.id = i.order_id
      join public.vendors v on v.id = p.vendor_id
     where i.id = new.order_item_id;

    if item.id is null or (not private.is_trusted() and item.shopper_id <> (select auth.uid())) then
        raise exception 'This item isn''t in one of your orders.' using errcode = '42501';
    end if;
    if not private.is_trusted() then
        if item.status <> 'delivered' then
            raise exception 'Returns open once the parcel is delivered.' using errcode = '23514';
        end if;
        if item.delivered_at + make_interval(days => item.return_window_days) < now() then
            raise exception 'The return window for this item has closed.' using errcode = '23514';
        end if;
    end if;
    if new.quantity > item.quantity then
        raise exception 'You can return at most % of this item.', item.quantity using errcode = '23514';
    end if;

    new.parcel_id  = item.parcel_id;
    new.vendor_id  = item.vendor_id;
    new.shopper_id = item.shopper_id;
    return new;
end;
$$;

-- Stores approve, reject, receive and close. Escalating hands it to Parcelo. Refunds are Edge Functions.
create function private.guard_return_status() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.status is distinct from old.status and not private.is_trusted() then
        if private.is_vendor_member(old.vendor_id) then
            if not ((old.status = 'requested' and new.status in ('approved', 'rejected'))
                    or (old.status in ('approved', 'in_transit') and new.status = 'received')) then
                raise exception 'A store can''t move a return from % to %.', old.status, new.status
                    using errcode = '42501';
            end if;
        elsif old.shopper_id = (select auth.uid()) then
            if not ((old.status = 'rejected' and new.status = 'escalated')
                    or (old.status = 'approved' and new.status = 'in_transit')
                    or (old.status = 'requested' and new.status = 'closed')) then
                raise exception 'You can''t move a return from % to %.', old.status, new.status
                    using errcode = '42501';
            end if;
        else
            raise exception 'Not allowed.' using errcode = '42501';
        end if;
    end if;
    return new;
end;
$$;

-- Only verified buyers review, once per item, after delivery.
create function private.prepare_review() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    item record;
begin
    select i.id, i.product_id, p.vendor_id, p.status, o.shopper_id
      into item
      from public.order_items i
      join public.parcels p on p.id = i.parcel_id
      join public.orders o on o.id = i.order_id
     where i.id = new.order_item_id;

    if item.id is null or item.product_id is null
       or (not private.is_trusted() and item.shopper_id <> (select auth.uid())) then
        raise exception 'You can only review things you bought.' using errcode = '42501';
    end if;
    if item.status <> 'delivered' and not private.is_trusted() then
        raise exception 'You can review this once it is delivered.' using errcode = '23514';
    end if;

    new.product_id    = item.product_id;
    new.vendor_id     = item.vendor_id;
    new.user_id       = item.shopper_id;
    new.is_verified   = true;
    new.reviewer_name = (select split_part(coalesce(pr.full_name, ''), ' ', 1)
                           from public.profiles pr where pr.id = item.shopper_id);
    return new;
end;
$$;

-- The reviewer edits their words; the store only replies; moderators hide or remove.
create function private.guard_review_update() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if private.is_trusted() then
        return new;
    end if;
    if old.user_id = (select auth.uid()) then
        if new.vendor_reply is distinct from old.vendor_reply or new.status is distinct from old.status then
            raise exception 'Not allowed.' using errcode = '42501';
        end if;
    elsif private.is_vendor_member(old.vendor_id) then
        if (new.rating, new.title, new.body, new.fit, new.photo_paths, new.status)
           is distinct from (old.rating, old.title, old.body, old.fit, old.photo_paths, old.status) then
            raise exception 'A store can only reply to a review.' using errcode = '42501';
        end if;
        if new.vendor_reply is distinct from old.vendor_reply then
            new.vendor_replied_at = now();
        end if;
    else
        raise exception 'Not allowed.' using errcode = '42501';
    end if;
    return new;
end;
$$;

create function private.refresh_ratings() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    pid uuid = coalesce(new.product_id, old.product_id);
    vid uuid = coalesce(new.vendor_id, old.vendor_id);
begin
    update public.products p
       set rating_avg   = coalesce(s.avg, 0),
           rating_count = s.n
      from (select round(avg(r.rating), 2) as avg, count(*)::integer as n
              from public.reviews r where r.product_id = pid and r.status = 'visible') s
     where p.id = pid;

    update public.vendors v
       set rating_avg   = coalesce(s.avg, 0),
           rating_count = s.n
      from (select round(avg(r.rating), 2) as avg, count(*)::integer as n
              from public.reviews r where r.vendor_id = vid and r.status = 'visible') s
     where v.id = vid;
    return null;
end;
$$;

create function private.touch_conversation() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    update public.conversations set last_message_at = new.created_at where id = new.conversation_id;
    return null;
end;
$$;

-- Shoppers and stores can't post internal notes or speak as someone else.
create function private.guard_case_message() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.is_internal and not private.is_trusted() then
        raise exception 'Only staff can add internal notes.' using errcode = '42501';
    end if;
    return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create trigger returns_prepare before insert on public.returns
    for each row execute function private.prepare_return();
create trigger returns_guard_status before update on public.returns
    for each row execute function private.guard_return_status();
create trigger returns_updated_at before update on public.returns
    for each row execute function private.set_updated_at();
create trigger returns_audit after update on public.returns
    for each row when (old.status is distinct from new.status)
    execute function private.audit();

create trigger refunds_updated_at before update on public.refunds
    for each row execute function private.set_updated_at();
create trigger refunds_audit after insert or update on public.refunds
    for each row execute function private.audit();

create trigger support_cases_updated_at before update on public.support_cases
    for each row execute function private.set_updated_at();
create trigger support_cases_audit after update on public.support_cases
    for each row when (old.status is distinct from new.status or old.decision is distinct from new.decision)
    execute function private.audit();
create trigger case_messages_guard before insert on public.case_messages
    for each row execute function private.guard_case_message();

create trigger messages_touch after insert on public.messages
    for each row execute function private.touch_conversation();

create trigger reviews_prepare before insert on public.reviews
    for each row execute function private.prepare_review();
create trigger reviews_guard_update before update on public.reviews
    for each row execute function private.guard_review_update();
create trigger reviews_updated_at before update on public.reviews
    for each row execute function private.set_updated_at();
create trigger reviews_ratings after insert or update or delete on public.reviews
    for each row execute function private.refresh_ratings();

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.returns enable row level security;
alter table public.refunds enable row level security;
alter table public.support_cases enable row level security;
alter table public.case_messages enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.reviews enable row level security;
alter table public.review_reports enable row level security;
alter table public.listing_reports enable row level security;

create policy "Shoppers, the store and staff see a return" on public.returns
    for select to authenticated
    using (shopper_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Shoppers request returns" on public.returns
    for insert to authenticated with check (shopper_id = (select auth.uid()) and status = 'requested');
create policy "Shoppers, the store and support update a return" on public.returns
    for update to authenticated
    using (shopper_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.has_staff_role('support'))
    with check (shopper_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.has_staff_role('support'));

create policy "Shoppers, the store and staff see refunds" on public.refunds
    for select to authenticated
    using (private.owns_order(order_id) or private.is_staff()
           or exists (select 1 from public.returns r where r.id = return_id and private.is_vendor_member(r.vendor_id)));

create policy "Parties see a case" on public.support_cases
    for select to authenticated using (private.is_case_party(id));
create policy "People open cases" on public.support_cases
    for insert to authenticated
    with check (opened_by = (select auth.uid()) and status = 'open'
                and (order_id is null or private.owns_order(order_id) or private.is_staff()));
create policy "Support works cases" on public.support_cases
    for update to authenticated
    using (private.has_staff_role('support')) with check (private.has_staff_role('support'));

create policy "Parties read case messages" on public.case_messages
    for select to authenticated
    using (private.is_case_party(case_id) and (not is_internal or private.is_staff()));
create policy "Parties write case messages" on public.case_messages
    for insert to authenticated
    with check (private.is_case_party(case_id) and sender_id = (select auth.uid()));

create policy "Parties see conversations" on public.conversations
    for select to authenticated
    using (shopper_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Shoppers start conversations" on public.conversations
    for insert to authenticated
    with check (shopper_id = (select auth.uid()) and private.is_vendor_approved(vendor_id));

create policy "Parties read messages" on public.messages
    for select to authenticated using (private.is_conversation_party(conversation_id));
create policy "Parties send messages" on public.messages
    for insert to authenticated
    with check (private.is_conversation_party(conversation_id) and sender_id = (select auth.uid()));
create policy "Parties mark messages read" on public.messages
    for update to authenticated
    using (private.is_conversation_party(conversation_id) and sender_id <> (select auth.uid()))
    with check (private.is_conversation_party(conversation_id));

create policy "Visible reviews are public" on public.reviews
    for select to anon, authenticated
    using (status = 'visible' or user_id = (select auth.uid())
           or private.is_vendor_member(vendor_id) or private.is_staff());
create policy "Buyers write reviews" on public.reviews
    for insert to authenticated with check (user_id = (select auth.uid()));
create policy "Reviewers, stores and moderators update reviews" on public.reviews
    for update to authenticated
    using (user_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.has_staff_role('support'))
    with check (user_id = (select auth.uid()) or private.is_vendor_member(vendor_id) or private.has_staff_role('support'));
create policy "Reviewers delete their own review" on public.reviews
    for delete to authenticated using (user_id = (select auth.uid()));

create policy "People report reviews" on public.review_reports
    for insert to authenticated with check (reporter_id = (select auth.uid()));
create policy "Reporters and moderators see review reports" on public.review_reports
    for select to authenticated using (reporter_id = (select auth.uid()) or private.is_staff());
create policy "Moderators resolve review reports" on public.review_reports
    for update to authenticated using (private.has_staff_role('support')) with check (private.has_staff_role('support'));

create policy "People report listings" on public.listing_reports
    for insert to authenticated with check (reporter_id = (select auth.uid()));
create policy "Reporters and staff see listing reports" on public.listing_reports
    for select to authenticated using (reporter_id = (select auth.uid()) or private.is_staff());
create policy "Staff resolve listing reports" on public.listing_reports
    for update to authenticated using (private.is_staff()) with check (private.is_staff());

-- ---------------------------------------------------------------------------
-- Column grants
-- ---------------------------------------------------------------------------

revoke all on public.returns, public.refunds, public.support_cases, public.case_messages,
    public.conversations, public.messages, public.review_reports, public.listing_reports from anon;
revoke insert, update, delete on public.reviews from anon;
revoke insert, update, delete on public.returns, public.refunds, public.support_cases, public.case_messages,
    public.conversations, public.messages, public.reviews, public.review_reports, public.listing_reports
    from authenticated;

grant insert (order_item_id, quantity, reason, details, photo_paths, resolution, method) on public.returns to authenticated;
grant update (status, vendor_note) on public.returns to authenticated;

grant insert (kind, vendor_id, order_id, parcel_id, return_id, topic, subject) on public.support_cases to authenticated;
grant update (status, assigned_to, decision, decision_reason, deadline_at, resolved_at) on public.support_cases to authenticated;
grant insert (case_id, body, attachment_paths, is_internal) on public.case_messages to authenticated;

grant insert (vendor_id, order_id, product_id) on public.conversations to authenticated;
grant insert (conversation_id, body, attachment_paths) on public.messages to authenticated;
grant update (read_at) on public.messages to authenticated;

grant insert (order_item_id, rating, title, body, fit, photo_paths), delete on public.reviews to authenticated;
grant update (rating, title, body, fit, photo_paths, status, vendor_reply) on public.reviews to authenticated;

grant insert (review_id, reason) on public.review_reports to authenticated;
grant update (status, resolved_by, resolved_at) on public.review_reports to authenticated;
grant insert (product_id, vendor_id, reason, details) on public.listing_reports to authenticated;
grant update (status, resolved_by, resolved_at) on public.listing_reports to authenticated;

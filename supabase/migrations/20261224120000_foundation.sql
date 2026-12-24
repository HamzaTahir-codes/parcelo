-- Parcelo schema, part 1: foundation.
-- Regions and settings, profiles, staff roles, addresses, notifications.
-- Conventions (docs/database.md):
--   * Row-level security on every table. Client writes are limited further with column grants.
--   * Money is numeric(12,2) next to a char(3) ISO currency. Rates are numeric(5,4), 0.1200 = 12%.
--   * Anything that moves money or makes a final decision is written by Edge Functions (service role).

create extension if not exists pg_trgm with schema extensions;

-- Helper functions live here: not exposed through the Data API.
create schema if not exists private;
grant usage on schema private to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

-- Admin console roles (A18: least access per role). Shoppers and vendors have no row here.
create type public.staff_role as enum ('admin', 'reviewer', 'support', 'finance');

create type public.notification_kind as enum ('order', 'offer', 'account');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- Launch countries (Europe and the US, not all named yet). Admins add and switch them on.
create table public.regions (
    code             char(2) primary key check (code = upper(code)),
    name             text not null,
    currency         char(3) not null check (currency = upper(currency)),
    default_language text not null default 'en',
    is_active        boolean not null default false,
    created_at       timestamptz not null default now()
);

-- Platform settings (A19). Public ones (maintenance mode, minimum app version) are readable by the app.
create table public.app_settings (
    key         text primary key,
    value       jsonb not null,
    is_public   boolean not null default false,
    description text,
    updated_at  timestamptz not null default now(),
    updated_by  uuid references auth.users (id) on delete set null
);

-- One per auth user, created by trigger. Guests (S1) are anonymous auth users and get one too.
create table public.profiles (
    id                uuid primary key references auth.users (id) on delete cascade,
    full_name         text,
    phone             text,
    avatar_path       text,
    region_code       char(2) references public.regions (code),
    language          text,
    currency          char(3),
    marketing_consent boolean not null default false,
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now()
);

create table public.staff_roles (
    user_id    uuid not null references auth.users (id) on delete cascade,
    role       public.staff_role not null,
    granted_by uuid references auth.users (id) on delete set null,
    created_at timestamptz not null default now(),
    primary key (user_id, role)
);

-- S35, S51
create table public.addresses (
    id             uuid primary key default gen_random_uuid(),
    user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
    label          text,
    recipient_name text not null,
    phone          text,
    line1          text not null,
    line2          text,
    city           text not null,
    state          text,
    postal_code    text,
    country_code   char(2) not null,
    delivery_notes text,
    latitude       double precision,
    longitude      double precision,
    is_default     boolean not null default false,
    created_at     timestamptz not null default now(),
    updated_at     timestamptz not null default now()
);
create index addresses_user_idx on public.addresses (user_id);
create unique index addresses_one_default_idx on public.addresses (user_id) where is_default;

-- S55: channel choice per topic. Order and security messages always send, whatever is stored here.
create table public.notification_preferences (
    user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
    topic      text not null,
    push       boolean not null default true,
    email      boolean not null default true,
    sms        boolean not null default false,
    updated_at timestamptz not null default now(),
    primary key (user_id, topic)
);

-- S54 inbox. Written by Edge Functions when they send a message.
create table public.notifications (
    id         uuid primary key default gen_random_uuid(),
    user_id    uuid not null references auth.users (id) on delete cascade,
    kind       public.notification_kind not null,
    title      text not null,
    body       text,
    link       text,
    read_at    timestamptz,
    created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

-- Push tokens (Firebase Cloud Messaging on Android).
create table public.device_tokens (
    token      text primary key,
    user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
    platform   text not null check (platform in ('android', 'ios', 'windows', 'macos')),
    updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);

-- Who did what (A18). Written only by triggers and Edge Functions.
create table public.audit_log (
    id          bigint generated always as identity primary key,
    actor_id    uuid,
    action      text not null,
    entity_type text not null,
    entity_id   text,
    details     jsonb,
    created_at  timestamptz not null default now()
);
create index audit_log_entity_idx on public.audit_log (entity_type, entity_id);
create index audit_log_created_idx on public.audit_log (created_at desc);

-- ---------------------------------------------------------------------------
-- Helper functions
-- ---------------------------------------------------------------------------

-- The role in the caller's JWT: 'anon', 'authenticated' or 'service_role'. Empty in the SQL editor.
create function private.jwt_role() returns text
language sql stable
set search_path = ''
as $$
    select coalesce(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role', '')
$$;

create function private.has_staff_role(wanted public.staff_role) returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (
        select 1 from public.staff_roles r
        where r.user_id = (select auth.uid()) and (r.role = wanted or r.role = 'admin')
    )
$$;

create function private.is_staff() returns boolean
language sql stable security definer
set search_path = ''
as $$
    select exists (select 1 from public.staff_roles r where r.user_id = (select auth.uid()))
$$;

create function private.is_admin() returns boolean
language sql stable
set search_path = ''
as $$
    select private.has_staff_role('admin')
$$;

-- True for Edge Functions (service role), the SQL editor and staff: they may make any status change.
create function private.is_trusted() returns boolean
language sql stable
set search_path = ''
as $$
    select private.jwt_role() not in ('anon', 'authenticated') or private.is_staff()
$$;

grant execute on all functions in schema private to anon, authenticated, service_role;

create function private.set_updated_at() returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

-- Generic audit trigger: logs inserts, deletes and changed columns.
create function private.audit() returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
    changed jsonb;
    row_id  text;
begin
    if tg_op = 'UPDATE' then
        select jsonb_object_agg(n.key, jsonb_build_object('from', o.value, 'to', n.value))
          into changed
          from jsonb_each(to_jsonb(new)) n
          join jsonb_each(to_jsonb(old)) o using (key)
         where n.value is distinct from o.value and n.key <> 'updated_at';
        if changed is null then
            return new;
        end if;
    elsif tg_op = 'INSERT' then
        changed = to_jsonb(new);
    else
        changed = to_jsonb(old);
    end if;

    row_id = coalesce(to_jsonb(new), to_jsonb(old)) ->> coalesce(tg_argv[0], 'id');

    insert into public.audit_log (actor_id, action, entity_type, entity_id, details)
    values ((select auth.uid()), lower(tg_op), tg_table_name, row_id, changed);

    return coalesce(new, old);
end;
$$;

-- New auth user: create the profile.
create function private.handle_new_user() returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
    insert into public.profiles (id, full_name, phone)
    values (new.id, new.raw_user_meta_data ->> 'full_name', new.phone);
    return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

create trigger on_auth_user_created
    after insert on auth.users
    for each row execute function private.handle_new_user();

create trigger profiles_updated_at before update on public.profiles
    for each row execute function private.set_updated_at();
create trigger addresses_updated_at before update on public.addresses
    for each row execute function private.set_updated_at();
create trigger notification_preferences_updated_at before update on public.notification_preferences
    for each row execute function private.set_updated_at();
create trigger app_settings_updated_at before update on public.app_settings
    for each row execute function private.set_updated_at();

create trigger staff_roles_audit after insert or update or delete on public.staff_roles
    for each row execute function private.audit('user_id');
create trigger app_settings_audit after insert or update or delete on public.app_settings
    for each row execute function private.audit('key');
create trigger regions_audit after insert or update or delete on public.regions
    for each row execute function private.audit('code');

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.regions enable row level security;
alter table public.app_settings enable row level security;
alter table public.profiles enable row level security;
alter table public.staff_roles enable row level security;
alter table public.addresses enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.audit_log enable row level security;

create policy "Regions are public" on public.regions
    for select to anon, authenticated using (true);
create policy "Admins manage regions" on public.regions
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

create policy "Public settings are readable" on public.app_settings
    for select to anon, authenticated using (is_public or private.is_staff());
create policy "Admins manage settings" on public.app_settings
    for all to authenticated using (private.is_admin()) with check (private.is_admin());

create policy "People read their own profile" on public.profiles
    for select to authenticated using (id = (select auth.uid()) or private.is_staff());
create policy "People update their own profile" on public.profiles
    for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "People see their own roles" on public.staff_roles
    for select to authenticated using (user_id = (select auth.uid()) or private.is_admin());
create policy "Admins grant roles" on public.staff_roles
    for insert to authenticated with check (private.is_admin());
create policy "Admins remove roles" on public.staff_roles
    for delete to authenticated using (private.is_admin());

create policy "People manage their own addresses" on public.addresses
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People manage their own preferences" on public.notification_preferences
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People read their own notifications" on public.notifications
    for select to authenticated using (user_id = (select auth.uid()));
create policy "People mark their own notifications read" on public.notifications
    for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "People manage their own devices" on public.device_tokens
    for all to authenticated
    using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "Staff read the activity log" on public.audit_log
    for select to authenticated using (private.is_staff());

-- ---------------------------------------------------------------------------
-- Column grants: what a signed-in client may write
-- ---------------------------------------------------------------------------

revoke insert, update, delete on public.regions, public.app_settings, public.profiles, public.staff_roles,
    public.notifications, public.audit_log from anon, authenticated;
revoke all on public.addresses, public.notification_preferences, public.device_tokens from anon;

grant insert, update, delete on public.regions, public.app_settings to authenticated;   -- admins, by policy
grant insert, delete on public.staff_roles to authenticated;                            -- admins, by policy
grant update (full_name, phone, avatar_path, region_code, language, currency, marketing_consent)
    on public.profiles to authenticated;
grant update (read_at) on public.notifications to authenticated;

-- ---------------------------------------------------------------------------
-- Seed data
-- ---------------------------------------------------------------------------

insert into public.regions (code, name, currency, default_language, is_active)
values ('US', 'United States', 'USD', 'en', true);

insert into public.app_settings (key, value, is_public, description) values
    ('payout_hold_days',   '7',     false, 'Days after delivery before a vendor''s money can be paid out (decision 2026-12-23).'),
    ('stock_hold_minutes', '15',    false, 'Minutes stock is held once payment starts (P9).'),
    ('return_window_days', '30',    true,  'Default days a shopper has to start a return.'),
    ('vendor_reply_hours', '24',    false, 'Hours a vendor has to answer a return request.'),
    ('maintenance_mode',   'false', true,  'Shows the maintenance screen when true (P19).'),
    ('min_app_version',    '"1.0"', true,  'Older apps show the update-needed screen (P19).');

-- Parcelo schema, part 7: what the shopper app reads, in one call per screen.
-- S8 home, S9 categories, S11 typos, S14 results, S16 deals, S18–S21 product page, S29 report, S30 add to cart.
--
-- Every function runs as the caller (security invoker), so row-level security still decides what each
-- person sees. Results are JSON shaped for the app's models (Parcelo.App/Backend/Catalogue).

-- Product tiles: live products from approved stores, with their first photo.
create view public.product_cards with (security_invoker = true) as
select p.id,
       p.vendor_id,
       p.category_id,
       p.title,
       p.brand,
       p.currency,
       p.price_min,
       p.compare_at_max,
       p.in_stock,
       p.rating_avg,
       p.rating_count,
       p.sold_count,
       p.published_at,
       v.store_name,
       (select i.storage_path from public.product_images i
         where i.product_id = p.id order by i.position, i.created_at limit 1) as image_path
  from public.products p
  join public.vendors v on v.id = p.vendor_id
 where p.status = 'live' and v.status = 'approved';

revoke all on public.product_cards from anon, authenticated;
grant select on public.product_cards to anon, authenticated, service_role;

-- The fields every tile needs, as JSON.
-- Takes any row with product_cards' columns, as to_jsonb(row).
create function private.card_json(c jsonb) returns jsonb
language sql immutable
set search_path = ''
as $$
    select jsonb_build_object(
        'id', c->'id', 'title', c->'title', 'currency', c->'currency',
        'price', c->'price_min', 'compare_at', c->'compare_at_max',
        'in_stock', c->'in_stock', 'rating_avg', c->'rating_avg', 'rating_count', c->'rating_count',
        'store_name', c->'store_name', 'image_path', c->'image_path')
$$;
grant execute on function private.card_json(jsonb) to anon, authenticated, service_role;

-- S8: the deals strip, five category shortcuts, and products picked for the shopper.
-- Picks are best sellers for now; personal picks (S6 interests) come later.
create function public.home_feed(region char(2) default null) returns jsonb
language sql stable security invoker
set search_path = ''
as $$
    select jsonb_build_object(
        'deals', (
            select jsonb_build_object('title', h.title, 'payload', h.payload)
              from public.home_sections h
             where h.kind = 'deals_strip' and h.is_active
               and now() >= h.starts_at and (h.ends_at is null or now() < h.ends_at)
               and (h.region_code is null or h.region_code = region)
             order by h.region_code nulls last, h.position
             limit 1),
        'shortcuts', coalesce((
            select jsonb_agg(jsonb_build_object('id', c.id, 'parent_id', c.parent_id, 'name', c.name,
                                                'slug', c.slug, 'icon', c.icon, 'position', c.position)
                             order by c.position, c.name)
              from (select * from public.categories
                     where parent_id is null and is_active
                     order by position, name limit 5) c), '[]'::jsonb),
        'picked', coalesce((
            select jsonb_agg(private.card_json(to_jsonb(pc)) order by pc.sold_count desc, pc.rating_avg desc, pc.published_at desc)
              from (select * from public.product_cards
                     order by sold_count desc, rating_avg desc, published_at desc nulls last
                     limit 8) pc), '[]'::jsonb))
$$;

-- S9: every active category; the app builds the tree.
create function public.category_tree() returns jsonb
language sql stable security invoker
set search_path = ''
as $$
    select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'parent_id', c.parent_id, 'name', c.name,
                                                 'slug', c.slug, 'icon', c.icon, 'position', c.position)
                              order by c.position, c.name), '[]'::jsonb)
      from public.categories c
     where c.is_active
$$;

-- S11, S14, S16: search, a category with everything under it, or deals. Sort: best, price_asc, rating, newest.
-- Words are matched with full-text search; misspellings with trigram similarity.
create function public.search_products(
    query       text    default null,
    category    uuid    default null,
    deals_only  boolean default false,
    sort        text    default 'best',
    page_size   integer default 20,
    page_offset integer default 0
) returns jsonb
language sql stable security invoker
set search_path = ''
as $$
    with recursive
    words as (
        select nullif(trim(query), '') as q
    ),
    tsq as (
        select q, case when q is null then null else websearch_to_tsquery('simple'::regconfig, q) end as ts
          from words
    ),
    under(id) as (
        select category where category is not null
        union
        select c.id from public.categories c join under u on c.parent_id = u.id
    ),
    matched as (
        select pc.*,
               case when t.q is null then 0
                    else ts_rank(p.search, t.ts)
                         + extensions.word_similarity(t.q, pc.title)
                         + extensions.similarity(t.q, coalesce(pc.brand, '')) * 0.5
               end as score
          from public.product_cards pc
          join public.products p on p.id = pc.id
         cross join tsq t
         where (category is null or pc.category_id in (select id from under))
           and (not deals_only or pc.compare_at_max > pc.price_min)
           and (t.q is null
                or p.search @@ t.ts
                or extensions.word_similarity(t.q, pc.title) >= 0.5
                or extensions.word_similarity(t.q, coalesce(pc.brand, '')) >= 0.6)
    ),
    ranked as (
        select m.*,
               row_number() over (order by
                   case when sort = 'price_asc' then m.price_min end asc nulls last,
                   case when sort = 'rating' then m.rating_avg end desc,
                   case when sort = 'rating' then m.rating_count end desc,
                   case when sort = 'newest' then m.published_at end desc nulls last,
                   m.score desc, m.sold_count desc, m.rating_avg desc, m.id) as ord
          from matched m
    )
    select jsonb_build_object(
        'total', (select count(*) from matched),
        'items', coalesce((
            select jsonb_agg(private.card_json(to_jsonb(r)) order by r.ord)
              from ranked r
             where r.ord > greatest(page_offset, 0)
               and r.ord <= greatest(page_offset, 0) + least(greatest(page_size, 1), 50)), '[]'::jsonb))
$$;

-- S18–S21: one product with its store, photos and variants. Null when it isn't live.
create function public.product_detail(product uuid) returns jsonb
language sql stable security invoker
set search_path = ''
as $$
    select jsonb_build_object(
        'id', p.id, 'title', p.title, 'brand', p.brand, 'description', p.description,
        'specifications', p.specifications, 'attributes', p.attributes, 'currency', p.currency,
        'category_id', p.category_id, 'rating_avg', p.rating_avg, 'rating_count', p.rating_count,
        'store', jsonb_build_object(
            'id', v.id, 'name', v.store_name, 'slug', v.slug,
            'rating_avg', v.rating_avg, 'rating_count', v.rating_count,
            'return_window_days', v.return_window_days, 'handling_days', v.handling_days,
            'holiday_mode', v.holiday_mode, 'holiday_message', v.holiday_message),
        'images', coalesce((
            select jsonb_agg(jsonb_build_object('path', i.storage_path, 'alt', i.alt_text)
                             order by i.position, i.created_at)
              from public.product_images i where i.product_id = p.id), '[]'::jsonb),
        'variants', coalesce((
            select jsonb_agg(jsonb_build_object(
                       'id', pv.id, 'options', pv.options, 'price', pv.price,
                       'compare_at', pv.compare_at_price,
                       'available', greatest(pv.stock - pv.reserved, 0),
                       'low_stock_threshold', pv.low_stock_threshold)
                             order by pv.position, pv.created_at)
              from public.product_variants pv
             where pv.product_id = p.id and pv.is_active), '[]'::jsonb))
      from public.products p
      join public.vendors v on v.id = p.vendor_id
     where p.id = product and p.status = 'live' and v.status = 'approved'
$$;

-- Product page "Similar products": the same category, best sellers first.
create function public.similar_products(product uuid, page_size integer default 6) returns jsonb
language sql stable security invoker
set search_path = ''
as $$
    select coalesce(jsonb_agg(private.card_json(to_jsonb(pc)) order by pc.sold_count desc, pc.rating_avg desc), '[]'::jsonb)
      from (select c.* from public.product_cards c
             where c.id <> product
               and c.category_id = (select p.category_id from public.products p where p.id = product)
             order by c.sold_count desc, c.rating_avg desc
             limit least(greatest(page_size, 1), 20)) pc
$$;

-- S30: add to the cart, or take away (negative change, used by Undo). Returns the new quantity; 0 = removed.
create function public.change_cart_quantity(variant uuid, change integer) returns integer
language plpgsql security invoker
set search_path = ''
as $$
declare
    me      uuid = (select auth.uid());
    current integer;
    wanted  integer;
begin
    if me is null then
        raise exception 'Sign in to use the cart.' using errcode = '42501';
    end if;
    if not exists (select 1 from public.product_variants pv where pv.id = variant and pv.is_active) then
        raise exception 'This item isn''t available.' using errcode = 'P0002';
    end if;

    select ci.quantity into current
      from public.cart_items ci
     where ci.user_id = me and ci.variant_id = variant
       for update;

    wanted = least(coalesce(current, 0) + change, 99);
    if wanted <= 0 then
        delete from public.cart_items where user_id = me and variant_id = variant;
        return 0;
    elsif current is null then
        insert into public.cart_items (user_id, variant_id, quantity) values (me, variant, wanted);
    else
        update public.cart_items set quantity = wanted, saved_for_later = false
         where user_id = me and variant_id = variant;
    end if;
    return wanted;
end;
$$;

-- S29: report a listing. The store is looked up from the product.
create function public.report_listing(product uuid, reason text, details text default null) returns void
language sql security invoker
set search_path = ''
as $$
    insert into public.listing_reports (product_id, vendor_id, reason, details)
    select p.id, p.vendor_id, reason, details from public.products p where p.id = product
$$;

revoke execute on function public.change_cart_quantity(uuid, integer) from public, anon;
revoke execute on function public.report_listing(uuid, text, text) from public, anon;
grant execute on function public.change_cart_quantity(uuid, integer) to authenticated, service_role;
grant execute on function public.report_listing(uuid, text, text) to authenticated, service_role;

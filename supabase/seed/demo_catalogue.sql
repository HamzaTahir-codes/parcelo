-- Demo catalogue for testing the shopper screens by hand. Not a migration: run it once in the SQL Editor
-- after the migrations, and only on a test project. Running it again does nothing.
--
-- It makes the category tree, three approved stores owned by the first admin, 13 live products with
-- variants and stock, and the home deals strip. Names and prices come from docs/design (Main, Product,
-- SearchResults). Products have no photos: upload some to product-images/<store id>/<product id>/ and add
-- rows to product_images to try the gallery and pinch zoom.
--
-- To remove it: delete from public.vendors where slug in ('fieldhouse-goods', 'northwave-audio', 'kettle-row');

do $$
declare
    owner    uuid = (select user_id from public.staff_roles where role = 'admin' order by created_at limit 1);
    store    uuid;
    product  uuid;
    item     jsonb;
    stores   jsonb = '[
      {"slug": "fieldhouse-goods", "name": "Fieldhouse Goods", "legal": "Fieldhouse Goods LLC",
       "about": "Independent store for walking, running and slow mornings at home."},
      {"slug": "northwave-audio", "name": "Northwave Audio", "legal": "Northwave Audio Inc.",
       "about": "Headphones and speakers, tuned in Portland."},
      {"slug": "kettle-row", "name": "Kettle Row", "legal": "Kettle Row Ltd",
       "about": "Coffee, tea and the things around them."}
    ]';
    products jsonb = '[
      {"store": "fieldhouse-goods", "category": "running", "title": "Trailmark running shoes", "brand": "Trailmark",
       "sold": 1500, "rating": 4.6, "ratings": 1037,
       "description": "A light trail shoe with a grippy rubber sole and a woven upper that dries quickly. Best for gravel, park paths and daily runs.",
       "specs": [{"name": "Weight", "value": "248 g"}, {"name": "Drop", "value": "8 mm"}, {"name": "Upper", "value": "Recycled polyester"}],
       "variants": [
         {"sku": "TM-PINE-8",  "options": {"Size (US)": "8",  "Colour": "Pine"}, "price": 74, "compare_at": 92, "stock": 12},
         {"sku": "TM-PINE-9",  "options": {"Size (US)": "9",  "Colour": "Pine"}, "price": 74, "compare_at": 92, "stock": 9},
         {"sku": "TM-PINE-10", "options": {"Size (US)": "10", "Colour": "Pine"}, "price": 74, "compare_at": 92, "stock": 4},
         {"sku": "TM-PINE-11", "options": {"Size (US)": "11", "Colour": "Pine"}, "price": 74, "compare_at": 92, "stock": 0},
         {"sku": "TM-CLAY-8",  "options": {"Size (US)": "8",  "Colour": "Clay"}, "price": 74, "compare_at": 92, "stock": 6},
         {"sku": "TM-CLAY-9",  "options": {"Size (US)": "9",  "Colour": "Clay"}, "price": 74, "compare_at": 92, "stock": 7},
         {"sku": "TM-CLAY-10", "options": {"Size (US)": "10", "Colour": "Clay"}, "price": 74, "compare_at": 92, "stock": 2},
         {"sku": "TM-NAVY-9",  "options": {"Size (US)": "9",  "Colour": "Navy"}, "price": 74, "compare_at": 92, "stock": 5}]},
      {"store": "fieldhouse-goods", "category": "trail", "title": "Ridgeline trail shoes", "brand": "Trailmark",
       "sold": 410, "rating": 4.5, "ratings": 402,
       "description": "A sturdier trail shoe with a rock plate and deep lugs for steep, loose ground.",
       "specs": [{"name": "Weight", "value": "302 g"}, {"name": "Drop", "value": "6 mm"}],
       "variants": [
         {"sku": "RL-9",  "options": {"Size (US)": "9"},  "price": 81, "stock": 8},
         {"sku": "RL-10", "options": {"Size (US)": "10"}, "price": 81, "stock": 8}]},
      {"store": "fieldhouse-goods", "category": "walking", "title": "Meadow walking shoes", "brand": "Fieldhouse",
       "sold": 260, "rating": 4.3, "ratings": 228,
       "description": "Soft, roomy walking shoes with a cushioned footbed.",
       "variants": [
         {"sku": "MW-8", "options": {"Size (US)": "8"}, "price": 59, "stock": 10},
         {"sku": "MW-9", "options": {"Size (US)": "9"}, "price": 59, "stock": 10}]},
      {"store": "fieldhouse-goods", "category": "lighting", "title": "Ember table lamp", "brand": "Fieldhouse",
       "sold": 700, "rating": 4.5, "ratings": 612,
       "description": "A small ceramic lamp with a linen shade and a warm, dimmable bulb.",
       "specs": [{"name": "Height", "value": "38 cm"}, {"name": "Bulb", "value": "E26 LED, included"}],
       "variants": [{"sku": "EMBER-1", "options": {}, "price": 46.50, "stock": 20}]},
      {"store": "fieldhouse-goods", "category": "bedding", "title": "Knit blanket", "brand": "Fieldhouse",
       "sold": 380, "rating": 4.7, "ratings": 290,
       "description": "A heavy cotton knit throw, machine washable.",
       "variants": [
         {"sku": "KB-OAT",  "options": {"Colour": "Oat"},  "price": 58, "compare_at": 72, "stock": 15},
         {"sku": "KB-MOSS", "options": {"Colour": "Moss"}, "price": 58, "compare_at": 72, "stock": 3}]},
      {"store": "northwave-audio", "category": "headphones", "title": "Halo wireless headphones", "brand": "Northwave",
       "sold": 2600, "rating": 4.7, "ratings": 2184,
       "description": "Over-ear headphones with noise cancelling, 40 hours of battery and a soft protein-leather band.",
       "specs": [{"name": "Battery", "value": "40 hours"}, {"name": "Charging", "value": "USB-C, 10 min for 5 hours"}, {"name": "Weight", "value": "254 g"}],
       "variants": [
         {"sku": "HALO-BLK",  "options": {"Colour": "Black"}, "price": 89, "compare_at": 119, "stock": 40},
         {"sku": "HALO-SAND", "options": {"Colour": "Sand"},  "price": 89, "compare_at": 119, "stock": 18}]},
      {"store": "northwave-audio", "category": "headphones", "title": "Halo Lite on-ear", "brand": "Northwave",
       "sold": 520, "rating": 4.3, "ratings": 418,
       "description": "Light on-ear headphones that fold flat.",
       "variants": [{"sku": "HALOLITE-1", "options": {}, "price": 49, "stock": 25}]},
      {"store": "northwave-audio", "category": "headphones", "title": "Studio monitor headphones", "brand": "Northwave",
       "sold": 120, "rating": 4.8, "ratings": 96,
       "description": "Wired, flat-response headphones for mixing and long listening.",
       "variants": [{"sku": "STUDIO-1", "options": {}, "price": 132, "stock": 3}]},
      {"store": "northwave-audio", "category": "speakers", "title": "Pebble portable speaker", "brand": "Northwave",
       "sold": 900, "rating": 4.4, "ratings": 731,
       "description": "A pocket speaker that survives rain and drops, with 12 hours of play.",
       "variants": [
         {"sku": "PEB-SLATE", "options": {"Colour": "Slate"}, "price": 54, "stock": 30},
         {"sku": "PEB-CORAL", "options": {"Colour": "Coral"}, "price": 54, "stock": 12}]},
      {"store": "kettle-row", "category": "drinkware", "title": "Stoneware mug, set of 2", "brand": "Kettle Row",
       "sold": 410, "rating": 4.8, "ratings": 340,
       "description": "Two hand-glazed 350 ml mugs. Dishwasher safe.",
       "variants": [{"sku": "MUG-2", "options": {}, "price": 28, "stock": 50}]},
      {"store": "kettle-row", "category": "coffee-and-tea", "title": "Pour-over kettle", "brand": "Kettle Row",
       "sold": 640, "rating": 4.6, "ratings": 512,
       "description": "A gooseneck kettle with a thermometer in the lid, for slow, even pours.",
       "variants": [{"sku": "KETTLE-1", "options": {}, "price": 49, "compare_at": 65, "stock": 14}]},
      {"store": "kettle-row", "category": "coffee-and-tea", "title": "Kettle filter", "brand": "Kettle Row",
       "sold": 300, "rating": 4.4, "ratings": 120,
       "description": "A replacement limescale filter for the pour-over kettle.",
       "variants": [{"sku": "FILTER-1", "options": {}, "price": 9.50, "stock": 200}]},
      {"store": "kettle-row", "category": "skincare", "title": "Rose serum", "brand": "Kettle Row",
       "sold": 350, "rating": 4.5, "ratings": 208,
       "description": "A light rose-hip serum for dry skin. 30 ml.",
       "variants": [{"sku": "ROSE-30", "options": {}, "price": 24, "stock": 35}]}
    ]';
begin
    if owner is null then
        raise exception 'Make yourself an admin first (docs/database.md, "Applying them").';
    end if;
    if exists (select 1 from public.vendors where slug = 'fieldhouse-goods') then
        raise notice 'The demo catalogue is already there.';
        return;
    end if;

    -- Categories: top level in bottom-bar order, then the ones under them.
    insert into public.categories (name, slug, position) values
        ('Shoes', 'shoes', 1), ('Electronics', 'electronics', 2), ('Home', 'home', 3),
        ('Beauty', 'beauty', 4), ('Kitchen', 'kitchen', 5), ('Clothing', 'clothing', 6),
        ('Garden', 'garden', 7), ('Baby', 'baby', 8), ('Sports', 'sports', 9), ('Toys', 'toys', 10),
        ('Pets', 'pets', 11)
    on conflict (slug) do nothing;

    insert into public.categories (parent_id, name, slug, position)
    select (select id from public.categories where slug = s.parent), s.name, s.slug, s.position
      from (values
        ('shoes', 'Running', 'running', 1), ('shoes', 'Walking', 'walking', 2), ('shoes', 'Trail', 'trail', 3),
        ('electronics', 'Headphones', 'headphones', 1), ('electronics', 'Speakers', 'speakers', 2),
        ('electronics', 'Cameras', 'cameras', 3), ('electronics', 'Wearables', 'wearables', 4),
        ('electronics', 'Smart lights', 'smart-lights', 5), ('electronics', 'Small appliances', 'small-appliances', 6),
        ('home', 'Lighting', 'lighting', 1), ('home', 'Bedding', 'bedding', 2), ('home', 'Decor', 'decor', 3),
        ('kitchen', 'Drinkware', 'drinkware', 1), ('kitchen', 'Coffee and tea', 'coffee-and-tea', 2),
        ('kitchen', 'Cookware', 'cookware', 3),
        ('beauty', 'Skincare', 'skincare', 1), ('beauty', 'Hair', 'hair', 2), ('beauty', 'Makeup', 'makeup', 3)
      ) as s(parent, name, slug, position)
    on conflict (slug) do nothing;

    -- Stores, approved straight away (this runs as a trusted role).
    for item in select * from jsonb_array_elements(stores) loop
        insert into public.vendors (owner_id, business_type, legal_name, store_name, slug, description,
                                    contact_email, ship_from_country)
        values (owner, 'company', item->>'legal', item->>'name', item->>'slug', item->>'about',
                'hello@example.com', 'US')
        returning id into store;
        update public.vendors set status = 'approved' where id = store;
    end loop;

    -- Products: added as drafts with their variants, then put live.
    for item in select * from jsonb_array_elements(products) loop
        insert into public.products (vendor_id, category_id, title, brand, description, specifications, currency)
        values ((select id from public.vendors where slug = item->>'store'),
                (select id from public.categories where slug = item->>'category'),
                item->>'title', item->>'brand', item->>'description',
                coalesce(item->'specs', '[]'::jsonb), 'USD')
        returning id into product;

        insert into public.product_variants (product_id, sku, options, price, compare_at_price, stock, position)
        select product, v->>'sku', coalesce(v->'options', '{}'::jsonb), (v->>'price')::numeric,
               (v->>'compare_at')::numeric, (v->>'stock')::integer, n::integer
          from jsonb_array_elements(item->'variants') with ordinality as x(v, n);

        update public.products
           set status = 'live',
               sold_count = (item->>'sold')::integer,
               rating_avg = (item->>'rating')::numeric,
               rating_count = (item->>'ratings')::integer
         where id = product;
    end loop;

    insert into public.home_sections (kind, title, payload, position)
    values ('deals_strip', 'Winter deals, up to 40% off', '{"subtitle": "Ends Sunday at midnight"}', 0);
end;
$$;

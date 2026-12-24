-- Parcelo schema, part 6: file storage and live updates.
--
-- Buckets. The first folder in every path says who owns the file:
--   avatars/<user_id>/...                       public    S50
--   store-media/<vendor_id>/...                 public    V5 logo and banner
--   product-images/<vendor_id>/<product_id>/... public    S18, V12
--   review-photos/<user_id>/...                 public    S22, S45
--   vendor-documents/<vendor_id>/...            private   V3, A3
--   return-photos/<user_id>/...                 private   S43
--   attachments/<user_id>/...                   private   S46, S48 chat and case files
-- Images are resized for each device before upload (P5).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
    ('avatars',          'avatars',          true,   2097152, array['image/jpeg', 'image/png', 'image/webp']),
    ('store-media',      'store-media',      true,   5242880, array['image/jpeg', 'image/png', 'image/webp']),
    ('product-images',   'product-images',   true,  10485760, array['image/jpeg', 'image/png', 'image/webp']),
    ('review-photos',    'review-photos',    true,   5242880, array['image/jpeg', 'image/png', 'image/webp']),
    ('vendor-documents', 'vendor-documents', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']),
    ('return-photos',    'return-photos',    false,  5242880, array['image/jpeg', 'image/png', 'image/webp']),
    ('attachments',      'attachments',      false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']);

-- The owner folder as a uuid, or null when it isn't one.
create function private.folder_owner(object_name text) returns uuid
language sql stable
set search_path = ''
as $$
    select case
        when (storage.foldername(object_name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then (storage.foldername(object_name))[1]::uuid
    end
$$;
grant execute on function private.folder_owner(text) to anon, authenticated, service_role;

-- Files people own themselves
create policy "People upload to their own folder" on storage.objects
    for insert to authenticated
    with check (bucket_id in ('avatars', 'review-photos', 'return-photos', 'attachments')
                and private.folder_owner(name) = (select auth.uid()));
create policy "People change their own files" on storage.objects
    for update to authenticated
    using (bucket_id in ('avatars', 'review-photos', 'return-photos', 'attachments')
           and private.folder_owner(name) = (select auth.uid()));
create policy "People delete their own files" on storage.objects
    for delete to authenticated
    using (bucket_id in ('avatars', 'review-photos', 'return-photos', 'attachments')
           and private.folder_owner(name) = (select auth.uid()));
-- Public files are served by URL to anyone; these rules cover listing, overwriting (upsert) and private files.
create policy "People read their own files" on storage.objects
    for select to authenticated
    using (bucket_id in ('avatars', 'review-photos', 'return-photos', 'attachments')
           and (private.folder_owner(name) = (select auth.uid()) or private.is_staff()));

-- Files a store owns
create policy "Store members upload store files" on storage.objects
    for insert to authenticated
    with check (bucket_id in ('store-media', 'product-images', 'vendor-documents')
                and private.is_vendor_member(private.folder_owner(name)));
create policy "Store members change store files" on storage.objects
    for update to authenticated
    using (bucket_id in ('store-media', 'product-images', 'vendor-documents')
           and private.is_vendor_member(private.folder_owner(name)));
create policy "Store members delete store files" on storage.objects
    for delete to authenticated
    using (bucket_id in ('store-media', 'product-images', 'vendor-documents')
           and private.is_vendor_member(private.folder_owner(name)));
create policy "Store members read store files" on storage.objects
    for select to authenticated
    using (bucket_id in ('store-media', 'product-images', 'vendor-documents')
           and private.is_vendor_member(private.folder_owner(name)));
create policy "Reviewers read vendor documents" on storage.objects
    for select to authenticated
    using (bucket_id = 'vendor-documents' and private.has_staff_role('reviewer'));

-- Stores see return photos for their own returns.
create policy "Stores read return photos for their returns" on storage.objects
    for select to authenticated
    using (bucket_id = 'return-photos'
           and exists (select 1 from public.returns r
                        where storage.objects.name = any (r.photo_paths)
                          and private.is_vendor_member(r.vendor_id)));

-- Live updates (S42 tracking, S46 chat, S54 inbox, V16 new orders). RLS still applies to what each person receives.
alter publication supabase_realtime add table public.messages, public.parcels, public.notifications;

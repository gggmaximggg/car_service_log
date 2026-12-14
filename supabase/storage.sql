insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('journal', 'journal', false, 5242880, array['image/jpeg','image/png'])
on conflict (id) do nothing;

-- Firebase ID tokens without a role claim use the anon Postgres role.
-- Both policies still require the verified Firebase issuer, audience and UID.
create policy "Read own journal photos" on storage.objects
for select to anon, authenticated using (
  bucket_id = 'journal'
  and (auth.jwt() ->> 'iss') = 'https://securetoken.google.com/car-service-log-lab4-maksb'
  and (auth.jwt() ->> 'aud') = 'car-service-log-lab4-maksb'
  and (auth.jwt() ->> 'sub') = (storage.foldername(name))[1]
);
create policy "Upload own journal photos" on storage.objects
for insert to anon, authenticated with check (
  bucket_id = 'journal'
  and (auth.jwt() ->> 'iss') = 'https://securetoken.google.com/car-service-log-lab4-maksb'
  and (auth.jwt() ->> 'aud') = 'car-service-log-lab4-maksb'
  and (auth.jwt() ->> 'sub') = (storage.foldername(name))[1]
  and name ~ '^[a-zA-Z0-9_-]+/(dev|prod)/[0-9]+[.](jpeg|png)$'
);

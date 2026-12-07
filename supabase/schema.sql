-- CanvasCraft community backend bootstrap.
-- Run this in a NEW Supabase project before pointing the static site at it.
-- The deployed CanvasCraft project already has this schema configured.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (char_length(username) between 3 and 24),
  created_at timestamptz not null default now(),
  avatar_url text
);

create table if not exists public.artworks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 80),
  author_name text not null check (char_length(author_name) between 1 and 32),
  image_data text not null check (char_length(image_data) between 30 and 6500000),
  created_at timestamptz not null default now(),
  author_avatar_url text,
  thumbnail_data text
);

create index if not exists artworks_created_at_idx
  on public.artworks (created_at desc);

alter table public.profiles enable row level security;
alter table public.artworks enable row level security;

-- Keep Data API grants as narrow as the browser app requires.
revoke all on table public.profiles from anon, authenticated;
revoke all on table public.artworks from anon, authenticated;

grant select on table public.profiles to anon, authenticated;
grant insert, update on table public.profiles to authenticated;

grant select on table public.artworks to anon, authenticated;
grant insert, delete on table public.artworks to authenticated;
grant update (author_avatar_url, thumbnail_data) on table public.artworks to authenticated;

-- Remove policy definitions before recreating them so this file can be rerun.
drop policy if exists "Profiles are publicly readable" on public.profiles;
drop policy if exists "Users create own profile" on public.profiles;
drop policy if exists "Users update own profile" on public.profiles;
drop policy if exists "Public can view published artworks" on public.artworks;
drop policy if exists "Users with a profile picture can publish artworks" on public.artworks;
drop policy if exists "Users can delete their own artworks" on public.artworks;
drop policy if exists "Owners can add their profile picture to older artworks" on public.artworks;
drop policy if exists "Owners can backfill their own artwork thumbnails" on public.artworks;

create policy "Profiles are publicly readable"
  on public.profiles for select to public
  using (true);

create policy "Users create own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);

create policy "Users update own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy "Public can view published artworks"
  on public.artworks for select to public
  using (true);

create policy "Users with a profile picture can publish artworks"
  on public.artworks for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and p.avatar_url is not null
        and length(trim(p.avatar_url)) > 0
        and p.username = author_name
        and p.avatar_url = author_avatar_url
    )
  );

create policy "Users can delete their own artworks"
  on public.artworks for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Existing posts can receive an avatar snapshot after a user sets up a picture.
-- Column-level UPDATE is intentional: users cannot edit artwork contents or ownership.
create policy "Owners can backfill their own artwork thumbnails"
  on public.artworks for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Owners can add their profile picture to older artworks"
  on public.artworks for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and p.avatar_url is not null
        and p.avatar_url = author_avatar_url
    )
  );

-- Create the profile record automatically after an Auth user is created.
create or replace function public.handle_new_canvascraft_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  base_name text;
  chosen_name text;
begin
  base_name := coalesce(
    nullif(new.raw_user_meta_data ->> 'username', ''),
    split_part(coalesce(new.email, 'artist'), '@', 1)
  );
  base_name := regexp_replace(lower(base_name), '[^a-z0-9_]', '', 'g');
  base_name := left(base_name, 18);
  if char_length(base_name) < 3 then
    base_name := 'artist';
  end if;

  chosen_name := base_name;
  if exists (select 1 from public.profiles where username = chosen_name) then
    chosen_name := left(base_name, 13) || '_' || substr(replace(new.id::text, '-', ''), 1, 8);
  end if;

  insert into public.profiles (id, username)
  values (new.id, chosen_name)
  on conflict (id) do nothing;

  return new;
end;
$function$;

revoke all on function public.handle_new_canvascraft_user() from public, anon, authenticated;
drop trigger if exists on_canvascraft_auth_user_created on auth.users;
create trigger on_canvascraft_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_canvascraft_user();

-- Profile images are public so gallery pages and watermarks can display them.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-pictures',
  'profile-pictures',
  true,
  2097152,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Users can list their own profile picture objects" on storage.objects;
drop policy if exists "Users upload their own profile picture" on storage.objects;
drop policy if exists "Users update their own profile picture" on storage.objects;
drop policy if exists "Users delete their own profile picture" on storage.objects;

create policy "Users can list their own profile picture objects"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'profile-pictures'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Users upload their own profile picture"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'profile-pictures'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
  );

create policy "Users update their own profile picture"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'profile-pictures'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'profile-pictures'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
  );

create policy "Users delete their own profile picture"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'profile-pictures'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

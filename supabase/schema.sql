-- CanvasCraft community schema. Run in a dedicated CanvasCraft Supabase project.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null check (char_length(username) between 3 and 24),
  display_name text,
  avatar_url text,
  bio text not null default '',
  created_at timestamptz not null default now()
);
create table if not exists public.artworks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 100),
  description text not null default '',
  image_path text not null,
  project_path text,
  visibility text not null default 'public' check (visibility in ('public','unlisted','private')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists artworks_public_created_idx on public.artworks (created_at desc) where visibility='public';
create index if not exists artworks_user_created_idx on public.artworks (user_id, created_at desc);
create table if not exists public.artwork_likes (
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (artwork_id,user_id)
);
create table if not exists public.artwork_comments (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
alter table public.artworks enable row level security;
alter table public.artwork_likes enable row level security;
alter table public.artwork_comments enable row level security;
create policy "Profiles are publicly readable" on public.profiles for select using (true);
create policy "Users create own profile" on public.profiles for insert to authenticated with check ((select auth.uid())=id);
create policy "Users update own profile" on public.profiles for update to authenticated using ((select auth.uid())=id) with check ((select auth.uid())=id);
create policy "Public can view public artworks" on public.artworks for select using (visibility='public' or visibility='unlisted' or (select auth.uid())=user_id);
create policy "Users create own artworks" on public.artworks for insert to authenticated with check ((select auth.uid())=user_id);
create policy "Users update own artworks" on public.artworks for update to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy "Users delete own artworks" on public.artworks for delete to authenticated using ((select auth.uid())=user_id);
create policy "Likes are publicly readable" on public.artwork_likes for select using (true);
create policy "Authenticated users like as themselves" on public.artwork_likes for insert to authenticated with check ((select auth.uid())=user_id);
create policy "Users remove own likes" on public.artwork_likes for delete to authenticated using ((select auth.uid())=user_id);
create policy "Comments are publicly readable" on public.artwork_comments for select using (true);
create policy "Authenticated users comment as themselves" on public.artwork_comments for insert to authenticated with check ((select auth.uid())=user_id);
create policy "Users delete own comments" on public.artwork_comments for delete to authenticated using ((select auth.uid())=user_id);
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('artworks','artworks',true,20971520,array['image/png','image/jpeg','image/webp','application/json'])
on conflict (id) do nothing;
create policy "Artwork files are public" on storage.objects for select using (bucket_id='artworks');
create policy "Signed-in users upload to own folder" on storage.objects for insert to authenticated with check (bucket_id='artworks' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy "Users update own artwork files" on storage.objects for update to authenticated using (bucket_id='artworks' and (storage.foldername(name))[1]=(select auth.uid())::text) with check (bucket_id='artworks' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy "Users delete own artwork files" on storage.objects for delete to authenticated using (bucket_id='artworks' and (storage.foldername(name))[1]=(select auth.uid())::text);

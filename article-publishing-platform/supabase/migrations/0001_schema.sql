create extension if not exists "pgcrypto";

create sequence if not exists registration_seq;
create sequence if not exists article_seq;

create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  registration_id text unique not null,
  full_name text not null,
  email text unique not null,
  authentication_provider text not null default 'email',
  created_at timestamptz not null default now()
);

create table public.admin (
  id uuid primary key default gen_random_uuid(),
  email text unique not null,
  role text not null default 'admin',
  created_at timestamptz not null default now()
);

create table public.articles (
  id uuid primary key default gen_random_uuid(),
  article_id text unique not null,
  user_id uuid not null references public.users(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 300),
  abstract text not null,
  category text not null,
  keywords text[] not null default '{}',
  file_url text not null,  -- private storage path, never a public URL
  submission_status text not null default 'pending'
    check (submission_status in ('pending','approved','rejected')),
  admin_comments text,
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index on public.articles (user_id);
create index on public.articles (submission_status);
create index on public.users (registration_id);

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admin where email = auth.jwt() ->> 'email');
$$;

-- Human-readable IDs: USR-2026-000001 / ART-2026-000001
create or replace function public.set_article_id() returns trigger
language plpgsql as $$
begin
  new.article_id := 'ART-' || to_char(now(),'YYYY') || '-' || lpad(nextval('article_seq')::text, 6, '0');
  return new;
end $$;
create trigger trg_article_id before insert on public.articles
  for each row execute function public.set_article_id();

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.users (id, registration_id, full_name, email, authentication_provider)
  values (new.id,
    'USR-' || to_char(now(),'YYYY') || '-' || lpad(nextval('registration_seq')::text, 6, '0'),
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', split_part(new.email,'@',1)),
    new.email,
    coalesce(new.raw_app_meta_data ->> 'provider', 'email'));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

alter table public.users enable row level security;
alter table public.articles enable row level security;
alter table public.admin enable row level security;

create policy users_self on public.users for select using (id = auth.uid() or public.is_admin());
create policy users_admin_all on public.users for all using (public.is_admin());
create policy articles_own_select on public.articles for select using (user_id = auth.uid() or public.is_admin());
create policy articles_own_insert on public.articles for insert with check (user_id = auth.uid());
create policy articles_own_update on public.articles for update
  using (user_id = auth.uid() and submission_status = 'pending')
  with check (user_id = auth.uid() and submission_status = 'pending');
create policy articles_own_delete on public.articles for delete
  using (user_id = auth.uid() and submission_status = 'pending');
create policy articles_admin_update on public.articles for update using (public.is_admin());
create policy admin_read on public.admin for select using (public.is_admin());

-- Private bucket: 10 MB, PDF/DOCX only
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('articles','articles', false, 10485760,
  array['application/pdf','application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
on conflict (id) do nothing;

create policy storage_own_rw on storage.objects for all
  using (bucket_id = 'articles' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()))
  with check (bucket_id = 'articles' and (storage.foldername(name))[1] = auth.uid()::text);

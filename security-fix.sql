-- Run once in Supabase > SQL Editor, after schema.sql

-- Checks admin without the policy recursion on profiles
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

drop policy if exists "Admins can view all profiles" on public.profiles;
drop policy if exists "Admins can update any profile role" on public.profiles;
-- This one let any user make themselves admin
drop policy if exists "Users can update their own profile" on public.profiles;

create policy "Admins can view all profiles" on public.profiles
  for select using (public.is_admin());
create policy "Admins can update any profile role" on public.profiles
  for update using (public.is_admin());

-- Every new sign-up gets a normal user profile
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email) values (new.id, new.email)
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Backfill existing accounts
insert into public.profiles (id, email)
select id, email from auth.users where email is not null
on conflict (id) do nothing;

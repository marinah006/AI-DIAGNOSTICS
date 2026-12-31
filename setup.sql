-- Full setup for a new Supabase project. Run once in the SQL Editor.

-- TABLES
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  -- new sign-ups wait as 'user' until approved
  role text not null default 'user' check (role in ('user', 'staff', 'admin')),
  created_at timestamptz not null default now()
);

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  phone text not null,
  email text,
  created_at timestamptz not null default now()
);

create table public.devices (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers(id) on delete cascade,
  device_type text not null check (device_type in ('Laptop', 'Smartphone', 'Desktop PC', 'Tablet')),
  model text not null,
  serial_number text not null,
  created_at timestamptz not null default now()
);

create table public.job_cards (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers(id) on delete cascade,
  device_id uuid not null references public.devices(id) on delete cascade,
  symptoms text not null,
  status text not null default 'Received'
    check (status in ('Received', 'Diagnosed', 'In Repair', 'Quality Testing', 'Ready', 'Closed')),
  assigned_technician_id uuid references auth.users(id) on delete set null,
  technician_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.inventory (
  id uuid primary key default gen_random_uuid(),
  item_name text not null,
  compatible_devices text,
  stock_quantity int not null default 0 check (stock_quantity >= 0),
  cost_price numeric(10,2) not null default 0,
  selling_price numeric(10,2) not null default 0,
  reorder_level int not null default 2,
  supplier_name text,
  created_at timestamptz not null default now()
);

create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.job_cards(id) on delete cascade,
  labor_fee numeric(10,2) not null default 0,
  parts_fee numeric(10,2) not null default 0,
  total_amount numeric(10,2) not null default 0,
  payment_status text not null default 'Pending' check (payment_status in ('Pending', 'Paid', 'Cancelled')),
  paystack_ref text,
  created_at timestamptz not null default now()
);

create table public.diagnostics_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  device_category text not null,
  symptoms text not null,
  created_at timestamptz not null default now()
);

-- ROLE CHECKS
create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create function public.is_staff() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

-- PROFILE ON SIGN-UP
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email) values (new.id, coalesce(new.email, ''));
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

insert into public.profiles (id, email)
select id, coalesce(email, '') from auth.users;

create function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end $$;

create trigger job_cards_touch before update on public.job_cards
  for each row execute function public.touch_updated_at();

-- API ACCESS (nothing for signed-out visitors)
revoke all on public.profiles, public.customers, public.devices, public.job_cards,
  public.inventory, public.invoices, public.diagnostics_log from anon, authenticated;

grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update on public.customers, public.devices, public.job_cards to authenticated;
grant select, insert, update, delete on public.inventory to authenticated;
grant select, insert on public.invoices, public.diagnostics_log to authenticated;

-- ROW LEVEL SECURITY
alter table public.profiles enable row level security;
alter table public.customers enable row level security;
alter table public.devices enable row level security;
alter table public.job_cards enable row level security;
alter table public.inventory enable row level security;
alter table public.invoices enable row level security;
alter table public.diagnostics_log enable row level security;

create policy "read own or admin" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy "admin changes roles" on public.profiles for update to authenticated
  using (public.is_admin());

create policy "staff" on public.customers for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
create policy "staff" on public.devices for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
create policy "staff" on public.job_cards for all to authenticated
  using (public.is_staff()) with check (public.is_staff());

create policy "staff read" on public.inventory for select to authenticated
  using (public.is_staff());
create policy "admin manage" on public.inventory for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "staff read" on public.invoices for select to authenticated
  using (public.is_staff());
create policy "staff add" on public.invoices for insert to authenticated
  with check (public.is_staff());

create policy "log own" on public.diagnostics_log for insert to authenticated
  with check (user_id = auth.uid());
create policy "read own or admin" on public.diagnostics_log for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

-- SAMPLE STOCK
insert into public.inventory (item_name, compatible_devices, stock_quantity, cost_price, selling_price, reorder_level)
values
  ('iPhone 12 Battery (Original)', 'iPhone 12 / 12 Pro', 5, 2500, 4500, 2),
  ('Dell XPS 15 Charging Port IC', 'Dell XPS 15 Series', 8, 1200, 3000, 3),
  ('Samsung S21 Ultra Digitizer Assembly', 'Samsung S21 Ultra', 1, 9000, 15000, 2);

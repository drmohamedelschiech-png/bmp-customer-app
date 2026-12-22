-- =====================================================================
-- BMP Pharmacies — Supabase Schema Extensions, Storage & RLS Policies
-- Idempotent migration script. Safe to run in Supabase SQL Editor.
-- Existing tables respected: branches, products, inventory, orders,
-- order_items, notifications.
-- =====================================================================

-- 1. Staff & Admin Role Registry
create table if not exists public.bmp_staff (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text,
  role text not null check (role in ('admin', 'pharmacist', 'staff')) default 'pharmacist',
  branch_id uuid references public.branches(id) on delete set null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.bmp_staff enable row level security;

create or replace function public.is_bmp_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.bmp_staff s
    where s.user_id = auth.uid()
      and s.active = true
  );
$$;

create or replace function public.is_bmp_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.bmp_staff s
    where s.user_id = auth.uid()
      and s.active = true
      and s.role = 'admin'
  );
$$;

drop policy if exists "bmp_staff_self_read" on public.bmp_staff;
create policy "bmp_staff_self_read"
  on public.bmp_staff
  for select
  using (user_id = auth.uid() or public.is_bmp_admin());

drop policy if exists "bmp_staff_admin_manage" on public.bmp_staff;
create policy "bmp_staff_admin_manage"
  on public.bmp_staff
  for all
  using (public.is_bmp_admin())
  with check (public.is_bmp_admin());

-- 2. Customer Addresses
create table if not exists public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null default 'المنزل',
  recipient text not null,
  phone text not null,
  area text not null,
  street text not null,
  building text not null default '',
  floor text not null default '',
  apartment text not null default '',
  notes text not null default '',
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_customer_addresses_user_id
  on public.customer_addresses(user_id);

alter table public.customer_addresses enable row level security;

drop policy if exists "customer_addresses_owner_all" on public.customer_addresses;
create policy "customer_addresses_owner_all"
  on public.customer_addresses
  for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "customer_addresses_staff_read" on public.customer_addresses;
create policy "customer_addresses_staff_read"
  on public.customer_addresses
  for select
  using (public.is_bmp_staff());

-- 3. Prescriptions Table
create table if not exists public.prescriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  branch_id uuid not null references public.branches(id) on delete restrict,
  image_path text not null,
  customer_phone text not null default '',
  notes text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'reviewing', 'approved', 'prepared', 'rejected')),
  pharmacist_notes text not null default '',
  quoted_total numeric(12, 2),
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists idx_prescriptions_user_id on public.prescriptions(user_id);
create index if not exists idx_prescriptions_branch_status on public.prescriptions(branch_id, status);

alter table public.prescriptions enable row level security;

drop policy if exists "prescriptions_owner_insert" on public.prescriptions;
create policy "prescriptions_owner_insert"
  on public.prescriptions
  for insert
  with check (user_id = auth.uid());

drop policy if exists "prescriptions_owner_read" on public.prescriptions;
create policy "prescriptions_owner_read"
  on public.prescriptions
  for select
  using (user_id = auth.uid() or public.is_bmp_staff());

drop policy if exists "prescriptions_staff_update" on public.prescriptions;
create policy "prescriptions_staff_update"
  on public.prescriptions
  for update
  using (public.is_bmp_staff())
  with check (public.is_bmp_staff());

-- 4. Private Storage Bucket for Prescription Images
insert into storage.buckets (id, name, public)
values ('prescriptions', 'prescriptions', false)
on conflict (id) do nothing;

drop policy if exists "prescriptions_bucket_upload_own" on storage.objects;
create policy "prescriptions_bucket_upload_own"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'prescriptions'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "prescriptions_bucket_read_own_or_staff" on storage.objects;
create policy "prescriptions_bucket_read_own_or_staff"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'prescriptions'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_bmp_staff()
    )
  );

-- 5. Staff Write Policies for Existing Catalog & Inventory Tables
--    (Only applied if tables exist.)
do $$
begin
  if exists (select 1 from information_schema.tables where table_schema = 'public' and table_name = 'products') then
    execute 'drop policy if exists "products_staff_manage" on public.products';
    execute $p$
      create policy "products_staff_manage"
        on public.products
        for all
        using (public.is_bmp_staff())
        with check (public.is_bmp_staff())
    $p$;
  end if;

  if exists (select 1 from information_schema.tables where table_schema = 'public' and table_name = 'inventory') then
    execute 'drop policy if exists "inventory_staff_manage" on public.inventory';
    execute $p$
      create policy "inventory_staff_manage"
        on public.inventory
        for all
        using (public.is_bmp_staff())
        with check (public.is_bmp_staff())
    $p$;
  end if;

  if exists (select 1 from information_schema.tables where table_schema = 'public' and table_name = 'branches') then
    execute 'drop policy if exists "branches_admin_manage" on public.branches';
    execute $p$
      create policy "branches_admin_manage"
        on public.branches
        for all
        using (public.is_bmp_admin())
        with check (public.is_bmp_admin())
    $p$;
  end if;

  if exists (select 1 from information_schema.tables where table_schema = 'public' and table_name = 'notifications') then
    execute 'drop policy if exists "notifications_staff_insert" on public.notifications';
    execute $p$
      create policy "notifications_staff_insert"
        on public.notifications
        for insert
        with check (public.is_bmp_staff())
    $p$;
  end if;
end $$;

-- 6. Admin RPC: Read orders with items
create or replace function public.admin_get_orders(
  p_branch_id uuid default null,
  p_status text default null,
  p_limit int default 100
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_bmp_staff() then
    raise exception 'Unauthorized: staff access required';
  end if;

  select coalesce(jsonb_agg(row_json order by created_at desc), '[]'::jsonb)
  into v_result
  from (
    select
      o.created_at,
      jsonb_build_object(
        'id', o.id,
        'order_number', o.order_number,
        'user_id', o.user_id,
        'branch_id', o.branch_id,
        'status', o.status,
        'fulfillment', o.fulfillment,
        'payment_method', o.payment_method,
        'delivery_address', o.delivery_address,
        'subtotal', o.subtotal,
        'discount', o.discount,
        'delivery_fee', o.delivery_fee,
        'total', o.total,
        'notes', o.notes,
        'created_at', o.created_at,
        'items', coalesce((
          select jsonb_agg(jsonb_build_object(
            'product_id', oi.product_id,
            'product_name', oi.product_name,
            'quantity', oi.quantity,
            'unit_price', oi.unit_price,
            'line_total', oi.line_total
          ))
          from public.order_items oi
          where oi.order_id = o.id
        ), '[]'::jsonb)
      ) as row_json
    from public.orders o
    where (p_branch_id is null or o.branch_id = p_branch_id)
      and (p_status is null or p_status = '' or o.status = p_status)
    order by o.created_at desc
    limit greatest(1, least(coalesce(p_limit, 100), 500))
  ) t;

  return v_result;
end;
$$;

-- 7. Admin RPC: Update order status, discount, delivery fee & notify customer
create or replace function public.admin_update_order_status(
  p_order_id uuid,
  p_status text,
  p_discount numeric default null,
  p_delivery_fee numeric default null,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_order public.orders%rowtype;
  v_discount numeric;
  v_fee numeric;
  v_total numeric;
begin
  if not public.is_bmp_staff() then
    raise exception 'Unauthorized: staff access required';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Order not found';
  end if;

  v_discount := coalesce(p_discount, v_order.discount, 0);
  v_fee := coalesce(p_delivery_fee, v_order.delivery_fee, 0);
  v_total := greatest(0, coalesce(v_order.subtotal, 0) - v_discount + v_fee);

  update public.orders
  set
    status = p_status,
    discount = v_discount,
    delivery_fee = v_fee,
    total = v_total,
    notes = coalesce(p_notes, notes)
  where id = p_order_id
  returning * into v_order;

  -- Optional customer notification when status updates
  if exists (select 1 from information_schema.tables where table_schema = 'public' and table_name = 'notifications') then
    begin
      insert into public.notifications (user_id, title, body)
      values (
        v_order.user_id,
        'تحديث حالة الطلب #' || coalesce(v_order.order_number::text, left(v_order.id::text, 8)),
        'أصبحت حالة طلبك الآن: ' || p_status
      );
    exception when others then
      -- Ignore if notifications schema uses different column names
      null;
    end;
  end if;

  return to_jsonb(v_order);
end;
$$;

-- 8. How to promote your own account as BMP Admin (run AFTER creating account):
-- insert into public.bmp_staff (user_id, email, full_name, role, active)
-- select id, email, 'مدير صيدليات BMP', 'admin', true
-- from auth.users
-- where email = 'YOUR_ADMIN_EMAIL@example.com'
-- on conflict (user_id) do update set role = 'admin', active = true;

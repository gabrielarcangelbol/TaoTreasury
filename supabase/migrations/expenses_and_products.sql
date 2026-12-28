-- ============================================================================
-- Migration: expenses/investments + products catalog.
-- Additive only: nothing existing is changed or deleted. Safe to run twice.
-- Paste into Supabase -> SQL Editor -> New query -> Run.
-- Run it BEFORE using "Register Expense" or "Products" in the app.
-- (The app keeps working if you deploy first; those two buttons just won't save.)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Products catalog.
--    One row per product; colors/models live in "variants" for now (stock per
--    variant comes with the inventory phase).
--    opening_units / opening_invested_usd = what was bought BEFORE this app
--    existed. The app adds every expense linked to the product on top of that.
-- ----------------------------------------------------------------------------
create table if not exists products (
    id                    bigint generated always as identity primary key,
    name                  text not null unique,
    variants              text[] not null default '{}',
    code                  text,
    supplier              text,
    retail_price_usd      numeric(12,2),
    wholesale_price_usd   numeric(12,2),
    wholesale_min_qty     integer,
    opening_units         numeric(12,2) not null default 0,
    opening_invested_usd  numeric(14,2) not null default 0,
    active                boolean not null default true,
    notes                 text,
    created_at            timestamptz not null default now()
);

alter table products enable row level security;

-- Same rule as the ledger: logged-in users can read and add. They can also
-- EDIT products (prices change), but nobody can delete one from the app —
-- use the "active" flag to retire a product instead.
drop policy if exists "Authenticated read products" on products;
drop policy if exists "Authenticated insert products" on products;
drop policy if exists "Authenticated update products" on products;

create policy "Authenticated read products" on products
    for select to authenticated using (true);
create policy "Authenticated insert products" on products
    for insert to authenticated with check (true);
create policy "Authenticated update products" on products
    for update to authenticated using (true);

-- ----------------------------------------------------------------------------
-- 2. Allow a third record type in payments: 'expense'.
--    Drops whatever CHECK currently limits "type" (it only allows payment and
--    transfer), then adds the new one. Other checks are not touched.
-- ----------------------------------------------------------------------------
do $$
declare c record;
begin
    for c in
        select conname
        from pg_constraint
        where conrelid = 'public.payments'::regclass
          and contype = 'c'
          and pg_get_constraintdef(oid) ilike '%transfer%'
          and pg_get_constraintdef(oid) ilike '%payment%'
    loop
        execute format('alter table public.payments drop constraint %I', c.conname);
    end loop;
end $$;

alter table payments
    add constraint payments_type_check check (type in ('payment', 'transfer', 'expense'));

-- ----------------------------------------------------------------------------
-- 3. Expense columns (all optional, so payments and transfers are unaffected).
--    funded_by   : Gabriel / Jefferson = partner investment, Earnings = reinvested profit.
--    outside_app : true when a partner paid with his own money, so no account
--                  balance in the app goes down.
--    order_ref   : supplier order number (your "Order / ID" column).
--    product_id  : links a supplier/shipping cost to a catalog product.
--    quantity    : units bought (only on "Supplier payment" expenses).
-- ----------------------------------------------------------------------------
alter table payments add column if not exists category    text;
alter table payments add column if not exists payee       text;
alter table payments add column if not exists order_ref   text;
alter table payments add column if not exists funded_by   text;
alter table payments add column if not exists outside_app boolean not null default false;
alter table payments add column if not exists product_id  bigint references products(id);
alter table payments add column if not exists quantity    numeric(12,2);

alter table payments drop constraint if exists payments_funded_by_check;
alter table payments
    add constraint payments_funded_by_check
    check (funded_by is null or funded_by in ('Gabriel', 'Jefferson', 'Earnings'));

create index if not exists payments_product_id_idx on payments (product_id);

-- ----------------------------------------------------------------------------
-- Sanity check: should list the new columns and the 3 allowed types.
-- ----------------------------------------------------------------------------
select column_name, data_type
from information_schema.columns
where table_schema = 'public' and table_name = 'payments'
  and column_name in ('category', 'payee', 'order_ref', 'funded_by', 'outside_app', 'product_id', 'quantity')
order by column_name;

select conname, pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid = 'public.payments'::regclass and conname in ('payments_type_check', 'payments_funded_by_check');

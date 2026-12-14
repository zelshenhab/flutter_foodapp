-- 005: dashboard v2. Run once in Supabase → SQL editor. Safe to run again.
-- Everything here is optional for the app: until it is run the dashboard
-- simply can't save the new fields (it says so) and the app works as before.

-- 1) Promo codes: "only for a customer's first order".
alter table "Promo" add column if not exists "firstOrderOnly" boolean not null default false;

-- One usage row per order (the payment confirmation can arrive twice).
create unique index if not exists "PromoUsage_promo_order_key"
  on "PromoUsage" ("promoId", "orderId");

-- 2) App settings: minimum order, forced update, message to all customers.
alter table admin_settings add column if not exists minorder       integer not null default 0;
alter table admin_settings add column if not exists minappversion  text    not null default '';
alter table admin_settings add column if not exists broadcastid    integer not null default 0;
alter table admin_settings add column if not exists broadcasttitle text    not null default '';
alter table admin_settings add column if not exists broadcastbody  text    not null default '';

-- 3) Orders: when each status was set (shown in the order details).
alter table "Order" add column if not exists "statusHistory" jsonb not null default '[]'::jsonb;

-- 4) Menu: order of items inside a category (drag & drop in the dashboard).
alter table "MenuItem" add column if not exists position integer;

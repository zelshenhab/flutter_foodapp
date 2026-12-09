-- 002: "Sold out today" for menu items + safer loyalty points.
-- Safe to run more than once.

-- 1) Sold out: the item stays in the menu but can't be ordered until this time.
alter table "MenuItem" add column if not exists "soldOutUntil" timestamptz;

-- 2) Loyalty: allow the new transaction types (admin_adjustment, earned_reversed,
--    redeemed_refund). If "type" is limited by a CHECK constraint, drop it;
--    if it is an enum, add the new values.
do $$
declare
  r record;
  t text;
begin
  for r in
    select conname from pg_constraint
    where conrelid = '"LoyaltyTransaction"'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%type%'
  loop
    execute format('alter table "LoyaltyTransaction" drop constraint %I', r.conname);
  end loop;

  select c.udt_name into t
  from information_schema.columns c
  join pg_type pt on pt.typname = c.udt_name and pt.typtype = 'e'
  where c.table_name = 'LoyaltyTransaction' and c.column_name = 'type';

  if t is not null then
    execute format('alter type %I add value if not exists %L', t, 'admin_adjustment');
    execute format('alter type %I add value if not exists %L', t, 'earned_reversed');
    execute format('alter type %I add value if not exists %L', t, 'redeemed_refund');
  end if;
end $$;

-- 3) One transaction of each kind per order: makes "points twice for the
--    same order" impossible even if two requests race.
create unique index if not exists "LoyaltyTransaction_type_order_key"
  on "LoyaltyTransaction" (type, referenceid)
  where referenceid is not null;

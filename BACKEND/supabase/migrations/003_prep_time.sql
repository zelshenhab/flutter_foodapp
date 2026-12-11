-- 003: typical preparation time (minutes) shown to the customer after payment.
-- 0 = don't show a time. Safe to run more than once.
alter table admin_settings add column if not exists prepminutes integer not null default 0;

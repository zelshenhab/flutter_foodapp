-- 004: opening hours per branch + "closed now" switch.
-- Run once in Supabase → SQL editor. Safe to run again.
alter table "Branch" add column if not exists "openTime"    text;         -- 'HH:MM' (Kazan time)
alter table "Branch" add column if not exists "closeTime"   text;         -- 'HH:MM'; earlier than openTime = past midnight
alter table "Branch" add column if not exists "closedUntil" timestamptz;  -- closed by hand until this moment

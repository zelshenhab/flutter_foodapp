-- Admin dashboard: run once in Supabase → SQL editor. Safe to run again.

-- 1) Branches (the app used to have them hard-coded)
create table if not exists "Branch" (
  id          bigserial primary key,
  code        text not null unique,          -- id the app stores as "selected branch"
  name        text not null,
  street      text not null,
  city        text default 'Казань',
  phone       text,
  hours       text,
  "isActive"  boolean not null default true,
  position    integer not null default 0,
  "createdAt" timestamptz not null default now()
);

insert into "Branch" (code, name, street, position) values
  ('moskovsky',  'Московский рынок', 'ул. Шамиля Усманова 1', 0),
  ('art_center', 'ТЦ АРТ Центр',     'ул. Николая Ершова 62', 1),
  ('vesna_mall', 'ТЦ Весна Молл',    'ул. Азата Аббасова 4',  2)
on conflict (code) do nothing;

-- 2) Support tickets (the app's support form now really sends them)
create table if not exists "SupportTicket" (
  id          bigserial primary key,
  "userId"    integer references "User"(id) on delete set null,
  email       text,
  name        text,
  topic       text not null default 'other',
  "orderId"   text,
  status      text not null default 'open',
  messages    jsonb not null default '[]'::jsonb,
  "createdAt" timestamptz not null default now(),
  "updatedAt" timestamptz not null default now()
);
create index if not exists "SupportTicket_status_idx" on "SupportTicket"(status, "updatedAt" desc);

-- 3) App settings (single row, id = 1)
create table if not exists admin_settings (
  id integer primary key default 1,
  "notifyAdmins"       boolean default true,
  "testMode"           boolean default false,
  "supportEmail"       text default '',
  "restaurantEmail"    text default '',
  "businessHours"      text default '',
  "maintenanceMode"    boolean default false,
  "maintenanceMessage" text default ''
);
alter table admin_settings add column if not exists "supportPhone" text default '';
alter table admin_settings add column if not exists announcement   text default '';
insert into admin_settings (id) values (1) on conflict (id) do nothing;
-- Start with the contacts the app already shows
update admin_settings set "supportEmail" = 'adam.nd.evee@gmail.com' where id = 1 and coalesce("supportEmail", '') = '';
update admin_settings set "supportPhone" = '+7 (987) 291-33-66'     where id = 1 and coalesce("supportPhone", '') = '';

-- 4) Loyalty: configurable welcome bonus
alter table "LoyaltySettings" add column if not exists welcomebonus integer default 100;

-- 5) Admin access: roles + blocking
alter table "User" add column if not exists role    text default 'customer';
alter table "User" add column if not exists blocked boolean default false;

-- Give yourself admin access (change the e-mail):
-- update "User" set role = 'admin' where email = 'you@example.com';

-- These tables are only reached through the backend (service key). Keep the
-- public anon key out of them:
alter table "Branch"        enable row level security;
alter table "SupportTicket" enable row level security;
alter table admin_settings  enable row level security;

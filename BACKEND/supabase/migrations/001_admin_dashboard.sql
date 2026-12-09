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

-- 3) App settings (single row, id = 1). This table already existed with
--    lower-case column names, so keep that style.
create table if not exists admin_settings (id integer primary key default 1);
alter table admin_settings add column if not exists notifyadmins       boolean default true;
alter table admin_settings add column if not exists testmode           boolean default false;
alter table admin_settings add column if not exists supportemail       text default '';
alter table admin_settings add column if not exists restaurantemail    text default '';
alter table admin_settings add column if not exists businesshours      text default '';
alter table admin_settings add column if not exists maintenancemode    boolean default false;
alter table admin_settings add column if not exists maintenancemessage text default '';
alter table admin_settings add column if not exists supportphone       text default '';
alter table admin_settings add column if not exists announcement       text default '';
insert into admin_settings (id) values (1) on conflict (id) do nothing;
-- Start with the contacts the app already shows
update admin_settings set supportemail = 'adam.nd.evee@gmail.com' where id = 1 and coalesce(supportemail, '') = '';
update admin_settings set supportphone = '+7 (987) 291-33-66'     where id = 1 and coalesce(supportphone, '') = '';

-- 4) Loyalty: configurable welcome bonus
alter table "LoyaltySettings" add column if not exists welcomebonus integer default 100;

-- 5) Customer roles (label only) + blocking
alter table "User" add column if not exists role    text default 'customer';
alter table "User" add column if not exists blocked boolean default false;

-- These tables are only reached through the backend (service key). Keep the
-- public anon key out of them:
alter table "Branch"        enable row level security;
alter table "SupportTicket" enable row level security;
alter table admin_settings  enable row level security;

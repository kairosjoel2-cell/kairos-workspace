-- KAIROS Creative Market: initial database schema
-- Apply only to a dedicated project after reviewing the target Supabase project.
create extension if not exists pgcrypto;

create type public.market_profile_role as enum ('customer','creator','admin');
create type public.service_status as enum ('draft','published','paused');
create type public.request_status as enum ('requested','accepted','declined','in_progress','delivered','completed','cancelled');

create table public.market_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(btrim(display_name)) between 2 and 80),
  avatar_url text,
  country text check (country is null or char_length(country) <= 80),
  role public.market_profile_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.creator_profiles (
  user_id uuid primary key references public.market_profiles(user_id) on delete cascade,
  headline text not null check (char_length(btrim(headline)) between 5 and 120),
  bio text not null check (char_length(btrim(bio)) between 20 and 1800),
  skills text[] not null default '{}',
  portfolio_url text,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.market_services (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.market_profiles(user_id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 8 and 120),
  category text not null check (char_length(btrim(category)) between 2 and 60),
  description text not null check (char_length(btrim(description)) between 30 and 2500),
  cover_url text,
  price_amount numeric(12,2) not null check (price_amount > 0),
  currency char(3) not null default 'USD',
  delivery_days integer not null check (delivery_days between 1 and 180),
  status public.service_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.project_requests (
  id uuid primary key default gen_random_uuid(),
  service_id uuid not null references public.market_services(id) on delete restrict,
  customer_id uuid not null references public.market_profiles(user_id) on delete restrict,
  creator_id uuid not null references public.market_profiles(user_id) on delete restrict,
  brief text not null check (char_length(btrim(brief)) between 20 and 3000),
  budget_amount numeric(12,2) check (budget_amount is null or budget_amount > 0),
  agreed_amount numeric(12,2) check (agreed_amount is null or agreed_amount > 0),
  currency char(3) not null default 'USD',
  requested_timeline text check (requested_timeline is null or char_length(requested_timeline) <= 100),
  status public.request_status not null default 'requested',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (customer_id <> creator_id)
);

create table public.saved_services (
  customer_id uuid not null references public.market_profiles(user_id) on delete cascade,
  service_id uuid not null references public.market_services(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (customer_id, service_id)
);

-- Private commission ledger. No browser role receives access to this table.
create table public.commission_ledger (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null unique references public.project_requests(id) on delete restrict,
  gross_amount numeric(12,2) not null check (gross_amount > 0),
  currency char(3) not null,
  commission_rate numeric(5,4) not null default 0.1000 check (commission_rate between 0 and 1),
  commission_amount numeric(12,2) generated always as (round(gross_amount * commission_rate, 2)) stored,
  settlement_status text not null default 'pending' check (settlement_status in ('pending','settled','waived')),
  settled_at timestamptz,
  created_at timestamptz not null default now()
);

create index market_services_creator_idx on public.market_services(creator_id);
create index market_services_discovery_idx on public.market_services(status, category, created_at desc);
create index project_requests_customer_idx on public.project_requests(customer_id, created_at desc);
create index project_requests_creator_idx on public.project_requests(creator_id, created_at desc);

create or replace function public.set_market_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.prevent_market_role_escalation()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.role is distinct from old.role
    and current_user not in ('postgres','service_role','supabase_admin') then
    raise exception 'Profile roles can only be changed by platform administration';
  end if;
  return new;
end;
$$;

create trigger market_profiles_role_guard before update on public.market_profiles
for each row execute function public.prevent_market_role_escalation();

create trigger market_profiles_updated_at before update on public.market_profiles
for each row execute function public.set_market_updated_at();
create trigger market_services_updated_at before update on public.market_services
for each row execute function public.set_market_updated_at();
create trigger project_requests_updated_at before update on public.project_requests
for each row execute function public.set_market_updated_at();

alter table public.market_profiles enable row level security;
alter table public.creator_profiles enable row level security;
alter table public.market_services enable row level security;
alter table public.project_requests enable row level security;
alter table public.saved_services enable row level security;
alter table public.commission_ledger enable row level security;

create policy "Creator profiles and own profile are discoverable"
on public.market_profiles for select to anon, authenticated
using (role = 'creator' or (select auth.uid()) = user_id);
create policy "Members create their own profile"
on public.market_profiles for insert to authenticated with check ((select auth.uid()) = user_id and role = 'customer');
create policy "Members update their own profile"
on public.market_profiles for update to authenticated
using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create policy "Creator profiles are public"
on public.creator_profiles for select to anon, authenticated using (true);
create policy "Creators manage their own profile"
on public.creator_profiles for insert to authenticated
with check (
  (select auth.uid()) = user_id
  and exists (select 1 from public.market_profiles p where p.user_id = public.creator_profiles.user_id and p.role in ('creator','admin'))
);
create policy "Creators update their own profile"
on public.creator_profiles for update to authenticated
using ((select auth.uid()) = user_id)
with check (
  (select auth.uid()) = user_id
  and exists (select 1 from public.market_profiles p where p.user_id = user_id and p.role = 'creator')
);

create policy "Published services are discoverable"
on public.market_services for select to anon, authenticated
using (status = 'published' or (select auth.uid()) = creator_id);
create policy "Creators add their own services"
on public.market_services for insert to authenticated
with check (
  (select auth.uid()) = creator_id
  and exists (select 1 from public.creator_profiles p where p.user_id = creator_id)
);
create policy "Creators update their own services"
on public.market_services for update to authenticated
using ((select auth.uid()) = creator_id) with check ((select auth.uid()) = creator_id);
create policy "Creators remove their own services"
on public.market_services for delete to authenticated
using ((select auth.uid()) = creator_id);

create policy "Request participants can read"
on public.project_requests for select to authenticated
using ((select auth.uid()) = customer_id or (select auth.uid()) = creator_id);
create policy "Customers create requests for published services"
on public.project_requests for insert to authenticated
with check (
  (select auth.uid()) = customer_id
  and exists (
    select 1 from public.market_services s
    where s.id = public.project_requests.service_id and s.creator_id = public.project_requests.creator_id and s.currency = public.project_requests.currency and s.status = 'published'
  )
);
create policy "Creators update requests sent to them"
on public.project_requests for update to authenticated
using ((select auth.uid()) = creator_id)
with check ((select auth.uid()) = creator_id);
create policy "Customers confirm delivered work"
on public.project_requests for update to authenticated
using ((select auth.uid()) = customer_id)
with check ((select auth.uid()) = customer_id);

create or replace function public.guard_project_request_transition()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.service_id is distinct from old.service_id
    or new.customer_id is distinct from old.customer_id
    or new.creator_id is distinct from old.creator_id
    or new.brief is distinct from old.brief
    or new.budget_amount is distinct from old.budget_amount
    or new.currency is distinct from old.currency
    or new.requested_timeline is distinct from old.requested_timeline then
    raise exception 'Project request details cannot be changed after submission';
  end if;

  if (select auth.uid()) = old.creator_id then
    if old.status = 'requested' and new.status = 'accepted' then
      if new.agreed_amount is null or new.agreed_amount <= 0 then
        raise exception 'Enter the agreed project price before accepting';
      end if;
    elsif new.agreed_amount is distinct from old.agreed_amount then
      raise exception 'The agreed project price can only be set when accepting';
    end if;
    if not (
      (old.status = 'requested' and new.status in ('accepted','declined'))
      or (old.status = 'accepted' and new.status in ('in_progress','cancelled'))
      or (old.status = 'in_progress' and new.status in ('delivered','cancelled'))
    ) then
      raise exception 'This creator status transition is not allowed';
    end if;
  elsif (select auth.uid()) = old.customer_id then
    if new.agreed_amount is distinct from old.agreed_amount then
      raise exception 'Customers cannot change the agreed project price';
    end if;
    if old.status <> 'delivered' or new.status not in ('completed','cancelled') then
      raise exception 'Customers can only confirm or cancel delivered work';
    end if;
  else
    raise exception 'Not allowed to update this project request';
  end if;
  return new;
end;
$$;

create trigger project_requests_guard_update before update on public.project_requests
for each row execute function public.guard_project_request_transition();

create policy "Members manage their own saved services"
on public.saved_services for all to authenticated
using (
  (select auth.uid()) = customer_id
  and exists (select 1 from public.market_services s where s.id = public.saved_services.service_id and s.status = 'published')
)
with check (
  (select auth.uid()) = customer_id
  and exists (select 1 from public.market_services s where s.id = public.saved_services.service_id and s.status = 'published')
);


-- Remove default Data API grants, then grant only what each marketplace table needs.
revoke all on table
  public.market_profiles,
  public.creator_profiles,
  public.market_services,
  public.project_requests,
  public.saved_services,
  public.commission_ledger
from public, anon, authenticated;

-- Explicit Data API grants. RLS remains the row-level security boundary.
grant select on public.market_profiles, public.creator_profiles, public.market_services to anon;
grant select, insert, update on public.market_profiles, public.creator_profiles to authenticated;
grant select, insert, update, delete on public.market_services to authenticated;
grant select, insert, update on public.project_requests to authenticated;
grant select, insert, update, delete on public.saved_services to authenticated;
-- No grants are given to anon/authenticated for the private commission ledger.

-- Deliberately no anon/authenticated policies on commission_ledger.
-- Commission records must be written and settled by a trusted server-side process.

-- Auth onboarding: new accounts receive a customer profile automatically.
create or replace function public.handle_market_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare candidate_name text;
begin
  candidate_name := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), '')
  );
  if candidate_name is null or char_length(candidate_name) < 2 then
    candidate_name := 'New member';
  end if;
  insert into public.market_profiles (user_id, display_name, country, role)
  values (
    new.id,
    left(candidate_name, 80),
    nullif(left(btrim(coalesce(new.raw_user_meta_data ->> 'country', '')), 80), ''),
    'customer'
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_market_auth_user_created on auth.users;
create trigger on_market_auth_user_created
after insert on auth.users
for each row execute function public.handle_market_new_user();
revoke all on function public.handle_market_new_user() from public, anon, authenticated;

-- Inserting the caller's own creator profile opts them into creator status.
create or replace function public.promote_market_profile_to_creator()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.market_profiles set role = 'creator'
  where user_id = new.user_id and role = 'customer';
  if not exists (
    select 1 from public.market_profiles p
    where p.user_id = new.user_id and p.role in ('creator','admin')
  ) then
    raise exception 'A marketplace profile is required before creating a creator profile';
  end if;
  return new;
end;
$$;
create trigger creator_profile_promote_member
before insert on public.creator_profiles
for each row execute function public.promote_market_profile_to_creator();
revoke all on function public.promote_market_profile_to_creator() from public, anon, authenticated;

create or replace function public.record_market_commission_on_completion()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'completed' and old.status is distinct from 'completed' then
    if new.agreed_amount is null or new.agreed_amount <= 0 then
      raise exception 'A completed project must have an agreed amount';
    end if;
    insert into public.commission_ledger (request_id, gross_amount, currency)
    values (new.id, new.agreed_amount, new.currency)
    on conflict (request_id) do nothing;
  end if;
  return new;
end;
$$;

create trigger project_requests_commission_on_completion
after update of status on public.project_requests
for each row execute function public.record_market_commission_on_completion();
revoke all on function public.record_market_commission_on_completion() from public, anon, authenticated;


-- Public creator portfolio images; uploads are restricted to each creator's own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('market-assets','market-assets',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "Public read marketplace assets"
on storage.objects for select to anon, authenticated
using (bucket_id = 'market-assets');

create policy "Creators upload their own marketplace assets"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'market-assets'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (
    select 1 from public.market_profiles p
    where p.user_id = (select auth.uid()) and p.role = 'creator'
  )
);

create policy "Creators update their own marketplace assets"
on storage.objects for update to authenticated
using (
  bucket_id = 'market-assets'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'market-assets'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

create policy "Creators delete their own marketplace assets"
on storage.objects for delete to authenticated
using (
  bucket_id = 'market-assets'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

-- Private messages are visible only to the two participants in a project request.
create table if not exists public.project_messages (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.project_requests(id) on delete cascade,
  sender_id uuid not null references public.market_profiles(user_id) on delete restrict,
  body text not null check (char_length(btrim(body)) between 1 and 4000),
  created_at timestamptz not null default now()
);
create index if not exists project_messages_request_idx
on public.project_messages(request_id, created_at);
alter table public.project_messages enable row level security;

create policy "Project participants read messages"
on public.project_messages for select to authenticated
using (
  exists (
    select 1 from public.project_requests r
    where r.id = public.project_messages.request_id
      and ((select auth.uid()) = r.customer_id or (select auth.uid()) = r.creator_id)
  )
);
create policy "Project participants send messages"
on public.project_messages for insert to authenticated
with check (
  (select auth.uid()) = sender_id
  and exists (
    select 1 from public.project_requests r
    where r.id = public.project_messages.request_id
      and ((select auth.uid()) = r.customer_id or (select auth.uid()) = r.creator_id)
  )
);
revoke all on table public.project_messages from public, anon, authenticated;
grant select, insert on public.project_messages to authenticated;

create policy "Service role manages private commission ledger"
on public.commission_ledger for all to service_role
using (true) with check (true);

-- Reports and admin-only moderation/commission operations.
create table if not exists public.market_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.market_profiles(user_id) on delete restrict,
  service_id uuid not null references public.market_services(id) on delete restrict,
  reported_creator_id uuid not null references public.market_profiles(user_id) on delete restrict,
  reason text not null check (char_length(btrim(reason)) between 5 and 80),
  details text check (details is null or char_length(details) <= 1500),
  status text not null default 'open' check (status in ('open','under_review','resolved','dismissed')),
  created_at timestamptz not null default now(),
  unique (reporter_id, service_id),
  check (reporter_id <> reported_creator_id)
);
create index if not exists market_reports_status_idx on public.market_reports(status, created_at desc);
alter table public.market_reports enable row level security;
revoke all on table public.market_reports from public, anon, authenticated;
grant select, insert, update on public.market_reports to authenticated;

create policy "Members submit reports about published services"
on public.market_reports for insert to authenticated
with check (
  (select auth.uid()) = reporter_id
  and reporter_id <> reported_creator_id
  and exists (
    select 1 from public.market_services s
    where s.id = public.market_reports.service_id
      and s.creator_id = public.market_reports.reported_creator_id
      and s.status = 'published'
  )
);
create policy "Members read their own reports"
on public.market_reports for select to authenticated
using ((select auth.uid()) = reporter_id);

-- Admin is assigned only through trusted Auth app_metadata and a service-role profile update.
create policy "Admins review all reports"
on public.market_reports for select to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins update reports"
on public.market_reports for update to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins review all marketplace profiles"
on public.market_profiles for select to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins review creator profiles"
on public.creator_profiles for select to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins moderate marketplace services"
on public.market_services for select to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins update marketplace services"
on public.market_services for update to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins read private commission ledger"
on public.commission_ledger for select to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
create policy "Admins settle private commission ledger"
on public.commission_ledger for update to authenticated
using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
grant select, update on public.commission_ledger to authenticated;

create or replace function public.guard_market_admin_updates()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_table_name = 'commission_ledger' then
    if new.request_id is distinct from old.request_id
      or new.gross_amount is distinct from old.gross_amount
      or new.currency is distinct from old.currency
      or new.commission_rate is distinct from old.commission_rate
      or new.created_at is distinct from old.created_at then
      raise exception 'Commission calculation details are immutable';
    end if;
    if old.settlement_status <> 'pending'
      or new.settlement_status not in ('settled','waived') then
      raise exception 'Only pending commission entries can be settled or waived';
    end if;
    if new.settlement_status = 'settled' and new.settled_at is null then
      raise exception 'A settlement timestamp is required';
    end if;
    if new.settlement_status = 'waived' and new.settled_at is not null then
      raise exception 'A waived commission must not have a settlement timestamp';
    end if;
  elsif tg_table_name = 'market_reports' then
    if new.reporter_id is distinct from old.reporter_id
      or new.service_id is distinct from old.service_id
      or new.reported_creator_id is distinct from old.reported_creator_id
      or new.reason is distinct from old.reason
      or new.details is distinct from old.details
      or new.created_at is distinct from old.created_at then
      raise exception 'Report details are immutable';
    end if;
  end if;
  return new;
end;
$$;
create trigger commission_ledger_admin_guard
before update on public.commission_ledger
for each row execute function public.guard_market_admin_updates();
create trigger market_reports_admin_guard
before update on public.market_reports
for each row execute function public.guard_market_admin_updates();

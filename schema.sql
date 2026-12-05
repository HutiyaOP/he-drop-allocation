-- Hutiyan Esports Drop Allocation: run in Supabase SQL Editor.
create table if not exists public.teams (
  team_code text primary key,
  team_name text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table if not exists public.drop_claims (
  id bigint generated always as identity primary key,
  map_name text not null check (map_name in ('Erangel','Miramar','Sanhok','Vikendi')),
  location_name text not null,
  team_code text not null references public.teams(team_code) on delete cascade,
  team_name text not null,
  created_at timestamptz not null default now(),
  unique(map_name, location_name),
  unique(map_name, team_code)
);
alter table public.teams enable row level security;
alter table public.admins enable row level security;
alter table public.drop_claims enable row level security;
-- Admins can view/manage team and allocation records. Public clients cannot read team IDs.
create policy "admins read teams" on public.teams for select to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins insert teams" on public.teams for insert to authenticated
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins read claims" on public.drop_claims for select to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins delete claims" on public.drop_claims for delete to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));
-- Public can only see safe allocation data through this view-like RPC response.
create or replace function public.list_drop_claims()
returns table(map_name text, location_name text, team_name text)
language sql security definer set search_path=public
as $$ select c.map_name,c.location_name,c.team_name from public.drop_claims c; $$;
grant execute on function public.list_drop_claims() to anon, authenticated;
-- Atomic claim: unique constraints prevent two teams taking the same map/location,
-- and prevent one team taking multiple locations on the same map.
create or replace function public.claim_drop(p_team_code text,p_map text,p_location text)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare t public.teams%rowtype;
begin
  select * into t from public.teams where upper(team_code)=upper(trim(p_team_code));
  if not found then return jsonb_build_object('ok',false,'message','Team ID not found. Contact HE management.'); end if;
  if p_map not in ('Erangel','Miramar','Sanhok','Vikendi') then return jsonb_build_object('ok',false,'message','Invalid map.'); end if;
  insert into public.drop_claims(map_name,location_name,team_code,team_name)
  values(p_map,trim(p_location),t.team_code,t.team_name);
  return jsonb_build_object('ok',true);
exception when unique_violation then
  return jsonb_build_object('ok',false,'message','This location is already taken, or your team has already selected a location on this map.');
end; $$;
grant execute on function public.claim_drop(text,text,text) to anon, authenticated;
-- IMPORTANT: create your first admin account in Supabase Auth, then run:
-- insert into public.admins(user_id) values ('PASTE-AUTH-USER-UUID-HERE');

-- Hutiyan Esports Drop Allocation upgrade
-- Run ONCE in Supabase SQL Editor. This is a migration: it preserves teams,
-- admins and existing drop_claims. Do not run the old schema.sql again.

-- Maps are retained even when disabled, so their locations and old claims remain.
create table if not exists public.maps (
  map_name text primary key check (map_name in ('Erangel','Miramar','Sanhok','Vikendi')),
  enabled boolean not null default false
);

insert into public.maps(map_name, enabled) values
 ('Erangel', true), ('Miramar', true), ('Sanhok', false), ('Vikendi', false)
on conflict (map_name) do update set enabled = excluded.enabled;

create table if not exists public.locations (
  id bigint generated always as identity primary key,
  map_name text not null references public.maps(map_name) on update cascade on delete restrict,
  location_name text not null,
  created_at timestamptz not null default now(),
  unique(map_name, location_name)
);

-- Seed the location lists already present in the first website. Existing claims
-- remain untouched. You can add/remove/rename locations later in the Admin page.
insert into public.locations(map_name,location_name) values
('Erangel','Pochinki'),('Erangel','School'),('Erangel','Rozhok'),('Erangel','Yasnaya Polyana'),('Erangel','Severny'),('Erangel','Stalber'),('Erangel','Georgopol'),('Erangel','Hospital'),('Erangel','Gatka'),('Erangel','Quarry'),('Erangel','Primorsk'),('Erangel','Ferry Pier'),('Erangel','Mylta'),('Erangel','Mylta Power'),('Erangel','Lipovka'),('Erangel','Novorepnoye'),('Erangel','Sosnovka Military Base'),('Erangel','Shelter'),('Erangel','Prison'),('Erangel','Farm'),('Erangel','Mansion'),
('Miramar','Los Leones'),('Miramar','El Pozo'),('Miramar','San Martin'),('Miramar','Pecado'),('Miramar','Chumacera'),('Miramar','Valle del Mar'),('Miramar','Puerto Paraiso'),('Miramar','La Cobreria'),('Miramar','Crater Fields'),('Miramar','Impala'),('Miramar','Monte Nuevo'),('Miramar','Power Grid'),('Miramar','Hacienda del Patron'),('Miramar','Minas Generales'),('Miramar','Tierra Bronca'),('Miramar','Water Treatment'),
('Sanhok','Bootcamp'),('Sanhok','Paradise Resort'),('Sanhok','Pai Nan'),('Sanhok','Ruins'),('Sanhok','Camp Alpha'),('Sanhok','Camp Bravo'),('Sanhok','Camp Charlie'),('Sanhok','Ha Tinh'),('Sanhok','Tat Mok'),('Sanhok','Khao'),('Sanhok','Mongnai'),('Sanhok','Lakawi'),('Sanhok','Bhan'),('Sanhok','Cave'),('Sanhok','Docks'),
('Vikendi','Castle'),('Vikendi','Dobro Mesto'),('Vikendi','Goroka'),('Vikendi','Podvosto'),('Vikendi','Volnova'),('Vikendi','Cosmodrome'),('Vikendi','Dino Park'),('Vikendi','Cantra'),('Vikendi','Movatra'),('Vikendi','Villa'),('Vikendi','Cement Factory'),('Vikendi','Coal Mine'),('Vikendi','Trevno'),('Vikendi','Abbey'),('Vikendi','Milnar')
on conflict (map_name,location_name) do nothing;

alter table public.maps enable row level security;
alter table public.locations enable row level security;

-- Admin-only direct table access for management.
drop policy if exists "admins manage maps" on public.maps;
create policy "admins manage maps" on public.maps for all to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()))
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));

drop policy if exists "admins manage locations" on public.locations;
create policy "admins manage locations" on public.locations for all to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()))
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));

-- Extend team permissions so the Admin page can rename and remove teams.
drop policy if exists "admins read teams" on public.teams;
drop policy if exists "admins insert teams" on public.teams;
drop policy if exists "admins update teams" on public.teams;
drop policy if exists "admins delete teams" on public.teams;
create policy "admins read teams" on public.teams for select to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins insert teams" on public.teams for insert to authenticated
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins update teams" on public.teams for update to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()))
with check (exists(select 1 from public.admins a where a.user_id=auth.uid()));
create policy "admins delete teams" on public.teams for delete to authenticated
using (exists(select 1 from public.admins a where a.user_id=auth.uid()));

-- Keep the cached team_name in existing allocations in sync after a team rename.
create or replace function public.sync_drop_claim_team_name()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
  update public.drop_claims set team_name=new.team_name where team_code=new.team_code;
  return new;
end; $$;
drop trigger if exists sync_drop_claim_team_name on public.teams;
create trigger sync_drop_claim_team_name after update of team_name on public.teams
for each row execute function public.sync_drop_claim_team_name();

-- Public-safe RPCs. These expose enabled maps, location names and claimed team names,
-- never team IDs or private team registration records.
create or replace function public.list_enabled_maps()
returns table(map_name text)
language sql security definer set search_path=public
as $$ select m.map_name from public.maps m where m.enabled=true order by m.map_name; $$;
grant execute on function public.list_enabled_maps() to anon, authenticated;

create or replace function public.list_map_locations(p_map text)
returns table(location_name text)
language sql security definer set search_path=public
as $$ select l.location_name from public.locations l join public.maps m using(map_name)
where l.map_name=p_map and m.enabled=true order by l.location_name; $$;
grant execute on function public.list_map_locations(text) to anon, authenticated;

create or replace function public.list_drop_claims()
returns table(map_name text, location_name text, team_name text)
language sql security definer set search_path=public
as $$ select c.map_name,c.location_name,c.team_name from public.drop_claims c
join public.maps m using(map_name) where m.enabled=true order by c.map_name,c.team_name; $$;
grant execute on function public.list_drop_claims() to anon, authenticated;

-- Enforce enabled maps and known locations server-side, not just in the webpage.
create or replace function public.claim_drop(p_team_code text,p_map text,p_location text)
returns jsonb language plpgsql security definer set search_path=public
as $$
declare t public.teams%rowtype;
begin
  select * into t from public.teams where upper(team_code)=upper(trim(p_team_code));
  if not found then return jsonb_build_object('ok',false,'message','Team ID not found. Contact HE management.'); end if;
  if not exists(select 1 from public.maps where map_name=p_map and enabled=true) then
    return jsonb_build_object('ok',false,'message','This map is currently unavailable.'); end if;
  if not exists(select 1 from public.locations where map_name=p_map and location_name=trim(p_location)) then
    return jsonb_build_object('ok',false,'message','Invalid drop location. Please refresh the page.'); end if;
  insert into public.drop_claims(map_name,location_name,team_code,team_name)
  values(p_map,trim(p_location),t.team_code,t.team_name);
  return jsonb_build_object('ok',true);
exception when unique_violation then
  return jsonb_build_object('ok',false,'message','This location is already taken, or your team has already selected a location on this map.');
end; $$;
grant execute on function public.claim_drop(text,text,text) to anon, authenticated;

-- My Little World shared servers for Frank's Mini Games.
-- Run this once in the Supabase dashboard: SQL Editor -> New query -> paste -> Run.

create table if not exists public.mlw_servers (
  code text primary key check (code ~ '^[0-9]{8}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.mlw_areas (
  code text not null references public.mlw_servers(code) on delete cascade,
  area integer not null,
  u jsonb not null default '{}'::jsonb,   -- unlocked tiles
  p jsonb not null default '{}'::jsonb,   -- money paid towards tiles
  b jsonb not null default '{}'::jsonb,   -- bridge directions
  f jsonb not null default '{}'::jsonb,   -- fences
  updated_at timestamptz not null default now(),
  primary key (code, area)
);

alter table public.mlw_servers enable row level security;
alter table public.mlw_areas enable row level security;

-- Anyone playing can look up a server and read its world, and make a new server.
drop policy if exists "read servers" on public.mlw_servers;
create policy "read servers" on public.mlw_servers for select using (true);
drop policy if exists "make servers" on public.mlw_servers;
create policy "make servers" on public.mlw_servers for insert with check (code ~ '^[0-9]{8}$');
drop policy if exists "read areas" on public.mlw_areas;
create policy "read areas" on public.mlw_areas for select using (true);
-- Areas are only changed through mlw_merge below, which only ever adds to a world.

create or replace function public.mlw_merge(p_code text, p_area integer, p_body jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  pp jsonb := coalesce(p_body->'p', '{}'::jsonb);
begin
  if p_code !~ '^[0-9]{8}$' or abs(p_area) > 100000 or length(p_body::text) > 60000 then
    raise exception 'bad request';
  end if;
  if not exists (select 1 from mlw_servers where code = p_code) then
    raise exception 'no server';
  end if;
  insert into mlw_areas (code, area) values (p_code, p_area) on conflict do nothing;
  update mlw_areas a set
    u = a.u || coalesce(p_body->'u', '{}'::jsonb),
    b = a.b || coalesce(p_body->'b', '{}'::jsonb),
    f = a.f || coalesce(p_body->'f', '{}'::jsonb),
    p = a.p || coalesce((
          select jsonb_object_agg(k, greatest(coalesce((a.p->>k)::numeric, 0), coalesce(v::numeric, 0)))
          from jsonb_each_text(pp) as e(k, v)
          where v ~ '^-?[0-9.]+$'), '{}'::jsonb),
    updated_at = now()
  where a.code = p_code and a.area = p_area;
end;
$$;

revoke all on function public.mlw_merge(text, integer, jsonb) from public;
grant execute on function public.mlw_merge(text, integer, jsonb) to anon, authenticated;

-- Live updates so friends see each other's building straight away.
do $$ begin
  alter publication supabase_realtime add table public.mlw_areas;
exception when duplicate_object then null; end $$;

-- My Little World update 2: decorations and animal cages are shared on servers.
-- Run this once in the Supabase dashboard: SQL Editor -> New query -> paste -> Run.

alter table public.mlw_areas add column if not exists d jsonb not null default '{}'::jsonb;  -- decorations and cages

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
    d = a.d || coalesce(p_body->'d', '{}'::jsonb),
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

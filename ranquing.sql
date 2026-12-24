-- Rànquing de la felicitació de Nadal. Taula independent: no toca res del que ja hi ha.
create table if not exists public.nadal_ranquing (
  id bigint generated always as identity primary key,
  nom text not null check (char_length(nom) between 1 and 30),
  departament text not null check (char_length(departament) between 1 and 40),
  temps_ms integer not null check (temps_ms between 60000 and 14400000),
  creat timestamptz not null default now()
);
create unique index if not exists nadal_ranquing_unic
  on public.nadal_ranquing (lower(nom), lower(departament));

-- Ningú hi entra directament: només a través de les dues funcions
alter table public.nadal_ranquing enable row level security;
revoke all on public.nadal_ranquing from anon, authenticated;

create or replace function public.nadal_desa(p_nom text, p_departament text, p_temps_ms integer)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.nadal_ranquing) >= 3000 then
    raise exception 'ranquing ple';
  end if;
  insert into public.nadal_ranquing as r (nom, departament, temps_ms)
  values (btrim(p_nom), btrim(p_departament), p_temps_ms)
  on conflict (lower(nom), lower(departament))
  do update set temps_ms = least(r.temps_ms, excluded.temps_ms);
end $$;

create or replace function public.nadal_top()
returns table (nom text, departament text, temps_ms integer)
language sql stable security definer set search_path = '' as $$
  select nom, departament, temps_ms from public.nadal_ranquing
  order by temps_ms, creat limit 500
$$;

revoke all on function public.nadal_desa(text, text, integer) from public;
revoke all on function public.nadal_top() from public;
grant execute on function public.nadal_desa(text, text, integer) to anon, authenticated;
grant execute on function public.nadal_top() to anon, authenticated;

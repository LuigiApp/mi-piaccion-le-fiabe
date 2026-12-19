-- Migrazione per il solo progetto mi-piaccion-le-fiabe, dopo setup.sql.
begin;
create schema if not exists rsvp_private;
revoke all on schema rsvp_private from public, anon, authenticated;
create table rsvp_private.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table rsvp_private.admins enable row level security;
revoke all on rsvp_private.admins from public, anon, authenticated;

create function public.is_rsvp_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from rsvp_private.admins where user_id = auth.uid());
$$;
revoke all on function public.is_rsvp_admin() from public, anon, authenticated;
grant execute on function public.is_rsvp_admin() to authenticated;

drop policy rsvp_deny_client_access on public.rsvp;
create policy rsvp_deny_client_access on public.rsvp
  as restrictive for all to anon using (false) with check (false);
create policy rsvp_admin_select on public.rsvp
  for select to authenticated using ((select public.is_rsvp_admin()));
grant select on public.rsvp, public.rsvp_totals to authenticated;
commit;

-- Dopo aver creato e confermato l'utente in Authentication → Users, eseguire
-- separatamente un INSERT su rsvp_private.admins con il suo UUID esatto.
-- Non usare un indirizzo email o metadati modificabili dall'utente nella policy.

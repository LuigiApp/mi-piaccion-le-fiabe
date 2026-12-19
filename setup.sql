-- Eseguire come postgres in un nuovo progetto Supabase.
begin;
create table public.rsvp (
  id bigint generated always as identity primary key,
  attending boolean not null,
  full_name text not null check (char_length(full_name) between 3 and 120 and full_name ~ '[^[:space:]] [^[:space:]]' and full_name !~ '[[:cntrl:]]'),
  adults integer not null check (adults between 0 and 30),
  children integer not null check (children between 0 and 30),
  vegetarians integer not null check (vegetarians between 0 and 30),
  email text not null unique check (char_length(email) between 5 and 254 and email = lower(email) and email ~ '^[^@[:space:][:cntrl:]]+@[^@[:space:][:cntrl:]]+[.][^@[:space:][:cntrl:]]+$'),
  phone text not null check (char_length(phone) between 6 and 32 and phone ~ '^[+]?[0-9() .-]+$' and regexp_replace(phone, '[^0-9]', '', 'g') ~ '^[0-9]{6,15}$'),
  created_at timestamptz not null default now(),
  check ((attending and adults + children between 1 and 30 and vegetarians <= adults + children)
    or (not attending and adults = 0 and children = 0 and vegetarians = 0))
);
alter table public.rsvp enable row level security;
revoke all on table public.rsvp from public, anon, authenticated;
revoke all on sequence public.rsvp_id_seq from public, anon, authenticated;
create policy rsvp_deny_client_access on public.rsvp
  as restrictive for all to anon, authenticated using (false) with check (false);

create function public.submit_rsvp(p_attending boolean, p_full_name text, p_adults integer,
  p_children integer, p_vegetarians integer, p_email text, p_phone text)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if p_attending is null or p_full_name is null or char_length(p_full_name) > 160
    or p_email is null or char_length(p_email) > 254 or p_phone is null or char_length(p_phone) > 40 then
    raise exception using errcode = '22023', message = 'Dati RSVP non validi';
  end if;
  insert into public.rsvp(attending, full_name, adults, children, vegetarians, email, phone)
  values (p_attending, btrim(regexp_replace(p_full_name, '[[:space:]]+', ' ', 'g')),
    case when p_attending then p_adults else 0 end,
    case when p_attending then p_children else 0 end,
    case when p_attending then p_vegetarians else 0 end,
    lower(btrim(p_email)), btrim(p_phone))
  on conflict (email) do nothing;
  return true; -- Stesso esito per la prima risposta e per i reinvii: non rivela se la mail era già presente.
exception when check_violation or not_null_violation then
  raise exception using errcode = '22023', message = 'Dati RSVP non validi';
end;
$$;
revoke all on function public.submit_rsvp(boolean,text,integer,integer,integer,text,text) from public, anon, authenticated;
grant execute on function public.submit_rsvp(boolean,text,integer,integer,integer,text,text) to anon;

create view public.rsvp_totals with (security_invoker = true) as
select count(*) as risposte, count(*) filter (where attending) as conferme,
  count(*) filter (where not attending) as rinunce,
  coalesce(sum(adults) filter (where attending), 0) as adulti,
  coalesce(sum(children) filter (where attending), 0) as bambini,
  coalesce(sum(vegetarians) filter (where attending), 0) as vegetariani
from public.rsvp;
revoke all on public.rsvp_totals from public, anon, authenticated;

-- Campi testuali neutralizzati per l'apertura del CSV nei fogli elettronici.
create view public.rsvp_csv with (security_invoker = true) as
select id, attending,
  case when full_name ~ '^[[:space:]]*[=+@-]' then chr(39) || full_name else full_name end as full_name,
  adults, children, vegetarians,
  case when email ~ '^[[:space:]]*[=+@-]' then chr(39) || email else email end as email,
  chr(39) || phone as phone, created_at
from public.rsvp;
revoke all on public.rsvp_csv from public, anon, authenticated;
commit;

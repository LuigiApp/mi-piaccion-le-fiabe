begin;
create or replace function public.submit_rsvp(p_attending boolean, p_full_name text, p_adults integer,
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
  if not found then
    raise sqlstate 'PT409' using message = 'RSVP non accettato';
  end if;
  return true;
exception when check_violation or not_null_violation then
  raise exception using errcode = '22023', message = 'Dati RSVP non validi';
end;
$$;
commit;

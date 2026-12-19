begin;
create function public.search_rsvp(p_term text, p_offset integer default 0)
returns table(created_at timestamptz, full_name text, attending boolean, adults integer, children integer, vegetarians integer, email text, phone text)
language sql stable security invoker set search_path = '' as $$
  select r.created_at, r.full_name, r.attending, r.adults, r.children, r.vegetarians, r.email, r.phone
  from public.rsvp r
  where (select public.is_rsvp_admin())
    and char_length(btrim(p_term)) between 1 and 254
    and (strpos(lower(r.full_name), lower(btrim(p_term))) > 0
      or strpos(lower(r.email), lower(btrim(p_term))) > 0)
  order by r.created_at desc, r.id desc
  limit 26 offset greatest(p_offset, 0);
$$;
revoke all on function public.search_rsvp(text, integer) from public, anon, authenticated;
grant execute on function public.search_rsvp(text, integer) to authenticated;
commit;

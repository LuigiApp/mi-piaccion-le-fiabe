-- Test senza conservare risposte fittizie: la transazione viene annullata.
begin;
set local role anon;
do $$
declare
  test_email constant text := 'test+' || gen_random_uuid()::text || '@example.invalid';
begin
  perform set_config('invito.test_email', test_email, true);
  if not public.submit_rsvp(true,'Ospite Fittizio',2,1,1,test_email,'+390001234567') then
    raise exception 'Il primo invio non è riuscito';
  end if;
  if not public.submit_rsvp(false,'Ospite Fittizio',7,8,2,upper(test_email),'+390001234567') then
    raise exception 'Il reinvio non è riuscito';
  end if;
  if not public.submit_rsvp(false,'Ospite Assente',9,9,9,'no-' || test_email,'+390001234567') then
    raise exception 'La rinuncia non è riuscita';
  end if;
  begin
    perform public.submit_rsvp(true,'Ospite Fittizio',1,0,2,'errore-' || test_email,'+390001234567');
    raise exception 'Conteggi errati accettati';
  exception when invalid_parameter_value then null;
  end;
  begin
    perform 1 from public.rsvp;
    raise exception 'Lettura anonima consentita';
  exception when insufficient_privilege then null;
  end;
  begin
    perform 1 from public.rsvp_csv;
    raise exception 'CSV accessibile agli anonimi';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.rsvp;
    raise exception 'Cancellazione anonima consentita';
  exception when insufficient_privilege then null;
  end;
end;
$$;
reset role;
do $$
declare test_email constant text := current_setting('invito.test_email');
begin
  if (select count(*) from public.rsvp where email = test_email) <> 1
    or not exists (select from public.rsvp where email = test_email and attending and adults = 2 and children = 1 and vegetarians = 1 and created_at is not null)
    or not exists (select from public.rsvp where email = 'no-' || test_email and not attending and adults = 0 and children = 0 and vegetarians = 0)
    or not exists (select from public.rsvp_csv where email = test_email and phone = chr(39) || '+390001234567') then
    raise exception 'Dati registrati o CSV non corretti';
  end if;
end;
$$;
rollback;

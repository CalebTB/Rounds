-- Sprint 16.7 · Clean-up, the database half. No table, column or rule a
-- person sees changes; every function keeps its arguments, its errors and
-- its grants (create or replace keeps them).
--
-- 1. The 4 lint warnings left by 20261208055636_circles.sql: an unused
--    event_group_id in draw_secret_santa, add_ss_exclusion, claim_slot and
--    unclaim_slot (16.5's rough edges). lock_secret_santa is still called
--    for its checks and its lock; only its answer is no longer kept.
-- 2. draw_secret_santa shuffles by gen_random_uuid() in place of random()
--    (review S-06). random() is seeded per session and isn't meant to be
--    unpredictable; gen_random_uuid() draws from the server's strong
--    random source. Nothing else about the draw changes.
-- 3. The access audit's two nits from Sprint 14.5: service_role loses its
--    rights on rate_counts, and its execute on check_rate_on_insert and
--    photo_folder_has_room. Neither the app nor an Edge Function uses them:
--    rate_counts is read and written only inside check_rate and join_group,
--    which run as their owner; check_rate_on_insert runs as a trigger,
--    whose execute right is checked only when the trigger is made; and
--    photo_folder_has_room runs inside the storage insert policies, which
--    service_role skips, since it bypasses row-level security.
--
-- Each function's text below is its definition after circles, with only
-- the lines named above changed. Every function sets search_path to
-- pg_catalog, then pg_temp, and names every table and function with its
-- schema (see the top of 20261128163602_create_crew_and_invites.sql).

-- draw_secret_santa: no unused variable, a strong shuffle -------------------

CREATE OR REPLACE FUNCTION public.draw_secret_santa(target_event_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Who is in the draw: everyone with joined true who is still an active
-- member of the event's group. Anyone who hasn't answered, or said "Not
-- this year", is left out (decision 3); so is anyone who said "I'm in" and
-- then left the group.
--
-- Each of them gets exactly one receiver: never themselves, never the
-- other person of one of the host's pairs (in either direction), and each
-- receiver is drawn once. That is a perfect matching in the graph of
-- allowed giver-to-receiver edges, found with augmenting paths (Kuhn's
-- algorithm), which finds one exactly when one exists. So the draw never
-- gives up after some number of tries: when it can't place a giver, no
-- assignment exists, and it says so (RD011).
-- The draw is random because the order givers are placed in, and the order
-- each giver tries receivers in, are shuffled by gen_random_uuid(), which
-- draws from the server's strong random source, so no caller can predict
-- or seed it (review S-06, Sprint 16.7). Every allowed assignment can come
-- out, though not all equally often. With n people it
-- does at most about n^3 steps: nothing for a friend group of 50.
--
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group (a host who left
--                           can't draw, decision 4)
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are already drawn
--   RD010 too_few_people    fewer than secret_santa_min_people are in
--   RD011 draw_impossible   the pairs leave no assignment. The host removes
--                           a pair
-- Nothing is written unless every pair is: an error writes nothing, and
-- drawn_at is set in the same transaction as the pairs.
declare
  min_people integer;
  people uuid[];          -- who is in, shuffled: giver and receiver i is people[i]
  n integer;
  allowed boolean[];      -- allowed[(g - 1) * n + r]: giver g may draw receiver r
  try_order integer[];    -- try_order[(g - 1) * n + k]: the k-th receiver g tries
  receiver_of integer[];  -- receiver_of[g]: the receiver g has so far, or 0
  giver_of integer[];     -- giver_of[r]: the giver r has so far, or 0
  seen boolean[];         -- receivers already tried in this search
  stack_giver integer[];  -- the search path: the giver at each depth,
  stack_next integer[];   -- how far through its try_order it is,
  stack_via integer[];    -- and the receiver it holds now (0 at the root)
  depth integer;
  placed boolean;
  r integer;
  held integer;
  pair record;
  ia integer;
  ib integer;
begin
  perform public.lock_secret_santa(target_event_id);

  select (c.value #>> '{}')::integer
    into min_people
    from public.app_config c
   where c.key = 'secret_santa_min_people';
  if min_people is null then
    raise exception 'app_config has no value for secret_santa_min_people';
  end if;

  select array_agg(p.user_id order by pg_catalog.gen_random_uuid())
    into people
    from public.ss_participants p
    join public.event_audience(target_event_id) as m(user_id)
      on m.user_id = p.user_id
   where p.event_id = target_event_id
     and p.joined;

  n := coalesce(cardinality(people), 0);
  if n < min_people then
    raise exception using errcode = 'RD010', message = 'too_few_people';
  end if;

  -- Who may draw whom.
  allowed := array_fill(true, array[n * n]);
  for g in 1 .. n loop
    allowed[(g - 1) * n + g] := false;
  end loop;
  for pair in
    select x.a, x.b from public.ss_exclusions x where x.event_id = target_event_id
  loop
    ia := array_position(people, pair.a);
    ib := array_position(people, pair.b);
    if ia is not null and ib is not null then
      allowed[(ia - 1) * n + ib] := false;
      allowed[(ib - 1) * n + ia] := false;
    end if;
  end loop;

  -- The order each giver tries receivers in.
  try_order := '{}';
  for g in 1 .. n loop
    try_order := try_order || array(select x from generate_series(1, n) x order by pg_catalog.gen_random_uuid());
  end loop;

  receiver_of := array_fill(0, array[n]);
  giver_of := array_fill(0, array[n]);

  -- Place each giver in turn (people is already shuffled). A depth-first
  -- search looks for a free receiver, moving givers already placed to
  -- another receiver of theirs if that frees one up. If no such path
  -- exists for a giver, none ever will, so no assignment exists.
  for g in 1 .. n loop
    seen := array_fill(false, array[n]);
    stack_giver := array[g];
    stack_next := array[0];
    stack_via := array[0];
    depth := 1;
    placed := false;

    while depth > 0 and not placed loop
      stack_next[depth] := stack_next[depth] + 1;
      if stack_next[depth] > n then
        depth := depth - 1;
        continue;
      end if;

      r := try_order[(stack_giver[depth] - 1) * n + stack_next[depth]];
      if not allowed[(stack_giver[depth] - 1) * n + r] or seen[r] then
        continue;
      end if;
      seen[r] := true;

      if giver_of[r] = 0 then
        -- r is free. Each giver on the path takes the receiver ahead of it,
        -- and lets go of the one it held, for the giver before it.
        for d in reverse depth .. 1 loop
          held := stack_via[d];
          giver_of[r] := stack_giver[d];
          receiver_of[stack_giver[d]] := r;
          r := held;
        end loop;
        placed := true;
      else
        -- r is taken: try to move its giver on.
        depth := depth + 1;
        stack_giver[depth] := giver_of[r];
        stack_next[depth] := 0;
        stack_via[depth] := r;
      end if;
    end loop;

    if not placed then
      raise exception using errcode = 'RD011', message = 'draw_impossible';
    end if;
  end loop;

  insert into public.ss_assignments (event_id, giver, receiver)
  select target_event_id, people[i], people[receiver_of[i]]
    from generate_series(1, n) i;

  update public.secret_santa s
     set drawn_at = now()
   where s.event_id = target_event_id;
end;
$function$;

-- add_ss_exclusion: no unused variable --------------------------------------

CREATE OR REPLACE FUNCTION public.add_ss_exclusion(target_event_id uuid, person_a uuid, person_b uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The pair blocks both directions and is stored once, whichever order the
-- two are given in. Adding a pair that is already there changes nothing.
-- Either may be the host, and neither needs to have answered yet.
-- Errors, checked in this order:
--   RD001 not_signed_in     no signed-in caller
--   RD007 event_not_found   no such event, or the caller isn't its host and
--                           an active member of its group
--   RD012 secret_santa_off  the event has Secret Santa off
--   RD009 already_drawn     names are drawn
--   RD013 not_in_group      either person isn't an active member of the
--                           event's group, or is null
--   23514 check_violation   the two are the same person
--                           (ss_exclusions_different_people)
begin
  perform public.lock_secret_santa(target_event_id);

  if not exists (
       select 1 from public.event_audience(target_event_id) as a(person)
        where a.person = person_a)
     or not exists (
       select 1 from public.event_audience(target_event_id) as a(person)
        where a.person = person_b)
  then
    raise exception using errcode = 'RD013', message = 'not_in_group';
  end if;

  -- The same person twice is refused by ss_exclusions_different_people,
  -- which Postgres checks before ss_exclusions_ordered (by name).
  insert into public.ss_exclusions (event_id, a, b)
  values (target_event_id, least(person_a, person_b), greatest(person_a, person_b))
  on conflict (event_id, a, b) do nothing;
end;
$function$;

-- claim_slot: no unused variable --------------------------------------------

CREATE OR REPLACE FUNCTION public.claim_slot(target_slot_id uuid)
 RETURNS slots
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- The claim is one update that only takes an open thing, so of two claims
-- at once exactly one wins: the other waits, finds it taken and gets
-- RD041. Claiming a thing the caller already holds succeeds and changes
-- nothing, so a retried send is safe.
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD039 bring_list_off   the event's bring list is off
--   RD042 already_claimed  the caller holds another thing on this event.
--                          Two claims at once by the same person on two
--                          things meet slots_one_claim_per_person, which is
--                          read as the same error
--   RD041 slot_taken       someone else holds it
declare
  caller constant uuid := auth.uid();
  slot_event uuid;
  event_status text;
  list_on boolean;
  claimed public.slots;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select s.event_id, e.status, e.bring_list_on
    into slot_event, event_status, list_on
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if slot_event is null or not public.can_see_event(slot_event) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  if not list_on then
    raise exception using errcode = 'RD039', message = 'bring_list_off';
  end if;

  if exists (
    select 1 from public.slots s
     where s.event_id = slot_event
       and s.claimed_by = caller
       and s.id <> target_slot_id
  ) then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end if;

  begin
    update public.slots s
       set claimed_by = caller,
           claimed_at = pg_catalog.now()
     where s.id = target_slot_id
       and s.claimed_by is null
    returning * into claimed;
  exception when unique_violation then
    raise exception using errcode = 'RD042', message = 'already_claimed';
  end;

  if claimed.id is not null then
    return claimed;
  end if;

  -- Taken meanwhile, already the caller's, or removed meanwhile.
  select * into claimed from public.slots s where s.id = target_slot_id;

  if claimed.id is null then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if claimed.claimed_by = caller then
    return claimed;
  end if;

  raise exception using errcode = 'RD041', message = 'slot_taken';
end;
$function$;

-- unclaim_slot: no unused variable ------------------------------------------

CREATE OR REPLACE FUNCTION public.unclaim_slot(target_slot_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
-- Errors, checked in this order:
--   RD001 not_signed_in    no signed-in caller
--   RD040 slot_not_found   there is no such slot, or the caller isn't an
--                          active member of its event's group
--   RD015 event_cancelled  the event is cancelled
--   RD043 not_your_slot    the caller hasn't claimed it (nobody has, or a
--                          friend has)
declare
  caller constant uuid := auth.uid();
  slot_event uuid;
  event_status text;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  select s.event_id, e.status
    into slot_event, event_status
    from public.slots s
    join public.events e on e.id = s.event_id
   where s.id = target_slot_id;

  if slot_event is null or not public.can_see_event(slot_event) then
    raise exception using errcode = 'RD040', message = 'slot_not_found';
  end if;

  if event_status = 'cancelled' then
    raise exception using errcode = 'RD015', message = 'event_cancelled';
  end if;

  update public.slots s
     set claimed_by = null,
         claimed_at = null
   where s.id = target_slot_id
     and s.claimed_by = caller;

  if not found then
    raise exception using errcode = 'RD043', message = 'not_your_slot';
  end if;
end;
$function$;

-- service_role: the audit's nits -----------------------------------------------

revoke all on table public.rate_counts from service_role;
revoke execute on function public.check_rate_on_insert() from service_role;
revoke execute on function public.photo_folder_has_room(text, text) from service_role;

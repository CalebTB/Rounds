-- Rounds+ piece 2 · Part A1: the nudge voice on the server
-- (docs/sprints/plus-plan.md, amendment 2: plus-2, Builds 2 and Decided 23,
-- 24 and 27; Caleb, Dec 27, 2026).
--
-- The owner of a group with Rounds+ picks how its nudges are worded:
-- standard (today's words), playful or dry. The pick is the group's, and
-- everyone in it gets nudges that way.
--
-- New table (names.json and the spec's data model):
--   group_nudge_voices  the owner's pick, one row per group that ever made
--                       one: the voice, who picked it and when
--
-- Who reads what:
--   members   read their group's pick (is_group_member)
--   nobody    writes it from the phone but through set_nudge_voice
--   nobody    signed out reads or runs anything here
--
-- New server functions:
--   set_nudge_voice    the owner picks, for a group with Rounds+
--   nudge_voice        the voice that counts now, for a member
--   nudge_voice_now    the rule itself, in one place: the pick while the
--                      group has Rounds+ (group_has_plus), standard
--                      otherwise. Internal
--   voice_nudge        the trigger that writes the voice onto a nudge
--
-- When Rounds+ ends the pick is kept and stops counting, so nudges are
-- Standard again; it counts again the moment Rounds+ is back (Decided 23).
-- Nothing runs when a pass lapses or renews: the question is asked as each
-- nudge is written.
--
-- A nudge keeps the voice it was sent in (Decided 24): the trigger puts it
-- in the row's data as it is written, so the push, which send-push words,
-- and the bell agree whatever is picked later. A Standard nudge's data has
-- no voice, exactly as before. It is a trigger and not a change to
-- notify_people, the one writer of notifications, whose rules on who is
-- told don't change.
--
-- The nudges are rsvp_nudge, event_nudge (by the host and by Rounds),
-- poll_nudge, santa_nudge and balance_nudge. A one-off has no group, so its
-- nudges are always Standard. Reminders, chat and birthdays have no voice.
--
-- No new error code: RD001 not_signed_in, RD006 not_a_member, RD021
-- not_owner and RD105 plus_only are the ones that exist; 23514 for a voice
-- that isn't one of the three and 23502 for none. RD120 is still free.
--
-- Every function here sets search_path to pg_catalog, then pg_temp last,
-- and names every table and function with its schema.


-- Table ----------------------------------------------------------------------------------

create table public.group_nudge_voices (
  group_id uuid primary key references public.groups (id) on delete cascade,
  voice text not null,
  picked_by uuid references public.profiles (id) on delete set null,
  picked_at timestamptz not null default now(),
  constraint group_nudge_voices_voice_known check (voice in ('standard', 'playful', 'dry'))
);

comment on table public.group_nudge_voices is
  'How a Rounds+ group''s nudges are worded, as its owner picked it (plus-2): one row per group that ever made a pick; none reads as standard. Kept when Rounds+ ends, and not counted until it is back: nudge_voice answers the voice that counts now. Members read their group''s. Written only by set_nudge_voice. Goes with its group.';
comment on column public.group_nudge_voices.voice is
  'standard (today''s words), playful or dry. The pick, which counts only while the group has Rounds+.';
comment on column public.group_nudge_voices.picked_by is
  'The owner who picked it. It stays the group''s pick after they leave or hand the group over; null only once their profile is gone.';
comment on column public.group_nudge_voices.picked_at is
  'When this voice was picked. Picking the same voice again doesn''t move it.';

create index group_nudge_voices_picked_by_idx on public.group_nudge_voices (picked_by);

alter table public.group_nudge_voices enable row level security;

revoke all on table public.group_nudge_voices from public, anon, authenticated;
grant select on public.group_nudge_voices to authenticated;

create policy "Members read their group's nudge voice"
  on public.group_nudge_voices
  for select
  to authenticated
  using (public.is_group_member(group_id));


-- The voice that counts now ----------------------------------------------------------------

create function public.nudge_voice_now(group_id uuid)
returns text
language sql
stable
set search_path = pg_catalog, pg_temp
as $$
  select coalesce(
    (select v.voice
       from public.group_nudge_voices v
      where v.group_id = nudge_voice_now.group_id
        and public.group_has_plus(v.group_id)),
    'standard');
$$;

comment on function public.nudge_voice_now(uuid) is
  'The voice a group''s nudges are worded in right now: its owner''s pick while the group has Rounds+ (group_has_plus), standard otherwise, and for a group with no pick or no such group. The one place this rule is written: nudge_voice and the trigger voice_nudge read it. Internal: it doesn''t ask who is calling.';

revoke all on function public.nudge_voice_now(uuid) from public, anon, authenticated;

create function public.nudge_voice(group_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- standard, playful or dry: the voice the group's nudges are worded in now,
-- for a member of it.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
begin
  if auth.uid() is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(nudge_voice.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return public.nudge_voice_now(nudge_voice.group_id);
end;
$$;

comment on function public.nudge_voice(uuid) is
  'The voice the group''s nudges are worded in right now, for an active member: playful or dry while the group has Rounds+ and its owner picked it, standard otherwise (plus-2). Errors: RD001 not_signed_in, RD006 not_a_member (no such group, or not an active member).';

revoke all on function public.nudge_voice(uuid) from public, anon, authenticated;
grant execute on function public.nudge_voice(uuid) to authenticated;


-- The owner's pick -------------------------------------------------------------------------

create function public.set_nudge_voice(group_id uuid, voice text)
returns void
language plpgsql
volatile
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Every nudge written in the group from now on has this voice, while the
-- group has Rounds+. The same voice again succeeds and changes nothing.
-- Errors, checked in this order:
--   RD001 not_signed_in       no signed-in caller
--   RD006 not_a_member        no such group, or the caller isn't an active
--                             member of it
--   RD021 not_owner           the caller isn't the group's owner
--   RD105 plus_only           the group doesn't have Rounds+ now
--                             (group_has_plus), whatever the voice
--   23514 check_violation     not standard, playful or dry
--   23502 not_null_violation  no voice
-- Holds the group's row, so it takes turns with a transfer. One write.
declare
  caller constant uuid := auth.uid();
  current_owner uuid;
begin
  if caller is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;

  if not public.is_group_member(set_nudge_voice.group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  select g.owner_id into current_owner
    from public.groups g
   where g.id = set_nudge_voice.group_id
     for no key update;

  if current_owner is distinct from caller then
    raise exception using errcode = 'RD021', message = 'not_owner';
  end if;

  if not public.group_has_plus(set_nudge_voice.group_id) then
    raise exception using errcode = 'RD105', message = 'plus_only';
  end if;

  insert into public.group_nudge_voices as v (group_id, voice, picked_by)
  values (set_nudge_voice.group_id, set_nudge_voice.voice, caller)
  on conflict on constraint group_nudge_voices_pkey do update
     set voice = excluded.voice,
         picked_by = excluded.picked_by,
         picked_at = excluded.picked_at
   where v.voice <> excluded.voice;
end;
$$;

comment on function public.set_nudge_voice(uuid, text) is
  'The owner of a group with Rounds+ picks how its nudges are worded: standard, playful or dry (plus-2). It counts for every nudge written from now on; one already sent keeps its voice. Errors: RD001 not_signed_in, RD006 not_a_member, RD021 not_owner, RD105 plus_only (the group doesn''t have Rounds+), 23514 not one of the three, 23502 none given.';

revoke all on function public.set_nudge_voice(uuid, text) from public, anon, authenticated;
grant execute on function public.set_nudge_voice(uuid, text) to authenticated;


-- The voice on each nudge --------------------------------------------------------------------

create function public.voice_nudge()
returns trigger
language plpgsql
set search_path = pg_catalog, pg_temp
as $$
-- A nudge about to be written in a group gets that group's voice in its
-- data, unless it is standard: then the row is as it always was. Every
-- nudge is written by notify_people, so this runs as the database's owner.
declare
  voice constant text := public.nudge_voice_now(new.group_id);
begin
  if voice <> 'standard' then
    new.data := new.data || pg_catalog.jsonb_build_object('voice', voice);
  end if;
  return new;
end;
$$;

comment on function public.voice_nudge() is
  'Trigger function: puts the group''s voice (nudge_voice_now) into a new nudge''s data as "voice", playful or dry; a Standard nudge gets none (plus-2). send-push words the push by it, and the bell reads it, so both keep the voice the nudge was sent in.';

revoke all on function public.voice_nudge() from public, anon, authenticated;

create trigger notifications_voice_nudge
  before insert on public.notifications
  for each row
  when (new.group_id is not null
        and new.kind in ('rsvp_nudge', 'event_nudge', 'poll_nudge', 'santa_nudge', 'balance_nudge'))
  execute function public.voice_nudge();

-- The column's comment lists what data can hold; add this at its end.
do $$
begin
  execute pg_catalog.format(
    'comment on column public.notifications.data is %L',
    pg_catalog.col_description('public.notifications'::pg_catalog.regclass, (
        select a.attnum
          from pg_catalog.pg_attribute a
         where a.attrelid = 'public.notifications'::pg_catalog.regclass
           and a.attname = 'data'))
      || ' A nudge (rsvp_nudge, event_nudge, poll_nudge, santa_nudge, balance_nudge) also has voice, playful or dry, when its group''s nudges were worded that way as it was written (plus-2); none is standard.');
end;
$$;

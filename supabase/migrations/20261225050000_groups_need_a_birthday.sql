-- Someone in a group has a birthday.
--
-- Since 20261216235100_profiles_birthday_optional a profile made on the
-- website may have none yet. App 1.6 asks for it on Your profile before
-- anyone can join or start a group, so it never lets one in. App 1.5
-- doesn't ask, and can't read a group with a member who has none: its Home
-- and Crew don't load for anyone in the group who is still on 1.5.
--
-- So the database refuses instead, as it did for every profile before then:
-- join_group, start_group, and coming back to a group, raise RD002
-- no_profile while the caller has no birthday, and nothing is written.
-- App 1.6 answers RD002 by opening Your profile. Someone with a birthday,
-- and a one-off, which has no memberships, are not affected.
--
-- No new error codes. Production has no such profile (checked Dec 24, 2026).

create function public.refuse_no_birthday()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, pg_temp
as $$
-- Before a membership starts, or starts again: the person's profile has a
-- birthday (the month and day are set together, profiles_birthday_whole).
-- Runs as its owner, like refuse_deleted_account beside it, so what the
-- caller may read of the profile doesn't matter.
begin
  if exists (
    select 1 from public.profiles p
     where p.id = new.user_id
       and p.birth_month is null
  ) then
    raise exception using errcode = 'RD002', message = 'no_profile';
  end if;
  return new;
end;
$$;

comment on function public.refuse_no_birthday() is
  'Trigger: a membership can''t start, or start again, while the person''s profile has no birthday (a profile made on the website, Sprint 18). Raises RD002 no_profile, which the app answers with Your profile. App 1.5 can''t read a group with a member who has none.';

revoke all on function public.refuse_no_birthday() from public, anon, authenticated;

create trigger memberships_refuse_no_birthday
  before insert or update of left_at on public.memberships
  for each row
  when (new.left_at is null)
  execute function public.refuse_no_birthday();

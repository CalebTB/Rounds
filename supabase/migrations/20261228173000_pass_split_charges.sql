-- Rounds+ piece 3 (plus-3), Part M: what each split of a pass shares out,
-- as every member of the group sees it (docs/sprints/plus-plan.md; Caleb's
-- yes to this function, Dec 28, 2026).
--
-- An opened pass's cost says "Yearly · Sam paid Apple on Jan 9", and Settle
-- up says "Yearly · $24.99 split 7 ways". The plan and the day are on the
-- charge (pass_charges), which nobody reads through the API, and pass_cost
-- answers only the buyer, and only for their newest charge.
--
-- New here:
--   pass_split_charges  the plan and the day Apple charged, for each of a
--                       group's pass costs.
--
-- Who can do what:
--   Signed out (anon): nothing.
--   An active member of the group: reads the plan and the day of a charge
--     once its buyer has split it. The cost and its shares are theirs to
--     read already. They still read nothing of a charge that isn't split,
--     and never the currency, Apple's id, the period's end or a refund.
--   Someone outside the group, and someone who has left it: not_a_member.
--
-- No table changes and no new error code: the next free one is still RD125.

create function public.pass_split_charges(target_group_id uuid)
returns table (
  expense_id uuid,
  plan text,
  charged_at timestamptz
)
language plpgsql
stable
security definer
set search_path = pg_catalog, pg_temp
as $$
-- One row per pass's cost in the group, the newest charge first: the cost,
-- yearly or monthly, and when Apple charged it.
-- Errors, checked in this order:
--   RD001 not_signed_in  no signed-in caller
--   RD006 not_a_member   no such group, or the caller isn't an active
--                        member of it
begin
  if auth.uid() is null then
    raise exception using errcode = 'RD001', message = 'not_signed_in';
  end if;
  if pass_split_charges.target_group_id is null
     or not public.is_group_member(pass_split_charges.target_group_id) then
    raise exception using errcode = 'RD006', message = 'not_a_member';
  end if;

  return query
  select x.id, c.plan, c.charged_at
    from public.expenses x
    join public.pass_charges c on c.id = x.pass_charge_id
   where x.group_id = pass_split_charges.target_group_id
   order by c.charged_at desc, x.id;
end;
$$;

comment on function public.pass_split_charges(uuid) is
  'What each of a group''s pass costs shares out, for any active member: expense_id, plan (yearly or monthly) and charged_at, the newest first. A charge nobody has split isn''t in it. Errors: RD001 not_signed_in, RD006 not_a_member.';

revoke all on function public.pass_split_charges(uuid) from public, anon, authenticated;
grant execute on function public.pass_split_charges(uuid) to authenticated;

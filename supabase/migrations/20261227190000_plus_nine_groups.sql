-- Rounds+ piece 1: one person can hold a pass for nine groups at once, where
-- it was three (Caleb, Dec 27, 2026: no limit on how many groups one person
-- can buy Rounds+ for, with nine as the real ceiling, "9 should be fine").
--
-- Apple allows one live subscription per subscription group, so each pass a
-- person holds at once needs a subscription group of its own in App Store
-- Connect, with a yearly and a monthly product. app_config's plus_slots is
-- how many of those there are. The pass's migration (20261225210000) set it
-- to 3 and already built everything else for 1 to 9: group_passes.slot's
-- check, plus_product_id, start_plus_purchase and record_plus_notice. So the
-- value is all that changes here.
--
-- What it means:
--   - start_plus_purchase hands out slots 1 to 9, the lowest one Apple isn't
--     still charging the caller for. Someone paying for nine groups at once
--     gets RD095 plus_no_slot for a tenth, as a fourth did before.
--   - record_plus_notice already knew all nine slots' products, so a notice
--     for com.calebbyers.rounds.plus.<4..9>.yearly or .monthly was never
--     unknown. Nothing changes there.
--   - The 18 products have to exist in App Store Connect before anyone can
--     buy with slots 4 to 9 (supabase/functions/apple-notices/README.md).
--     Until they do, the App Store has nothing to sell for those slots and
--     the phone's purchase fails there, before the server hears of it.
--
-- No table, column, policy, function, grant or comment changes: app_config's
-- comment says what plus_slots is, not its number.

do $$
begin
  update public.app_config
     set value = '9'
   where key = 'plus_slots';
  if not found then
    raise exception 'app_config has no plus_slots to raise';
  end if;
end;
$$;

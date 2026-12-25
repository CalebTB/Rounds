-- The birthday plan ships in 1.6.0 (Caleb, Dec 18, 2026).
--
-- 20261218180000_birthday_card.sql set birthday_plan_min_app_version to
-- "1.7.0" and left the version for release prep to confirm. Phones at or
-- above it get the plan's pushes (the heads-up, the last call, the card on
-- the day); people whose latest phone is below it keep the week-ahead
-- birthday push, and the birthday person's push there says "Update Rounds
-- to open it".
--
-- Changed:
--   app_config   birthday_plan_min_app_version "1.7.0" to "1.6.0"

update public.app_config
   set value = '"1.6.0"'
 where key = 'birthday_plan_min_app_version';

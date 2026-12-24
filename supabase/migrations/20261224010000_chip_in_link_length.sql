-- A birthday chip-in's gift link can be as long as a wish's link.
--
-- bday-3 (Decided 3) capped it at pay_link_max_length, 100 characters. Many
-- shop links are longer, and a chip-in's link is what marks the matching
-- wish, so it takes the wish links' limit instead, wish_link_url_max_length
-- (2,000). Raised at Caleb's word, Dec 23, 2026. The pay links people put on
-- their profile keep pay_link_max_length.
--
-- Replaces chip_in_details, same signature and grants; only the link's
-- limit changes. start_chip_in and change_chip_in read it through here.

create or replace function public.chip_in_details(
  gift text, link text, target_cents integer,
  out clean_gift text, out clean_link text)
language plpgsql
stable
set search_path = pg_catalog, pg_temp
as $$
-- Errors:
--   23514 chip_in_bad  an empty gift, a gift over event_title_max_length,
--                      a link over wish_link_url_max_length, or a target
--                      not above zero or over expense_amount_max_cents
declare
  gift_max integer;
  link_max integer;
  amount_max integer;
begin
  select (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'event_title_max_length'),
         (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'wish_link_url_max_length'),
         (select (c.value #>> '{}')::integer from public.app_config c
           where c.key = 'expense_amount_max_cents')
    into gift_max, link_max, amount_max;
  if gift_max is null or link_max is null or amount_max is null then
    raise exception 'app_config has no value for event_title_max_length, wish_link_url_max_length or expense_amount_max_cents';
  end if;

  clean_gift := pg_catalog.regexp_replace(
    coalesce(chip_in_details.gift, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  clean_link := nullif(pg_catalog.regexp_replace(
    coalesce(chip_in_details.link, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g'), '');

  if clean_gift = ''
     or pg_catalog.char_length(clean_gift) > gift_max
     or pg_catalog.char_length(coalesce(clean_link, '')) > link_max
     or chip_in_details.target_cents is null
     or chip_in_details.target_cents <= 0
     or chip_in_details.target_cents > amount_max
  then
    raise exception using errcode = '23514', message = 'chip_in_bad';
  end if;
end;
$$;

comment on function public.chip_in_details(text, text, integer) is
  'A chip-in''s gift and link trimmed (an empty link is null), or 23514 chip_in_bad when the gift is empty or over event_title_max_length, the link over wish_link_url_max_length, or the target not above zero or over expense_amount_max_cents. Internal.';

comment on column public.birthday_chip_ins.link is
  'Where the gift is, trimmed, at most wish_link_url_max_length characters, or null when there is none. A wish on the birthday person''s list with the same link reads as the chip-in''s gift (Decided 8).';

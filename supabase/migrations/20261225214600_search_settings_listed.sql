-- search-1 Part A, after the Rounds+ pass merged first (Dec 25, 2026).
--
-- app_config's comment lists every key. The search migration just before this
-- one wrote that comment out in full, from the text as it stood before the
-- pass's migration (20261225210000) added plus_slots and plus_test_switch to
-- it, so on a database that has both, the pass's two keys dropped out of the
-- list. This puts them back, in the pass's own words, before the last
-- sentence. No table, policy, function or value changes.

do $$
declare
  ending constant text := ' Readable without signing in.';
  words constant text := pg_catalog.obj_description('public.app_config'::pg_catalog.regclass);
begin
  if words is null or pg_catalog.right(words, pg_catalog.length(ending)) <> ending then
    raise exception 'app_config''s comment no longer ends with "%"', ending;
  end if;
  if pg_catalog.strpos(words, 'plus_slots') > 0 then
    return;
  end if;
  execute pg_catalog.format(
    'comment on table public.app_config is %L',
    pg_catalog.rtrim(pg_catalog.left(words, pg_catalog.length(words) - pg_catalog.length(ending)), '.')
      || '; plus_slots (how many groups one person can hold a Rounds+ pass for at once: one App Store subscription group per slot) and plus_test_switch (true only on a test database: lets set_test_plus turn a test pass on; false on live).'
      || ending);
end;
$$;

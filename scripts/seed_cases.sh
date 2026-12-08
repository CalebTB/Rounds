#!/usr/bin/env bash
# Loads the test people's cases (supabase/seeds/cases.sql) into the LOCAL
# stack, after `supabase db reset --local`. Never the live project: the
# database URL comes from `supabase status`, which only knows the local one.
#
#   supabase db reset --local && scripts/seed_cases.sh
#   scripts/seed_cases.sh --check   runs supabase/seeds/cases_test.sql, which
#                                   loads the cases inside a transaction,
#                                   checks each person's case and rolls back
#
# One transaction: the cases all load, or none do. Prints Morgan's invite code.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"

if [ "${1:-}" = "--check" ]; then
  cd "$root" && exec supabase test db supabase/seeds/cases_test.sql
fi
cases="$root/supabase/seeds/cases.sql"

db_url="$(cd "$root" && supabase status -o env 2>/dev/null | sed -n 's/^DB_URL="\(.*\)"$/\1/p')"
case "$db_url" in
  postgresql://*@127.0.0.1:*|postgresql://*@localhost:*) ;;
  *) echo "seed_cases: no local database (is the stack running?): '$db_url'" >&2; exit 1 ;;
esac

if command -v psql >/dev/null 2>&1; then
  psql "$db_url" --no-psqlrc --quiet --single-transaction -v ON_ERROR_STOP=1 -f "$cases"
else
  # No psql on this machine: use the one in the local database's container.
  # The first project_id is the local stack's; the [remotes.*] tables
  # below it (staging, since Dec 7) carry their own.
  project="$(sed -n 's/^project_id = "\(.*\)"$/\1/p' "$root/supabase/config.toml" | head -n 1)"
  docker exec -i "supabase_db_${project}" \
    psql -U postgres --no-psqlrc --quiet --single-transaction -v ON_ERROR_STOP=1 -f - < "$cases"
fi
echo "seed_cases: loaded the test people's cases"

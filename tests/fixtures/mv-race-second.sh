#!/bin/sh
set -eu

: "${FRL_TEST_MV_COUNT:?}"
: "${FRL_TEST_RACE_TARGET:?}"
: "${FRL_TEST_REAL_MV:?}"

count=0
if [ -f "$FRL_TEST_MV_COUNT" ]; then
  count=$(sed -n '1p' "$FRL_TEST_MV_COUNT")
fi
count=$((count + 1))
printf '%s\n' "$count" > "$FRL_TEST_MV_COUNT"

if [ "$count" -eq 2 ]; then
  mkdir "$FRL_TEST_RACE_TARGET"
  printf 'attacker-owned\n' > "$FRL_TEST_RACE_TARGET/race-marker"
fi

exec "$FRL_TEST_REAL_MV" "$@"

#!/bin/sh
set -eu

: "${FRL_TEST_ARCHIVE:?}"

output=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o)
      [ "$#" -ge 2 ] || exit 2
      output=$2
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

[ -n "$output" ] || exit 2
cp "$FRL_TEST_ARCHIVE" "$output"

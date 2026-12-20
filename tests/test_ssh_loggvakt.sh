#!/usr/bin/env bash
set -uo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
script="$script_dir/ssh-loggvakt.sh"
sample="$script_dir/testdata/auth-example.txt"

assert_exit() {
  local expected="$1"
  shift
  local actual=0
  "$@" >/dev/null 2>&1 || actual=$?
  if [[ "$actual" != "$expected" ]]; then
    printf 'FAIL: förväntade exit %s men fick %s: %s\n' "$expected" "$actual" "$*" >&2
    exit 1
  fi
  printf 'PASS: exit %s – %s\n' "$expected" "$*"
}

assert_exit 0 bash "$script" --help
assert_exit 0 bash "$script" --version
assert_exit 1 bash "$script" --file "$sample" --threshold 3
assert_exit 0 bash "$script" --file "$sample" --threshold 4
assert_exit 2 bash "$script" --file "$sample" --threshold 0
assert_exit 2 bash "$script" --bad-flag
assert_exit 2 bash "$script" --file
assert_exit 3 bash "$script" --file "$script_dir/testdata/finns-inte.txt"

output="$(bash "$script" --file "$sample" --threshold 3)" || status=$?
if [[ "$output" != *'192.0.2.10'* ]] || [[ "$output" != *'Totalt antal misslyckade inloggningar: 5'* ]]; then
  printf 'FAIL: oväntad rapport\n' >&2
  exit 1
fi
printf 'PASS: rapporten räknar försök och visar IP-adress\n'
printf 'Alla tester godkända.\n'

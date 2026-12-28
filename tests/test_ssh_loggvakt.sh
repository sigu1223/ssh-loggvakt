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

# En flagga direkt efter --file eller --threshold är inget värde.
assert_missing_value() {
  local flag="$1" message code=0
  message="$(bash "$script" "$@" 2>&1 >/dev/null)" || code=$?
  if [[ "$code" != 2 || "$message" != "Fel: $flag kräver "* ]]; then
    printf 'FAIL: väntade argumentfel för %s, fick exit %s och "%s"\n' "$flag" "$code" "$message" >&2
    exit 1
  fi
  printf 'PASS: saknat värde för %s före %s\n' "$flag" "$2"
}

assert_missing_value --file --help
assert_missing_value --file --threshold 3
assert_missing_value --threshold --file "$sample"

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

# Issue #3: ogiltiga IP-adresser ska inte räknas som IP.
invalid_ip="$script_dir/testdata/auth-invalid-ip.txt"
assert_exit 1 bash "$script" --file "$invalid_ip" --threshold 1
# 999.999.999.999 förekommer 3 gånger och får inte ge falsk varning vid gräns 3.
assert_exit 0 bash "$script" --file "$invalid_ip" --threshold 3

status=0
output="$(bash "$script" --file "$invalid_ip" --threshold 1)" || status=$?
if [[ "$output" != *'Totalt antal misslyckade inloggningar: 2'* ]] ||
   [[ "$output" != *'Ignorerade rader med ogiltig IP-adress: 8'* ]] ||
   [[ "$output" != *'203.0.113.5'* ]] || [[ "$output" != *'2001:db8::1 '* ]] ||
   [[ "$output" == *'999.999.999.999 '* ]] || [[ "$output" == *'deadbeef '* ]]; then
  printf 'FAIL: ogiltiga IP-adresser hanteras fel\n' >&2
  exit 1
fi
printf 'PASS: ogiltiga IP-adresser ignoreras och rapporteras\n'

# Giltigt exempel ska inte visa raden om ignorerade rader.
output="$(bash "$script" --file "$sample" --threshold 4)" || status=$?
if [[ "$output" == *'Ignorerade rader'* ]]; then
  printf 'FAIL: ignorerade rader visas trots att alla IP-adresser är giltiga\n' >&2
  exit 1
fi
printf 'PASS: ingen ignorerad-rad för giltig testdata\n'
printf 'Alla tester godkända.\n'

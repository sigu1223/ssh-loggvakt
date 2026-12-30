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

# Issue #11: Gränsen 1 gör att en enda felräknad rad skulle ge en varning.
assert_no_failures() {
  local description="$1" file="$2" report code=0
  report="$(bash "$script" --file "$file" --threshold 1 2>&1)" || code=$?
  if [[ "$code" != 0 ||
        "$report" != *$'\nTotalt antal misslyckade inloggningar: 0\n'* ||
        "$report" != *$'\nAntal unika IP-adresser: 0\n'* ||
        "$report" != *'Inga matchande SSH-inloggningsfel hittades.'* ||
        "$report" == *'VARNING'* ]]; then
    printf 'FAIL: %s (exit %s)\n%s\n' "$description" "$code" "$report" >&2
    exit 1
  fi
  printf 'PASS: %s – 0 försök, 0 IP-adresser, ingen varning, exit 0\n' "$description"
}

zero_log="$(mktemp)" || exit 1
trap 'rm -f -- "$zero_log"' EXIT
assert_no_failures 'Tom loggfil' "$zero_log"

printf '%s\n' 'Dec 20 12:00:07 kali sshd[1005]: Accepted password for demo from 192.0.2.10 port 54005 ssh2' > "$zero_log" || exit 1
assert_no_failures 'Enbart lyckad SSH-inloggning' "$zero_log"

printf 'Alla tester godkända.\n'

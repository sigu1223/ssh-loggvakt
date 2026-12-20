#!/usr/bin/env bash
# SSH LoggVakt – enkel, defensiv analys av misslyckade SSH-inloggningar.
# Körs lokalt och gör inga ändringar i systemet.

set -uo pipefail

VERSION="0.1.0"
LOG_FILE=""
THRESHOLD="3"

show_help() {
  cat <<'HELP'
SSH LoggVakt – hitta upprepade misslyckade SSH-inloggningar.

Användning:
  ./ssh-loggvakt.sh --file SÖKVÄG [--threshold ANTAL]
  ./ssh-loggvakt.sh --help
  ./ssh-loggvakt.sh --version

Flaggor:
  --file SÖKVÄG       Loggfil att analysera (obligatorisk)
  --threshold ANTAL   Antal fel som ger varning, 1–999 (standard: 3)
  --help              Visa hjälptext
  --version           Visa versionsnummer

Exempel:
  ./ssh-loggvakt.sh --file testdata/auth-example.txt
  ./ssh-loggvakt.sh --file /var/log/auth.log --threshold 5

Exit-koder:
  0  Inga varningar / hjälp / version
  1  En eller flera IP-adresser över varningsgränsen
  2  Felaktiga argument
  3  Filen finns inte eller är inte läsbar
  4  Fel miljö eller saknat beroende

Obs! Programmet läser bara loggar. Det blockerar inte IP-adresser.
HELP
}

error() {
  printf 'Fel: %s\n' "$1" >&2
}

while (($# > 0)); do
  case "$1" in
    --help)
      show_help
      exit 0
      ;;
    --version)
      printf 'SSH LoggVakt %s\n' "$VERSION"
      exit 0
      ;;
    --file)
      if (($# < 2)) || [[ -z "$2" ]]; then
        error '--file kräver en sökväg.'
        exit 2
      fi
      LOG_FILE="$2"
      shift 2
      ;;
    --threshold)
      if (($# < 2)) || [[ -z "$2" ]]; then
        error '--threshold kräver ett heltal mellan 1 och 999.'
        exit 2
      fi
      THRESHOLD="$2"
      shift 2
      ;;
    *)
      error "Okänt argument: $1 (använd --help)."
      exit 2
      ;;
  esac
done

if [[ -z "$LOG_FILE" ]]; then
  error 'Ange en loggfil med --file. Se --help.'
  exit 2
fi

if [[ ! "$THRESHOLD" =~ ^[1-9][0-9]{0,2}$ ]]; then
  error 'Gränsvärdet ska vara ett heltal mellan 1 och 999.'
  exit 2
fi

if [[ "$(uname -s)" != "Linux" ]] || ((BASH_VERSINFO[0] < 4)); then
  error 'Skriptet kräver Linux och Bash version 4 eller senare.'
  exit 4
fi

if ! command -v sort >/dev/null 2>&1; then
  error 'Det nödvändiga programmet sort saknas.'
  exit 4
fi

if [[ ! -f "$LOG_FILE" ]]; then
  error "Loggfilen finns inte eller är ingen vanlig fil: $LOG_FILE"
  exit 3
fi

if [[ ! -r "$LOG_FILE" ]]; then
  error "Du saknar läsbehörighet för: $LOG_FILE"
  exit 3
fi

declare -A failures=()
total_failures=0

# Matcha vanliga sshd-rader: "Failed password ... from IP port NUMMER".
# IP fångas som en begränsad sträng med tecken som finns i IPv4/IPv6-adresser.
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ "$line" == *sshd* ]] || continue

  if [[ "$line" =~ Failed[[:space:]]+(password|publickey).*from[[:space:]]+([0-9a-fA-F:.]+)[[:space:]]+port[[:space:]]+[0-9]+ ]]; then
    ip="${BASH_REMATCH[2]}"
    failures["$ip"]=$(( ${failures["$ip"]:-0} + 1 ))
    total_failures=$((total_failures + 1))
  fi
done < "$LOG_FILE"

printf '=== SSH LoggVakt %s ===\n' "$VERSION"
printf 'Loggfil: %s\n' "$LOG_FILE"
printf 'Varningsgräns: %s misslyckade försök per IP\n' "$THRESHOLD"
printf 'Totalt antal misslyckade inloggningar: %s\n' "$total_failures"
printf 'Antal unika IP-adresser: %s\n\n' "${#failures[@]}"

if ((${#failures[@]} == 0)); then
  printf 'Inga matchande SSH-inloggningsfel hittades.\n'
  exit 0
fi

printf '%-40s %8s  %s\n' 'IP-adress' 'Försök' 'Bedömning'
printf '%-40s %8s  %s\n' '---------' '------' '---------'

warnings=0
# Sortering ger samma utskrift vid varje körning, även med associativa arrayer.
while IFS= read -r ip; do
  count="${failures[$ip]}"
  if ((count >= THRESHOLD)); then
    label='VARNING – kontrollera i loggen'
    warnings=$((warnings + 1))
  else
    label='Under gränsen'
  fi
  printf '%-40s %8d  %s\n' "$ip" "$count" "$label"
done < <(printf '%s\n' "${!failures[@]}" | LC_ALL=C sort)

printf '\n'
if ((warnings > 0)); then
  printf 'Resultat: %s IP-adress(er) passerar varningsgränsen.\n' "$warnings"
  printf 'Observera: många försök är en indikator, inte ett bevis på angrepp.\n'
  exit 1
else
  printf 'Resultat: Inga IP-adresser passerar varningsgränsen.\n'
  exit 0
fi

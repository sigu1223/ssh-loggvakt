# Instruktioner för AI-agenter

## Projektkarta
- `ssh-loggvakt.sh`: primärt Bash-skript.
- `testdata/`: enbart fiktiv testdata för delning och tester.
- `tests/`: tester för funktioner och felhantering.
- `README.md`: installation, användning, logik och begränsningar.
- `VISION.md`: riktning och planerade funktioner.

## Kodstandard
- Använd Bash 4+ och citera variabler korrekt.
- Behåll fungerande `--help`, `--version`, exit-koder och begripliga felmeddelanden.
- Kontrollera all ny indata innan den används.
- Lägg till minst ett test per ändrat beteende.
- Testa med `bash -n` och med testsviten; kör ShellCheck om tillgängligt.

## Säkerhetsgränser (guardrails)
- Läs loggar lokalt; gör inga ändringar i dem.
- Kräv inte root och installera eller kör inte bakgrundstjänster.
- Lägg aldrig till automatisk IP-blockering, externa API-anrop eller dataöverföring
  utan uttryckligt projektbeslut och säkerhetsgranskning.
- Publicera aldrig verkliga loggar, tokens, hemligheter eller personuppgifter.
- Hitta inte på resultat från tester, recensioner eller PR-granskningar.
- Beskriv varje PR:s syfte, testning, AI-bidrag och mänskliga godkännande.

# Vision – SSH LoggVakt

## Problemområde
SSH-autentiseringsloggar kan innehålla många misslyckade inloggningar som
är besvärliga att överblicka manuellt.

## Målbild
Ett lättbegripligt, lokalt och säkert Bash-verktyg som ger en första indikation
på ovanligt många misslyckade SSH-inloggningar utan att förändra systemet.

## Långsiktig färdriktning
1. Stabil MVP för `Failed password` och `Failed publickey`.
2. Fler loggformat och tydligare validering av IP-adresser.
3. Valbart tidsfönster för att upptäcka täta misslyckade försök.
4. Export av anonymiserad statistik i CSV/JSON.
5. Automatiska Bash-tester, ShellCheck och säkerhetskontroller i GitHub Actions.

## Avgränsning
Projektet är ett analysverktyg, inte ett intrångsverktyg, lösenordsknäckare
eller en automatisk brandvägg. Mänsklig granskning krävs före åtgärder.

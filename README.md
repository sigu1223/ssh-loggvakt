# SSH LoggVakt

SSH LoggVakt är ett defensivt Bash-script som analyserar vanliga SSH-loggrader,
identifierar misslyckade inloggningar och markerar IP-adresser med många försök.
Det ändrar inga inställningar, kontaktar inga nätverkstjänster och blockerar inget.

## Syfte och mål

Målet är att ge en snabb, lokal översikt av misstänkta inloggningsmönster i en SSH-logg.
Projektet är byggt för Applied Script (AS20) och kan köras i Kali Linux.

## Flödesschema

```mermaid
flowchart TD
  A[Start och läs flaggor] --> B{Rätt OS, Bash och argument?}
  B -->|Nej| C[Visa fel och avsluta]
  B -->|Ja| D{Finns läsbar loggfil?}
  D -->|Nej| C
  D -->|Ja| E[Läs loggrader]
  E --> F[Räkna misslyckade SSH-försök per IP]
  F --> G{Antal över gränsvärdet?}
  G -->|Ja| H[Visa varning och exit 1]
  G -->|Nej| I[Visa normal status och exit 0]
```

## Systemkrav och installation

- Linux (testmiljö: Kali Linux)
- Bash 4 eller senare
- `sort` (standardverktyg i Kali)
- En läsbar fil med SSH-loggrader

```bash
chmod +x ssh-loggvakt.sh
./ssh-loggvakt.sh --help
```

## Användning

Börja med den medföljande **fiktiva** testloggen:

```bash
./ssh-loggvakt.sh --file testdata/auth-example.txt --threshold 3
```

Analysera en lokalt tillgänglig systemlogg när sådan finns och du har behörighet:

```bash
./ssh-loggvakt.sh --file /var/log/auth.log --threshold 5
```

I vissa Kali-installationer finns inte `/var/log/auth.log`. Då använder du en egen
exporterad textlogg eller testfilen. Undvik att samla eller publicera andra personers loggar.

| Flagga | Funktion |
| --- | --- |
| `--file SÖKVÄG` | Loggfil som ska läsas (obligatorisk) |
| `--threshold ANTAL` | Antal misslyckade försök som ger varning (standard 3) |
| `--help` | Visa instruktioner |
| `--version` | Visa version |

Ange ett värde direkt efter `--file` och `--threshold`. Om nästa argument
börjar med `--` får du ett felmeddelande och exitkod 2. För en fil vars namn
börjar med `--` kan du ange en sökväg som `./--exempel.log`.

## Felhantering och exit-koder

| Kod | Betydelse |
| --- | --- |
| 0 | Ingen varning, eller hjälp/version visades |
| 1 | En eller flera IP-adresser nådde varningsgränsen |
| 2 | Felaktiga/saknade argument |
| 3 | Loggfil saknas eller är inte läsbar |
| 4 | Fel operativsystem, för gammal Bash eller saknat beroende |

En **varning** innebär inte att en attack är bekräftad. Skriptet räknar främst
`Failed password` och `Failed publickey`-rader från `sshd` som har `from IP port`.
IP-adresser valideras: IPv4 (oktetter 0–255) och IPv6 (hex-grupper, max en `::`).
Rader med ogiltig adress räknas inte, men antalet visas som
`Ignorerade rader med ogiltig IP-adress` i rapporten. IPv4-mappade IPv6-adresser
(t.ex. `::ffff:192.0.2.1`) stöds ännu inte. Vissa loggformat och andra
autentiseringsfel stöds ännu inte. Ingen tidsbaserad korrelation görs i version 0.1.0.

## Skärmdump / demonstration

Efter körning i Kali: ta en skärmdump som `docs/demo.png`, och lägg till:

`![Demonstration i Kali Linux](docs/demo.png)`

Den läggs till när en faktisk testkörning är dokumenterad; ingen bild är
påhittad i detta startpaket.

## Testning

```bash
bash -n ssh-loggvakt.sh
bash tests/test_ssh_loggvakt.sh
```

Komplettera gärna med `shellcheck ssh-loggvakt.sh` när ShellCheck är installerat.

## Säkerhet och integritet

- Publicera inte verkliga autentiseringsloggar, personuppgifter eller tokens.
- `testdata/auth-example.txt` använder reserverade dokumentationsadresser.
- Skriptet begär inte `sudo` och blockerar aldrig klienter automatiskt.

## GitHub-process

Utveckla förbättringar i separata branches och dokumentera Issues, testresultat,
AI-stöd och en mänsklig granskning i varje Pull Request innan merge.

## Licens

SSH LoggVakt är tillgängligt under [MIT-licensen](LICENSE).

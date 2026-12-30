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
  F --> G{Når någon IP-adress varningsgränsen?}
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

## Exempel på en körning i Kali Linux

I den [fiktiva testloggen](testdata/auth-example.txt) finns fem misslyckade
inloggningsförsök från tre IP-adresser. Adressen `192.0.2.10` står för tre
försök och når därmed varningsgränsen. De andra två adresserna har ett
försök var.

![SSH LoggVakt visar en varning för 192.0.2.10 vid gränsen tre försök](docs/demo.png)

### Så räknas inloggningsförsöken

Av testfilens sju rader räknas fem. Skriptet hoppar över den lyckade
SSH-inloggningen (`Accepted password`) och raden från `sudo`.

```mermaid
flowchart TD
  A{"Finns fler rader?"} -->|Ja| B["Läs nästa loggrad"]
  A -->|Nej| R["Jämför antalet per IP med gränsen och visa rapporten"]
  B --> C{"Innehåller raden sshd?"}
  C -->|Nej| S["Hoppa över raden"]
  C -->|Ja| D{"Matchar raden ett inloggningsfel?"}
  D -->|Nej| S
  D -->|Ja| E["Hämta IP-adressen"]
  E --> F{"Är adressen giltig?"}
  F -->|Nej| G["Räkna raden som ogiltig"]
  F -->|Ja| H["Öka antalet för adressen och totalsumman med ett"]
  S --> A
  G --> A
  H --> A
```

[Loopen i skriptet](ssh-loggvakt.sh#L148-L162) letar efter `Failed password`
eller `Failed publickey` med en adress mellan `from` och `port`. Om adressen
underkänns räknas raden separat under **Ignorerade rader med ogiltig IP-adress**.

## Testning

```bash
bash -n ssh-loggvakt.sh
bash -n tests/test_ssh_loggvakt.sh
bash tests/test_ssh_loggvakt.sh
```

De två första kommandona kontrollerar syntaxen i skriptet och testfilen.
Det tredje kör testerna med fiktiva loggar. Två tester använder varningsgränsen 1
för att fånga även en enda felräknad rad. Både en tom fil och en fil med enbart
en lyckad SSH-inloggning ska ge 0 försök, 0 unika IP-adresser och exitkod 0
utan varning. En saknad fil ska fortfarande ge exitkod 3.

<details>
<summary>Visa testresultat och ett exempel på felhantering i Kali Linux</summary>

Bilden visar en tidigare körning där alla 16 dåvarande tester gick igenom.
De två testerna ovan tillkom senare. Längst ner i bilden visas en manuell kontroll
med `--file --help`. Eftersom sökvägen efter `--file` saknas ger skriptet
ett felmeddelande och exitkod `2`.

![Terminalen visar 16 godkända tester och exitkod 2 när --file saknar sökväg](docs/tester.png)

</details>

Komplettera gärna med `shellcheck ssh-loggvakt.sh` när ShellCheck är installerat.

### Felsökning i Kali Linux

Första körningen gav noll träffar. Efter ett nytt inloggningsförsök och
en ny export av loggen gav samma skript en varning vid samma gräns.
[Se felsökningen steg för steg med bilder och talstöd](docs/felsokning/README.md).

## Säkerhet och integritet

- Publicera inte verkliga autentiseringsloggar, personuppgifter eller tokens.
- `testdata/auth-example.txt` använder reserverade dokumentationsadresser.
- Skriptet begär inte `sudo` och blockerar aldrig klienter automatiskt.

## GitHub-process

Utveckla förbättringar i separata branches och dokumentera Issues, testresultat,
AI-stöd och en mänsklig granskning i varje Pull Request innan merge.

## Licens

SSH LoggVakt är tillgängligt under [MIT-licensen](LICENSE).

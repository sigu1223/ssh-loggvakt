# Felsökning i Kali Linux

[Tillbaka till projektet](../../README.md#testning)

Bilderna visar ett lokalt SSH-test. Tabellerna sammanfattar händelserna i systemjournalen. Skärmdumparna visar skriptets egna rapporter.

## 1. Från noll träffar till en varning

![Felsökningen i sex steg från första rapporten till en varning och exitkod 1](oversikt.png)

> Jag testade SSH LoggVakt på min egen dator i Kali Linux. Jag satte gränsen till ett försök för att direkt se om skriptet upptäckte ett lösenordsfel. Först fick jag noll träffar. För att förstå varför jämförde jag rapporten med det som SSH-servern hade registrerat.

## 2. Tiden gick ut före inloggningen

| Händelse | Betydelse | Räknade försök |
| --- | --- | ---: |
| `Invalid user` | Användarnamnet var okänt. | 0 |
| `Timeout before authentication` | Tiden för inloggning gick ut. | 0 |

> Jag öppnade systemjournalen, där Linux sparar händelser från SSH-servern. Där såg jag att användarnamnet var okänt och att tiden gick ut. Jag hittade ingen rad som sa att servern hade underkänt ett lösenord.

## 3. Varför visade skriptet noll?

![Första körningen visar noll misslyckade inloggningar och noll unika IP-adresser](forsta-rapporten.png)

> Jag sparade SSH-händelserna i en tillfällig fil. Skriptet läste filen rad för rad och letade efter `Failed password` eller `Failed publickey` med en giltig IP-adress och ett portnummer. Inga rader matchade. Därför var noll rätt resultat, trots att jag hade försökt logga in.

**I terminalen** skapar `mktemp` en tillfällig fil. `journalctl` hämtar SSH-händelser från den aktuella uppstarten. `grep -F` väljer rader som innehåller `127.0.0.1` och `>` sparar dem i filen. Jag anger filen med `--file` och varningsgränsen med `--threshold 1`.

## 4. En av tre händelser räknades

| Händelse | Betydelse | Räknade försök |
| --- | --- | ---: |
| `Invalid user` | Användarnamnet var okänt. | 0 |
| `Failed password` | Servern nekade inloggningen. | 1 |
| `Connection closed` | Anslutningen stängdes. | 0 |

> Jag gjorde om testet. Den här gången såg jag `Failed password` i journalen. Det fanns tre rader om samma anslutning, men bara den med lösenordsfelet matchade skriptets villkor. Därför förväntade jag mig exakt en träff.

## 5. En träff gav en varning

![Andra körningen visar ett försök från 127.0.0.1, en varning och exitkod 1](andra-rapporten.png)

> Jag sparade om filen med de nya loggraderna och körde samma skript igen. Nu såg jag ett försök från `127.0.0.1`, alltså min egen dator. Det räckte för en varning eftersom gränsen var ett. Jag kontrollerade också exitkoden. Ett betyder här att varningsgränsen nåddes.

**I terminalen** visar `echo $?` exitkoden från kommandot jag körde precis innan.

**Slutsats**

> Jag behövde aldrig ändra koden eller varningsgränsen. Det som ändrades var innehållet i filen. Skriptet läser filen när jag startar det, så jag behövde uppdatera filen och köra det igen. Varningen syns i terminalen och ingen blockeras.

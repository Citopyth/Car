# carscan.sh – WLAN-Präsenzmessung am Auto (Termux)

Das Script prüft, ob ein WLAN-Sender mit dem Auto mitfährt. Das Prinzip: Ein Sender, der sowohl am Auto am
Ausgangsort als auch an einem anderen Ort (Fahrtest) auftaucht, reist mit.

Es läuft **auf dem Handy in Termux**, nicht in der Cloud. Bis zum 06.12.2026 war es versehentlich als Setup-Script der
Cloud-Umgebung „Standard“ eingetragen. Dort musste es scheitern, denn es gibt keinen Termux-Pfad, kein WLAN und keine
Argumente beim Aufruf. Diese Datei ist der Text aus diesem Setup-Script, unverändert übernommen. Nur der abschließende
Zeilenumbruch ist ergänzt.

## Voraussetzungen

- Die App **Termux:API** und `pkg install termux-api jq`.
- Termux:API braucht die **Standortberechtigung**, und die Standortdienste müssen eingeschaltet sein. Sonst kommen 0 APs.

## Labels

| Label | Messort |
|-------|---------|
| `B`, `C` | am Auto, am Ausgangsort (`HOME_LABELS`) |
| `D` | Fahrtest an einem anderen Ort (`MOVE_LABEL`) |
| andere, z. B. `A` | frei verwendbar, etwa als Vergleich. Sie erscheinen in der Tabelle, zählen aber nicht fürs Urteil. |

Schreib die Labels groß. Das Urteil sucht genau nach der Datei `D.jsonl`.

## Bedienung

```bash
bash carscan.sh rec B          # 6 Messungen im Abstand von 35 s am Auto
bash carscan.sh rec C 6 35     # zweite Messreihe am Auto (Anzahl, Pause in s)
bash carscan.sh rec D          # am anderen Ort (Fahrtest)
bash carscan.sh report         # Auswertung
bash carscan.sh reset          # alle Messungen löschen
```

`rec` überschreibt eine vorhandene Messreihe mit demselben Label. Die Daten liegen in `~/carscan/<Label>.jsonl`.

## Auswertung lesen

- **Die Tabelle** zeigt pro Sender:
  - `RSSI`: der stärkste gemessene Wert. Je näher an 0, desto näher der Sender.
  - `SEEN`: die Labels, unter denen der Sender auftauchte.
  - `BSSID` und `SSID`. `<hidden>` steht für einen versteckten Namen.
- **„Reist mit dem Auto mit“** listet die Sender, die unter `D` **und** unter `B` oder `C` gesehen wurden. Liegt der RSSI
  über −50 dBm, steht zusätzlich `<== im Fahrzeug` dahinter.

Grenzen:
- Das Script erfasst nur **WLAN-Sender** (Access Points). Bluetooth-Geräte sieht es nicht.
- Es vergleicht Sender über die BSSID. Wechselt ein Sender seine BSSID zwischen den Messungen, erkennt das Script ihn nicht
  als denselben Sender.
- „nichts“ heißt nur: Kein WLAN-Sender war an beiden Orten zu sehen.

## Getestet (07.12.2026)

Getestet mit einem simulierten `termux-wifi-scaninfo`, in diesen Fällen:
- Auswertung ohne Daten
- Auswertung ohne Fahrtest („UNBESTIMMT“)
- vollständige Messung: Der mitreisende Sender wurde erkannt und als „im Fahrzeug“ markiert, der Heim-Router nicht.
- 0 APs, eine Antwort ohne JSON und ein Aufruf ohne Argument

Auf dem Handy habe ich es nicht noch einmal getestet.

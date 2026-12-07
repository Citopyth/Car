# OLAF-Wächter (Termux, Samsung Galaxy S25 Ultra)

Zwei Termux-Scripts, die Samsungs OLAF abschalten und überwachen. OLAF steuert man über
`dumpsys activity freecess`. Die Scripts nutzen kein Root, nur `/system/bin/dumpsys`.
Termux muss `dumpsys` verwenden dürfen. Auf dem Gerät ist das der Fall.

| Datei im Repo  | Ort auf dem Handy            | Aufgabe |
|----------------|------------------------------|---------|
| `olaf-weg.sh`  | `~/.termux/boot/olaf-weg.sh` | Wächter. Termux:Boot startet ihn nach dem Hochfahren. |
| `olaf-kill.sh` | `~/olaf/olaf-kill.sh`        | Schaltet OLAF und Nebenfunktionen ab (bis zum nächsten Neustart). |

Das Log liegt in `~/olaf/boot.log` (höchstens 300 Zeilen).

## Was der Wächter macht

- **Jede Sekunde** sendet er `dumpsys activity freecess olaf off`.
- **Beim Start und alle 10 Minuten** führt er eine Kontrolle durch:
  1. `olaf-kill.sh` ausführen.
  2. `mOLAFOn` (Y/N) und `olafEnabledTime` (letztes Einschalten) lesen. Bei `Y` folgt ein zweiter Abschaltversuch.
  3. Den Zustand von Termux:API, Termux:Boot und Termux:Widget prüfen.
  4. Eine Logzeile schreiben und die Benachrichtigung „OLAF aus“, „OLAF AN“ oder „OLAF ?“ aktualisieren. Das Aktualisieren tönt nicht jedes Mal (`--alert-once`).
- Es läuft immer nur ein Wächter gleichzeitig. Dafür sorgt `~/olaf/olaf-weg.pid`.

### Alarme

Jeder Alarm erscheint als eigene Benachrichtigung „OLAF-Alarm“ und steht auch im Log.

| Benachrichtigungs-ID | Anlass |
|----------------------|--------|
| `olaf-neu`   | `olafEnabledTime` hat sich geändert, OLAF wurde also wieder eingeschaltet. |
| `olaf-an`    | OLAF ist auch nach dem zweiten Abschaltversuch noch an. |
| `olaf-lesen` | Der Status ist nicht lesbar (keine Ausgabe von `dumpsys activity freecess`). |
| `olaf-dump`  | `dumpsys` meldet „Permission Denial“. |
| `olaf-app`   | Eine Termux-App hat den Zustand 2, 3 oder 4 (abgeschaltet). |
| `olaf-kill`  | `~/olaf/olaf-kill.sh` fehlt. |
| `olaf-takt`  | `TAKT` ist ungültig. Der Wächter läuft mit `1` weiter. |
| `olaf-pruef` | `PRUEF` ist ungültig. Der Wächter läuft mit `600` weiter. |

Wird Termux:API selbst abgeschaltet, kann keine Benachrichtigung mehr erscheinen. Der Alarm steht dann nur im Log.

### Einstellungen (oben in `olaf-weg.sh`)

| Variable | Standard | Bedeutung |
|----------|----------|-----------|
| `TAKT`   | `1`   | Sekunden zwischen zwei `olaf off`. `5` schont den Akku. |
| `PRUEF`  | `600` | Sekunden zwischen zwei Kontrollen. |
| `WACH`   | `1`   | `termux-wake-lock`: Die Schleife läuft weiter, wenn das Handy schläft. Kostet Akku. |

`TAKT` und `PRUEF` müssen ganze Zahlen von 1 bis 99999 sein, denn `dash` rechnet nur mit ganzen Zahlen.
Ungültig sind ein leerer Wert, `0`, eine führende Null (`05`), Kommazahlen (`0.001`), negative Zahlen und mehr als
5 Stellen. Seit v2.1 löst ein ungültiger Wert einen Alarm aus, und der Wächter läuft mit dem Standardwert weiter.
v2 brach in diesem Fall ohne Meldung ab.

## Logzeilen lesen

```
2026-12-06 22:48:31 START OLAF=N zuletzt_an=12/06 22:38:30.387 | <Ausgabe olaf-kill.sh> | api enabled=1 boot enabled=0 widget enabled=0
<Datum Zeit> CHECK OLAF=<Y|N|?> zuletzt_an=<olafEnabledTime> | <Ausgabe olaf-kill.sh> | <Zustand der Termux-Apps>
<Datum Zeit> PAUSE: Schleife stand <n> s still
<Datum Zeit> ALARM: <Anlass>
```

Die erste Zeile stammt aus dem echten Log, die übrigen zeigen nur das Format.

Die Werte für `enabled=` sind die Android-Zustände `0` Standard, `1` aktiviert, `2` deaktiviert, `3` vom Nutzer
deaktiviert und `4` deaktiviert bis zur Nutzung. `0` und `1` sind in Ordnung.

## Befunde vom 06.12.2026

- **`Olaf status: true/false` ist nicht der OLAF-Schalter.** Die Zeile kommt aus `dumpsys jobscheduler`, direkt nach
  `--disable-olaf-restrict true`. Um 22:12:21 stand dort `true(10412)`, während `mOLAFOn : N` war.
  `10412` ist die UID von Termux (`u0_a412`).
- **OLAF wird beim Hochfahren eingeschaltet.** `olafEnabledTime` war 22:03:43, dann 22:38:30 und nach dem Neustart
  um 23:01 schließlich 23:01:02.844, jedes Mal beim Start des Wächters. Der Wächter schaltet OLAF sofort wieder ab
  (23:01: „OLAF aus“). `olaf-kill.sh` selbst schaltet OLAF nicht ein: Mehrere spätere Läufe änderten
  `olafEnabledTime` nicht.
- **Nach dem Hochfahren wurde OLAF nicht erneut eingeschaltet:** `olafEnabledTime` blieb von 06.12. 23:01:02 bis
  mindestens 07.12. 22:39 unverändert (rund 23,5 Stunden).
- **Ein `olaf off` dauert auf dem Gerät rund 11 ms.** Gemessen: 10 Aufrufe in `real 0.112s`, davon `user`+`sys` 0,109 s.
  Mehr als etwa 90 Aufrufe pro Sekunde gehen also nicht. Ohne Pause wäre ein Prozessorkern praktisch voll ausgelastet,
  die Arbeit des Systemdienstes noch nicht mitgerechnet. Bei `TAKT=1` kostet das etwa 1 % eines Kerns, und ein wieder
  eingeschaltetes OLAF ist nach spätestens rund einer Sekunde wieder aus. v2 brach bei `TAKT=0.001` mit
  `Illegal number` ab. Seit v2.1 wird ein ungültiger Wert abgefangen (siehe Einstellungen).
- **Im Log von v1 gab es Lücken bis 62 Minuten statt etwa 8,6.** Die Schleife stand still, denn v1 hatte keinen Wake-Lock.
- **Der Fehlalarm in v1:** v1 meldete jede Änderung von `olafEnabledTime`/`mOLAFOn` als „OLAF hat zugeschlagen“,
  also auch das gewünschte Abschalten von Y auf N. Außerdem galt `| D` als Erfolg. „| D“ gehört aber zur Zeile aus
  `jobscheduler` und ist kein Zeichen dafür, dass OLAF aus ist.
- Was die einzelnen `freecess`-Unterbefehle in `olaf-kill.sh` bewirken, ist von Samsung nicht öffentlich dokumentiert.

## Auf dem Handy ändern

Die Boot-Datei ist schreibgeschützt. So änderst du sie, und danach gilt wieder derselbe Schutz:

```bash
B=~/.termux/boot/olaf-weg.sh; M=$(stat -c %a "$B"); chmod u+w "$B"
nano "$B"            # oder Datei ersetzen
chmod "$M" "$B"
```

Den Wächter neu starten, ohne das Handy neu zu starten:

```bash
pkill -f olaf-weg.sh; rm -f ~/olaf/olaf-weg.pid; nohup sh ~/.termux/boot/olaf-weg.sh >/dev/null 2>&1 &
```

Lege **keine Kopien oder Sicherungen in `~/.termux/boot/`** ab. Termux:Boot startet jede Datei in diesem Ordner.
Die Sicherung von v1 liegt auf dem Handy unter `~/olaf/olaf-weg.sh.alt`.

## Getestet

- **Mit einem simulierten `dumpsys` unter `dash`** (dieselbe Shell wie Termux `sh`): Start mit eingeschaltetem OLAF,
  Wiedereinschalten, Termux:Boot im Zustand 4, unlesbarer Status, 6 s Stillstand, zweite Instanz.
  Alles wurde richtig gemeldet bzw. abgewiesen.
- **Die Prüfung in v2.1, ebenfalls simuliert:** Gültige Werte (`TAKT` 1 und 2) laufen ohne Alarm.
  `TAKT` `0.001`, `0`, `05`, leer, `-1` und `123456` sowie `PRUEF` `abc` und `0.5` lösen jeweils einen Alarm aus.
  Der Wächter läuft danach mit dem Standardwert weiter und macht seine Kontrollen.
- **Auf dem Gerät am 06./07.12.2026:** v2 installiert, `START OLAF=N` um 22:48:31. Nach dem Neustart startete
  Termux:Boot den Wächter (23:01: „OLAF aus“, Wake-Lock aktiv). Bis 07.12. 22:35 schrieb er 141 `CHECK`-Zeilen,
  alle rund 10 Minuten, ohne Lücke, ohne `PAUSE` und ohne Alarm. Der Shell-Prozess brauchte dabei 2:55 Minuten
  CPU-Zeit. Die gestarteten Befehle wie `dumpsys` sind darin nicht enthalten.

## Versionen

- **v1** (Commit „Ausgangsstand vom Handy“): die ursprüngliche Fassung vom Handy, aus dem Chat abgeschrieben.
- **v2**: echte Statusprüfung über `mOLAFOn`/`olafEnabledTime`, kein Fehlalarm beim Abschalten, Wake-Lock,
  `PAUSE`-Erkennung, weitere Alarme, Status-Benachrichtigung, Sperre gegen doppelte Wächter. Die Kontrolle richtet
  sich nach der Uhr statt nach einem Zähler.
- **v2.1**: prüft `TAKT` und `PRUEF`. Ein ungültiger Wert löst einen Alarm aus, und der Wächter läuft mit dem
  Standardwert weiter, statt abzubrechen.

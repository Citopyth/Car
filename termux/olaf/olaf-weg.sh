#!/data/data/com.termux/files/usr/bin/sh
# OLAF-Waechter v2.1: kappen, jede Sekunde nachkappen, alle 10 Min echte Kontrolle + Alarm
TAKT=1      # Sekunden zwischen zwei "olaf off", ganze Zahl 1-99999 (1 = wie bisher, 5 schont den Akku)
PRUEF=600   # Sekunden zwischen zwei Kontrollen, ganze Zahl 1-99999
WACH=1      # 1 = termux-wake-lock: Schleife laeuft auch, wenn das Handy schlaeft
DIR="$HOME/olaf"; K="$DIR/olaf-kill.sh"; LOG="$DIR/boot.log"; PIDF="$DIR/olaf-weg.pid"
D=/system/bin/dumpsys; SH=/data/data/com.termux/files/usr/bin/sh

# nur eine Instanz gleichzeitig
alt=$(cat "$PIDF" 2>/dev/null)
if [ -n "$alt" ] && [ "$alt" != "$$" ] && grep -q olaf-weg "/proc/$alt/cmdline" 2>/dev/null; then exit 0; fi
echo $$ > "$PIDF"
[ "$WACH" = 1 ] && termux-wake-lock

log()   { echo "$(date '+%F %T') $*" >> "$LOG"; }
alarm() { log "ALARM: $2"; timeout 10 termux-notification --id "olaf-$1" --title "OLAF-Alarm" --content "$2" >/dev/null 2>&1; }

# TAKT/PRUEF pruefen: dash rechnet nur mit ganzen Zahlen und bricht sonst ab (z. B. bei 0.001).
# Ungueltig: leer, 0 oder fuehrende 0, Nicht-Ziffern, mehr als 5 Stellen -> Alarm + Standardwert.
case "$TAKT" in ''|0*|*[!0-9]*|??????*) alarm takt "TAKT=$TAKT ungueltig (ganze Zahl 1-99999), nehme 1"; TAKT=1 ;; esac
case "$PRUEF" in ''|0*|*[!0-9]*|??????*) alarm pruef "PRUEF=$PRUEF ungueltig (ganze Zahl 1-99999), nehme 600"; PRUEF=600 ;; esac

# setzt AN (Y/N, leer = nicht lesbar) und ZEIT (olafEnabledTime = zuletzt eingeschaltet)
status() {
  L=$($D activity freecess 2>/dev/null | grep -o -- "-olafEnabledTime : .* -mOLAFOn : [YN]" | head -n 1)
  AN=${L##* }
  Z=${L#-olafEnabledTime : }; ZEIT=${Z% -mOLAFOn : ?}
}

kontrolle() {
  [ -f "$K" ] || alarm kill "$K fehlt"
  S=$($SH "$K" 2>&1 | tr '\n' ' ')
  status
  if [ "$AN" = Y ]; then              # zweiter Versuch vor dem Alarm
    $D activity freecess olaf off >/dev/null 2>&1; sleep 2; status
  fi
  P=""; AUS=""
  for p in com.termux.api com.termux.boot com.termux.widget; do
    e=$($D package $p 2>/dev/null | grep -o ' enabled=[0-9]' | head -n 1)
    P="$P ${p#com.termux.}$e"
    case "$e" in " enabled="[234]) AUS="$AUS $p(${e#*=})" ;; esac
  done
  log "$1 OLAF=${AN:-?} zuletzt_an=${ZEIT:-?} | $S |$P"
  case "$S" in *"Permission Denial"*) alarm dump "dumpsys verweigert: $S" ;; esac
  [ -n "$AUS" ] && alarm app "Samsung hat abgeschaltet:$AUS"
  case "$AN" in
    N) ;;
    Y) alarm an "OLAF ist AN, Abschalten wirkt nicht (eingeschaltet $ZEIT)" ;;
    *) alarm lesen "OLAF-Status nicht lesbar" ;;
  esac
  if [ -n "$ZEIT" ] && [ -n "$ZEIT0" ] && [ "$ZEIT" != "$ZEIT0" ]; then
    alarm neu "OLAF wurde wieder eingeschaltet: $ZEIT"
  fi
  [ -n "$ZEIT" ] && ZEIT0=$ZEIT
  case "$AN" in N) T="OLAF aus" ;; Y) T="OLAF AN" ;; *) T="OLAF ?" ;; esac
  timeout 10 termux-notification --id olaf --alert-once --title "$T" \
    --content "Stand $(date +%H:%M), zuletzt eingeschaltet ${ZEIT:-?}" >/dev/null 2>&1
  tail -n 300 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
}

ZEIT0=""
kontrolle START
letzt=$(date +%s); naechst=$((letzt + PRUEF))
while true; do
  sleep "$TAKT"
  $D activity freecess olaf off >/dev/null 2>&1
  jetzt=$(date +%s)
  [ $((jetzt - letzt)) -gt $((TAKT + 30)) ] && log "PAUSE: Schleife stand $((jetzt - letzt)) s still"
  if [ "$jetzt" -ge "$naechst" ]; then
    kontrolle CHECK
    jetzt=$(date +%s); naechst=$((jetzt + PRUEF))
  fi
  letzt=$jetzt
done

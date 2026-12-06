#!/data/data/com.termux/files/usr/bin/sh
# OLAF-Waechter: sofort kappen, JEDE SEKUNDE nachkappen, ca. alle 10 Min. Kontrolle + Alarm
K="$HOME/olaf/olaf-kill.sh"; LOG="$HOME/olaf/boot.log"; D=/system/bin/dumpsys
SH=/data/data/com.termux/files/usr/bin/sh
olaftime() { $D activity freecess 2>/dev/null | grep -o -- "-olafEnabledTime : .* -mOLAFOn : [YN]"; }
alarm() { echo "$(date '+%F %T') ALARM: $1" >> "$LOG"; timeout 10 termux-notification --id olaf-alarm --title "OLAF-Alarm" --content "$1" >/dev/null 2>&1; }
S=$($SH "$K" | tr '\n' ' ')
T0=$(olaftime)
echo "$(date '+%F %T') START(1s) $S | $T0" >> "$LOG"
timeout 10 termux-notification --id olaf --title "OLAF abgeschnitten" --content "$S" >/dev/null 2>&1
case "$S" in *"| D"*) ;; *) alarm "Kappen fehlgeschlagen: $S";; esac
i=0
while true; do
  sleep 1
  $D activity freecess olaf off >/dev/null 2>&1
  i=$((i+1))
  if [ $((i % 500)) -eq 0 ]; then
    S=$($SH "$K" | tr '\n' ' ')
    T=$(olaftime)
    P=""
    for p in com.termux.api com.termux.boot com.termux.widget; do
      e=$($D package $p 2>/dev/null | grep -o ' enabled=[0-9]' | head -1)
      P="$P ${p#com.termux.}$e"
      [ "$e" = " enabled=4" ] && alarm "Samsung hat $p abgeschaltet (Zustand 4)"
    done
    echo "$(date '+%F %T') $S |$P" >> "$LOG"
    [ "$T" != "$T0" ] && { alarm "OLAF hat zugeschlagen: $T"; T0="$T"; }
    case "$S" in *"| D"*) ;; *) alarm "Kappen fehlgeschlagen: $S";; esac
    tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  fi
done

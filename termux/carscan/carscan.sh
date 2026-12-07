#!/data/data/com.termux/files/usr/bin/bash
# carscan.sh - WLAN-Praesenzmessung Fahrzeug
#   bash carscan.sh rec A [N] [PAUSE]   Samples unter Label A aufnehmen
#   bash carscan.sh report              Auswertung
#   bash carscan.sh reset               alle Messungen loeschen
set -u
D="$HOME/carscan"; mkdir -p "$D"
MOVE_LABEL="D"        # Fahrtest (anderer Ort)
HOME_LABELS="BC"      # Messungen am Auto am Ausgangsort

rec() {
  L="${1:?Label fehlt (z.B. A)}"; N="${2:-6}"; W="${3:-35}"
  O="$D/$L.jsonl"; : > "$O"
  for i in $(seq 1 "$N"); do
    J="$(termux-wifi-scaninfo 2>/dev/null)"
    case "$J" in
      \[*) ;;
      *) echo "FEHLER: kein JSON zurueck."
         echo "  -> Termux:API-App installiert? 'pkg install termux-api'?"
         echo "  -> Standortberechtigung fuer Termux:API erteilt?"; exit 1 ;;
    esac
    C="$(printf '%s' "$J" | jq 'length')"
    [ "$C" = "0" ] && echo "   HINWEIS: 0 APs - Standortdienste einschalten!"
    printf '%s' "$J" | jq -c --arg l "$L" --arg t "$(date +%H:%M:%S)" \
      '.[] | {bssid, ssid, rssi, label:$l, t:$t}' >> "$O"
    echo "[$i/$N] $(date +%H:%M:%S)  ${C} AP(s)"
    [ "$i" -lt "$N" ] && sleep "$W"
  done
  echo "-> $(wc -l < "$O") Zeilen in $O"
}

report() {
  set -- "$D"/*.jsonl
  [ -e "$1" ] || { echo "Keine Messungen in $D"; exit 1; }
  T="$(mktemp)"
  jq -rs 'group_by(.bssid)[]
    | { b: .[0].bssid,
        s: (if (.[0].ssid // "") == "" then "<hidden>" else .[0].ssid end),
        l: ([.[].label | .[0:1] | ascii_upcase] | unique | sort | join("")),
        r: ([.[].rssi] | max) }
    | [.r, .l, .b, .s] | @tsv' "$@" | sort -k1,1nr > "$T"

  printf '%-5s %-6s %-18s %s\n' RSSI SEEN BSSID SSID
  awk -F'\t' '{printf "%-5s %-6s %-18s %s\n",$1,$2,$3,$4}' "$T"

  echo
  echo "== Reist mit dem Auto mit =="
  if [ ! -s "$D/$MOVE_LABEL.jsonl" ]; then
    echo "  UNBESTIMMT: Fahrtest '$MOVE_LABEL' fehlt noch."
    echo "  Ohne Messung an einem zweiten Ort gibt es kein Urteil."
    rm -f "$T"; return 0
  fi
  echo "   (an beiden Orten gesehen: $MOVE_LABEL + $HOME_LABELS)"
  if awk -F'\t' -v m="$MOVE_LABEL" -v h="$HOME_LABELS" '
       index($2,m) {
         for (i=1; i<=length(h); i++)
           if (index($2, substr(h,i,1))) {
             f=1
             tag = ($1 > -50) ? "  <== im Fahrzeug" : ""
             printf "  %-5s %-18s %s%s\n", $1, $3, $4, tag
             break
           }
       } END { exit !f }' "$T"; then
    :
  else
    echo "  nichts. Kein Sender begleitet das Auto -> es funkt kein WLAN."
  fi
  rm -f "$T"
}

case "${1:-}" in
  rec)    shift; rec "$@" ;;
  report) report ;;
  reset)  rm -f "$D"/*.jsonl; echo "geleert" ;;
  *) echo "bash carscan.sh rec <LABEL> [N] [PAUSE] | report | reset"; exit 2 ;;
esac

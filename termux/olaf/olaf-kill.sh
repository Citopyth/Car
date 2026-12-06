#!/data/data/com.termux/files/usr/bin/sh
# OLAF-Kill: Hauptschalter + alle Nebenleitungen + Komplize auto_disabler (bis zum Neustart)
D=/system/bin/dumpsys
for a in "olaf off" "pending_jobscheduler off" "delay_service off" "moreFz off" "lessUfz off" \
         "reduce_protect_time off" "fastolaf_improve_speed off" "olafv3 off" "buff false" "buff2 off"; do
  $D activity freecess $a >/dev/null 2>&1
done
$D jobscheduler --disable-olaf-restrict true >/dev/null 2>&1
r=$($D activity mars disable 2>&1)
case "$r" in *"turned on"*) r=$($D activity mars disable 2>&1);; esac
echo "auto_disabler: ${r:-unbekannt}"
$D jobscheduler 2>&1 | grep -m1 -E 'Olaf status|Permission Denial'

#!/bin/sh
. /mnt/us/extensions/dashboard/bin/common.sh
log "nettest: firmware $(cat /etc/prettyversion.txt 2>/dev/null) | kernel $(uname -r) | $(grep -m1 -i 'model name\|Processor' /proc/cpuinfo)"
log "nettest: ip $(ifconfig wlan0 2>/dev/null | sed -n 's/.*inet addr:\([0-9.]*\).*/\1/p')"
r=$(wget -q -O - "http://api.open-meteo.com/v1/forecast?latitude=$hamburg_LAT&longitude=$hamburg_LON&current=temperature_2m&format=csv" 2>&1 | tail -1)
log "nettest: open-meteo http: $r"
s=$(wget -q -O - "https://api.open-meteo.com/v1/forecast?latitude=$hamburg_LAT&longitude=$hamburg_LON&current=temperature_2m&format=csv" 2>&1 | tail -1)
log "nettest: open-meteo https: $s"
log "nettest: tools: $(for t in od dd awk sed wget eips lipc-set-prop killall nohup curl openssl; do which $t >/dev/null 2>&1 && echo -n "$t " || echo -n "MISSING:$t "; done)"
log "nettest: busybox: $(busybox 2>&1 | head -1)"
log "nettest: fbink: $($FBINK -q -k 2>&1; echo rc=$?)"
log "nettest: input devices: $(ls /dev/input/ 2>/dev/null | tr '\n' ' ')"
eips 1 36 "HTTP: ${r:-FAILED}" >/dev/null 2>&1
eips 1 37 "fbink rc: $($FBINK -q -b -k >/dev/null 2>&1; echo $?)" >/dev/null 2>&1

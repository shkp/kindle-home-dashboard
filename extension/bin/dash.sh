#!/bin/sh
trap "" HUP
. /mnt/us/extensions/dashboard/bin/common.sh
exec >> $LOG 2>&1
echo $$ > $RUN/main.pid
log "=== dashboard starting ($(cat /etc/prettyversion.txt 2>/dev/null))"

# Keep the device awake, then stop the stock UI so it doesn't draw over us.
lipc-set-prop com.lab126.powerd preventScreenSaver 1
sleep 1
/etc/init.d/framework stop >/dev/null 2>&1
sleep 2
set_orientation $ORIENT
lipc-set-prop com.lab126.wifid enable 1
blank; ctxt 260 30 "Dashboard starting..." bold; flush

# Wait up to ~40s for WiFi to have an address.
n=0
while [ $n -lt 20 ]; do
	ifconfig wlan0 2>/dev/null | grep -q "inet addr" && break
	n=$((n+1)); sleep 2
done
sleep 2
log "network wait: $n"
# The Kindle clock drifts: set it from an HTTP Date header (needs our curl).
if [ -x $CURL ]; then
	d=$($CURL -sI -m 15 http://api.open-meteo.com/ 2>/dev/null | sed -n 's/^[Dd]ate: [A-Za-z]*, \([0-9]*\) \([A-Za-z]*\) \([0-9]*\) \([0-9:]*\).*/\3 \2 \1 \4/p')
	if [ -n "$d" ]; then
		set -- $d
		m=$(echo "JanFebMarAprMayJunJulAugSepOctNovDec" | awk -v m=$2 '{print (index($0,m)+2)/3}')
		date -u -s "$1-$(printf %02d $m)-$(printf %02d $3) $4" >/dev/null 2>&1 && log "clock set from HTTP: $(date -u)"
	fi
fi
[ -f $RUN/idx ] || echo 0 > $RUN/idx

has() { for k in $2; do [ "$k" = "$1" ] && return 0; done; return 1; }
count=$(screen_count)
draw
# Auto-advance to the next screen every ROTATE seconds (0 = off). Any button press restarts the timer.
next_rot=$(( $(now) + ${ROTATE:-0} ))
while true; do
	w=$TTL
	if [ "${ROTATE:-0}" -gt 0 ]; then
		r=$(( next_rot - $(now) )); [ $r -lt 1 ] && r=1; [ $r -lt $w ] && w=$r
	fi
	key=$($KBD wait $w)
	idx=$(cat $RUN/idx 2>/dev/null || echo 0)
	if [ "$key" = "timeout" ]; then
		if [ "${ROTATE:-0}" -gt 0 ] && [ $(now) -ge $next_rot ]; then
			echo $(( (idx + 1) % count )) > $RUN/idx
			next_rot=$(( $(now) + ROTATE ))
		fi
		draw
		continue
	elif [ "$key" = "error" ] || [ -z "$key" ]; then
		log "key wait error"; sleep 30; draw; continue
	elif has $key "$FWD_KEYS"; then
		echo $(( (idx + 1) % count )) > $RUN/idx; draw
	elif has $key "$BACK_KEYS"; then
		echo $(( (idx + count - 1) % count )) > $RUN/idx; draw
	elif has $key "$REFRESH_KEYS"; then
		FORCE=1; draw
	elif has $key "$EXIT_KEYS"; then
		log "exit key"; break
	else
		log "key $key (unmapped)"
	fi
	next_rot=$(( $(now) + ${ROTATE:-0} ))
done
exec /bin/sh $DIR/bin/stop.sh

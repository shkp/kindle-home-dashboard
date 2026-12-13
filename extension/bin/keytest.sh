#!/bin/sh
# Log key codes for ~30 seconds. The stock UI grabs the buttons, so stop it while testing.
. /mnt/us/extensions/dashboard/bin/common.sh
if [ "$1" != "run" ]; then
	$KBD detach /bin/sh $DIR/bin/keytest.sh run
	exit 0
fi
exec >> $LOG 2>&1
log "keytest: stopping UI"
lipc-set-prop com.lab126.powerd preventScreenSaver 1
/etc/init.d/framework stop >/dev/null 2>&1
sleep 2
blank; ctxt 300 36 "Button test" bold; ctxt 360 24 "Press each button once."; ctxt 400 24 "30 seconds, then back to normal."; flush
end=$(( $(date +%s) + 30 ))
while [ $(date +%s) -lt $end ]; do
	k=$($KBD wait $(( end - $(date +%s) )))
	[ "$k" = "timeout" ] && break
	log "keytest: code=$k"
	rect 0 480 600 60 WHITE; ctxt 490 30 "code $k" bold; $FBINK -q -s >/dev/null 2>&1
done
log "keytest: done"
lipc-set-prop com.lab126.powerd preventScreenSaver 0
$FBINK -q -c -f >/dev/null 2>&1
/etc/init.d/framework start >/dev/null 2>&1

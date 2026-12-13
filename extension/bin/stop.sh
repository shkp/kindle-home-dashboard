#!/bin/sh
# Stop the dashboard and bring back the normal Kindle UI.
. /mnt/us/extensions/dashboard/bin/common.sh
log "stopping"
if [ -f $RUN/main.pid ]; then
	p=$(cat $RUN/main.pid); [ "$p" != "$$" ] && kill $p 2>/dev/null
fi
killall kbd 2>/dev/null
rm -f $RUN/main.pid
lipc-set-prop com.lab126.powerd preventScreenSaver 0 2>/dev/null
set_orientation 0
$FBINK -q -c -f >/dev/null 2>&1
/etc/init.d/framework start >/dev/null 2>&1

#!/bin/sh
# Launched from KUAL. Detach fully so it survives the framework (and KUAL) being stopped.
. /mnt/us/extensions/dashboard/bin/common.sh
[ -f $RUN/main.pid ] && kill -0 $(cat $RUN/main.pid) 2>/dev/null && exit 0
log "start requested"
$KBD detach /bin/sh $DIR/bin/dash.sh
exit 0

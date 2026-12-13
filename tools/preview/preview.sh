#!/bin/bash
# Runs a Kindle dashboard plugin on the PC with stubbed drawing helpers that emit drawing ops,
# so preview.mjs can render an approximate PNG of the screen.
# usage: preview.sh plugin[:instance] > ops.txt
EXT=/d/extensions/dashboard
entry=$1; name=${entry%%:*}; INSTANCE=${entry#*:}; [ "$INSTANCE" = "$entry" ] && INSTANCE=$name
. $EXT/config.sh
DIR=$EXT; RUN=$(mktemp -d); CACHE=${CACHE:-$EXT/cache}; W=800; H=600; FOOT=554
idx=${IDX:-0}; echo $idx > $RUN/idx
now() { date +%s; }
fresh() { [ -s "$1" ]; }
stamp() { :; }
ttl_left() { :; }
http_get() { curl -s -m 20 -A "kindle-dashboard/0.3 (+https://github.com/shkp/kindle-home-dashboard)" -o "$2" "$1"; }
screen_count() { set -- $SCREENS; echo $#; }
txt()  { echo "T|$1|$2|$3|${5:-regular}|$4"; }
wtxt() { echo "W|$1|$2|$3|bold|$4"; }
para() { echo "P|$1|$2|$4|${6:-regular}|$5|$3"; }
ctxt() { echo "C|0|$1|$2|${4:-regular}|$3"; }
rect() { echo "R|$1|$2|$3|$4|${5:-BLACK}"; }
img()  { echo "I|$2|$3|$1"; }
blank() { :; }
flush() { :; }
. $EXT/bin/footer.sh 2>/dev/null
type footer >/dev/null 2>&1 || footer() { echo "F|$1|$2"; }
. $EXT/plugins/$name.sh
render

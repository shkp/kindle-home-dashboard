DIR=/mnt/us/extensions/dashboard
. $DIR/config.sh
LOG=$DIR/log.txt
RUN=/tmp/dashboard
CACHE=$DIR/cache
FONT=$DIR/fonts/NotoSans-Regular.ttf
BOLD=$DIR/fonts/NotoSans-Bold.ttf
ITALIC=$DIR/fonts/NotoSans-Italic.ttf
ICONS=$DIR/fonts/weathericons.ttf
W=800; H=600; FOOT=554
mkdir -p $RUN $CACHE
# /mnt/us is FAT (no exec bits), so run our binaries from tmpfs copies
FBINK=$RUN/fbink; KBD=$RUN/kbd; CURL=$RUN/curl
[ -x $FBINK ] || { cp $DIR/bin/fbink $FBINK && chmod 755 $FBINK; }
[ -x $KBD ] || { cp $DIR/bin/kbd $KBD && chmod 755 $KBD; }
[ -x $CURL ] || { [ -f $DIR/bin/curl ] && cp $DIR/bin/curl $CURL && chmod 755 $CURL; }

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> $LOG; }
now() { date +%s; }

screen_count() { set -- $SCREENS; echo $#; }
screen_name() { i=$(( $1 + 1 )); set -- $SCREENS; eval echo \${$i}; }

# --- fetching ---
# http_get URL OUTFILE : plain HTTP via busybox wget, HTTPS via our static curl
http_get() {
	case "$1" in
		https:*) [ -x $CURL ] || return 1; $CURL -sSf -m 25 -o "$2" -H "User-Agent: kindle-dashboard/0.3 (+https://github.com/shkp/kindle-home-dashboard)" "$1" ;;
		*) wget -q -O "$2" "$1" ;;
	esac
}
# fresh FILE TTL : true if FILE was fetched less than TTL seconds ago (and FORCE is not set)
fresh() {
	[ -z "$FORCE" ] && [ -s "$1" ] && [ -f "$1.t" ] || return 1
	age=$(( $(now) - $(cat "$1.t") ))
	[ $age -ge 0 ] && [ $age -lt $2 ]
}
stamp() { now > "$1.t"; }

# --- drawing helpers (all draw without refreshing; flush() refreshes once) ---
# txt X Y PX TEXT [bold|italic|icon]
txt() {
	f=$FONT; [ "$5" = bold ] && f=$BOLD; [ "$5" = italic ] && f=$ITALIC; [ "$5" = icon ] && f=$ICONS
	$FBINK -q -b -O -t regular=$f,px=$3,top=$2,left=$1 -- "$4" >/dev/null 2>&1
}
# wtxt X Y PX TEXT : white bold text (for drawing on black badges)
wtxt() { $FBINK -q -b -O -C WHITE -t regular=$BOLD,px=$3,top=$2,left=$1 -- "$4" >/dev/null 2>&1; }
# para X Y RIGHTMARGIN PX TEXT [bold|italic] : wrapped paragraph between X and W-RIGHTMARGIN
para() {
	f=$FONT; [ "$6" = bold ] && f=$BOLD; [ "$6" = italic ] && f=$ITALIC
	$FBINK -q -b -O -t regular=$f,px=$4,top=$2,left=$1,right=$3 -- "$5" >/dev/null 2>&1
}
# ctxt Y PX TEXT [bold] : centred horizontally
ctxt() {
	f=$FONT; [ "$4" = bold ] && f=$BOLD
	$FBINK -q -b -O -m -t regular=$f,px=$2,top=$1 -- "$3" >/dev/null 2>&1
}
# rect X Y W H [COLOR] : filled rectangle (default black)
rect() { $FBINK -q -b -B ${5:-BLACK} -k top=$2,left=$1,width=$3,height=$4 >/dev/null 2>&1; }
# img FILE X Y : draw a PNG
img() { $FBINK -q -b -g file=$1,x=$2,y=$3 >/dev/null 2>&1; }
blank() { $FBINK -q -b -k >/dev/null 2>&1; }
flush() { $FBINK -q -f -s >/dev/null 2>&1; }

# Footer bar: screen name, optional note, page position. Kept large for reading at a distance.
# Moved to bin/footer.sh so the PC preview can share it.
. $DIR/bin/footer.sh

# set_orientation N : einkfb rotation (0 portrait, 1 portrait 180, 2 landscape, 3 landscape 180)
set_orientation() { echo "14 $1" > /proc/eink_fb/update_display 2>/dev/null; sleep 1; }

# draw : render the current screen. Plugins may lower TTL (seconds until their data is stale).
draw() {
	idx=$(cat $RUN/idx 2>/dev/null || echo 0)
	entry=$(screen_name $idx); name=${entry%%:*}; INSTANCE=${entry#*:}
	[ "$INSTANCE" = "$entry" ] && INSTANCE=$name
	TTL=86400
	if [ -f $DIR/plugins/$name.sh ]; then
		. $DIR/plugins/$name.sh
		if render; then log "drew $entry"; else log "render failed: $entry"; fi
	else
		blank; ctxt 280 30 "No plugin named $name"; flush
	fi
	FORCE=""
}

# ttl_left FILE MAXAGE : set TTL to the seconds left until FILE is MAXAGE old (min 60)
ttl_left() {
	t=$(cat "$1.t" 2>/dev/null || echo 0); left=$(( $2 - ($(now) - t) ))
	[ $left -lt 60 ] && left=60; [ $left -gt $2 ] && left=$2
	TTL=$left
}

# Relief of the day: contour-line terrain maps of famous places, pre-rendered from open
# elevation data (AWS Terrain Tiles) and stored on the Kindle. Offline, changes daily.
render() {
	LIST=$DIR/plugins/relief/places.txt
	n=$(grep -c '|' $LIST)
	day=$(( $(now) / 86400 ))
	line=$(( (day + 7) % n + 1 ))
	IFS='|' read ID NAME COUNTRY COORDS NOTE <<EOF2
$(sed -n "${line}p" $LIST)
EOF2
	blank
	img $DIR/plugins/relief/$ID.png 0 10
	rect 0 420 560 134 WHITE
	rect 0 420 560 4
	txt 24 432 48 "$NAME" bold
	txt 26 500 28 "$COUNTRY"
	footer "Relief of the day" "peak ${NOTE%% highest*}"
	flush
	TTL=$(( (day + 1) * 86400 - $(now) + 120 ))
}

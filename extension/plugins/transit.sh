# City transit map of the day: metro / rapid transit lines of a world city, drawn from
# OpenStreetMap data (© OpenStreetMap contributors) and stored on the Kindle. Offline, changes daily.
render() {
	LIST=$DIR/plugins/transit/cities.txt
	n=$(grep -c '|' $LIST)
	day=$(( $(now) / 86400 ))
	line=$(( day % n + 1 )); [ -n "$TRANSIT_LINE" ] && line=$TRANSIT_LINE
	IFS='|' read ID CITY COUNTRY NLINES NSTATIONS <<EOF2
$(sed -n "${line}p" $LIST)
EOF2
	blank
	img $DIR/plugins/transit/$ID.png 0 8
	# name card, bottom left
	rect 0 452 470 102 WHITE
	rect 0 452 470 4
	rect 466 452 4 102
	txt 20 462 50 "$CITY" bold
	txt 22 522 24 "$NLINES lines  ·  $NSTATIONS stations"
	footer "Transit map" "$COUNTRY  ·  map data OpenStreetMap"
	flush
	TTL=$(( (day + 1) * 86400 - $(now) + 120 ))
}

# Next departures at nearby stops (live times). One small HTTPS call per stop to the
# Transitous public transit API (MOTIS). Refreshed every DEPARTURES_EVERY seconds while shown;
# the minutes count down from the cached data in between.
render() {
	note=""
	for s in $DEPARTURE_STOPS; do
		J=$CACHE/dep_$s.json
		eval "sid=\$${s}_ID"
		[ -n "$sid" ] || continue
		if ! fresh $J $DEPARTURES_EVERY; then
			if http_get "https://api.transitous.org/api/v1/stoptimes?stopId=$sid&n=20" $RUN/dep.new && grep -q 'stopTimes' $RUN/dep.new; then
				mv $RUN/dep.new $J; stamp $J
			else
				note="offline, times may be old"
			fi
		fi
	done
	TTL=$DEPARTURES_EVERY

	blank
	y=6; t=$(now)
	for s in $DEPARTURE_STOPS; do
		eval "sname=\"\$${s}_NAME\" smodes=\$${s}_MODES srows=\$${s}_ROWS"
		J=$CACHE/dep_$s.json
		txt 20 $y 30 "$sname" bold
		rect 20 $((y + 40)) 760 2
		y=$((y + 48))
		rows=0
		if [ -s $J ]; then
			awk -v NOW=$t -v MODES="$smodes" -v MAX=${srows:-2} -f $DIR/plugins/departures.awk $J > $RUN/dep.rows
			while IFS='|' read mins line head; do
				rect 20 $y 104 40
				rect 24 $((y + 4)) 96 32 WHITE
				txt 32 $((y + 3)) 30 "$line" bold
				txt 140 $((y + 1)) 32 "$head"
				if [ "$mins" -eq 0 ]; then m="now"; else m="$mins min"; fi
				txt 620 $y 36 "$m" bold
				y=$((y + 46)); rows=$((rows + 1))
			done < $RUN/dep.rows
		fi
		[ $rows -eq 0 ] && { txt 20 $y 28 "No departures found"; y=$((y + 46)); }
		y=$((y + 8))
	done
	footer "Departures" "${note:-live  ·  transitous.org/sources}"
	flush
}

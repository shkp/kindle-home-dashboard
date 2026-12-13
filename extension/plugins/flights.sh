# Overhead flight tracker: one HTTPS call to ADSB.lol (no key) for aircraft within a radius,
# plus one call to adsbdb.com for the closest flight's route. Refreshed every FLIGHTS_EVERY
# seconds while this screen is showing.
render() {
	eval "LAT=\$${INSTANCE}_LAT LON=\$${INSTANCE}_LON PLACE=\"\$${INSTANCE}_NAME\""
	J=$CACHE/flights_$INSTANCE.json
	ROUTE=$CACHE/route_$INSTANCE.json
	note=""
	if ! fresh $J $FLIGHTS_EVERY; then
		if [ ! -x $CURL ]; then
			blank; ctxt 230 30 "Flight tracker needs curl" bold; ctxt 280 20 "bin/curl is missing on the Kindle"; footer "Flights"; flush
			TTL=3600; return 1
		fi
		if http_get "https://api.adsb.lol/v2/point/$LAT/$LON/$FLIGHTS_RADIUS_NM" $RUN/fl.new && grep -q '"ac"' $RUN/fl.new; then
			mv $RUN/fl.new $J; stamp $J; rm -f $ROUTE
		elif [ -s $J ]; then
			note="offline, showing last data"
		else
			blank; ctxt 250 30 "Flights: no connection" bold; footer "Flights"; flush
			TTL=600; return 1
		fi
	fi
	ttl_left $J $FLIGHTS_EVERY

	# radar scope geometry: centre and radius in pixels (matches plugins/radar.png, 400x400, r=185)
	CX=210; CY=272; RPX=185
	eval "$(awk -v CX=$CX -v CY=$CY -v RPX=$RPX -v RNM=$FLIGHTS_RADIUS_NM -f $DIR/plugins/flights.awk $J)"

	# route of the closest flight (cached with the position data)
	ORIG=""; DEST=""; ORIG_CITY=""; DEST_CITY=""
	if [ "${AC_N:-0}" -gt 0 ]; then
		cs=$(echo "$AC1_F" | tr -cd 'A-Za-z0-9')
		[ -s $ROUTE ] || http_get "https://api.adsbdb.com/v0/callsign/$cs" $ROUTE || rm -f $ROUTE
		if [ -s $ROUTE ]; then
			eval "$(awk 'BEGIN{RS="\"destination\""} NR==1{ if (match($0,/"iata_code":"[^"]*"/)) print "ORIG=" substr($0,RSTART+13,RLENGTH-14); if (match($0,/"municipality":"[^"]*"/)) print "ORIG_CITY=\"" substr($0,RSTART+16,RLENGTH-17) "\"" } NR==2{ if (match($0,/"iata_code":"[^"]*"/)) print "DEST=" substr($0,RSTART+13,RLENGTH-14); if (match($0,/"municipality":"[^"]*"/)) print "DEST_CITY=\"" substr($0,RSTART+16,RLENGTH-17) "\"" }' $ROUTE | tr -d '`$\\')"
		fi
	fi
	thousands() { awk -v a="$1" 'BEGIN{ if (a ~ /^[0-9]+$/ && a >= 1000) printf "%d,%03d", a/1000, a%1000; else printf "%s", a }'; }

	blank
	# --- radar (north up, you are in the middle) ---
	img $DIR/plugins/radar.png $((CX - 200)) $((CY - 200))
	txt $((CX - 11)) $((CY - 232)) 26 "N" bold
	k=${AC_N:-0}
	while [ $k -ge 1 ]; do
		eval "x=\$AC${k}_X y=\$AC${k}_Y f=\"\$AC${k}_F\""
		if [ $k -eq 1 ]; then
			rect $((x - 10)) $((y - 10)) 21 21
			txt $((x + 14)) $((y - 14)) 24 "$f" bold
		else
			rect $((x - 6)) $((y - 6)) 13 13 GRAY6
		fi
		k=$((k - 1))
	done
	rect $((CX - 5)) $((CY - 5)) 11 11
	txt $((CX - 34)) $((CY + 10)) 18 "YOU"
	txt $((CX + 112)) $((CY + 170)) 18 "${FLIGHTS_RADIUS_NM} nm"

	# --- closest aircraft, big ---
	X0=440
	rect $((X0 - 20)) 20 2 520 GRAY9
	if [ "${AC_N:-0}" -eq 0 ]; then
		txt $X0 150 44 "Clear skies" bold
		para $X0 215 20 30 "No aircraft within $FLIGHTS_RADIUS_NM nautical miles right now."
	else
		txt $X0 14 24 "CLOSEST PLANE"
		txt $X0 42 60 "$AC1_F" bold
		if [ -n "$ORIG" ]; then
			txt $X0 118 50 "$ORIG › $DEST" bold
			[ -n "$ORIG_CITY" ] && para $X0 182 20 26 "$ORIG_CITY to $DEST_CITY"
		else
			para $X0 128 20 28 "${AC1_DESC:-$AC1_T}"
		fi
		rect $X0 270 340 2 GRAY9
		alt=$AC1_ALT; [ "$alt" = "ground" ] || alt="$(thousands $alt) ft"
		txt $X0 282 22 "ALTITUDE";      txt $X0 308 40 "$alt" bold
		txt 630 282 22 "DISTANCE";      txt 630 308 40 "$AC1_DST nm" bold
		txt $X0 376 22 "SPEED";         txt $X0 402 40 "${AC1_GS:-?} kt" bold
		txt 630 376 22 "AIRCRAFT";      txt 630 402 40 "${AC1_T:-?}" bold
		[ ${AC_N:-0} -gt 1 ] && txt $X0 482 28 "+ $((AC_N - 1)) more on the radar"
	fi
	footer "Flights overhead" "${note:-updates every $((FLIGHTS_EVERY / 60)) min}"
	flush
}

# Weather + air quality: two small plain-HTTP calls to Open-Meteo (CSV), drawn on-device.
# Fetched at most once a day; the cached copy is drawn when you page back to it.
wx_code() {
	WX_LABEL="Unknown"; WX_DAY="\357\201\273"; WX_NIGHT="\357\201\273"
	case "$1" in
	0) WX_LABEL="Clear"; WX_DAY="\357\200\215"; WX_NIGHT="\357\200\256";;
	1) WX_LABEL="Mainly clear"; WX_DAY="\357\200\214"; WX_NIGHT="\357\202\201";;
	2) WX_LABEL="Partly cloudy"; WX_DAY="\357\200\202"; WX_NIGHT="\357\202\206";;
	3) WX_LABEL="Overcast"; WX_DAY="\357\200\223"; WX_NIGHT="\357\200\223";;
	45) WX_LABEL="Fog"; WX_DAY="\357\200\224"; WX_NIGHT="\357\200\224";;
	48) WX_LABEL="Fog"; WX_DAY="\357\200\224"; WX_NIGHT="\357\200\224";;
	51) WX_LABEL="Drizzle"; WX_DAY="\357\200\234"; WX_NIGHT="\357\200\234";;
	53) WX_LABEL="Drizzle"; WX_DAY="\357\200\234"; WX_NIGHT="\357\200\234";;
	55) WX_LABEL="Drizzle"; WX_DAY="\357\200\234"; WX_NIGHT="\357\200\234";;
	56) WX_LABEL="Freezing drizzle"; WX_DAY="\357\202\265"; WX_NIGHT="\357\202\265";;
	57) WX_LABEL="Freezing drizzle"; WX_DAY="\357\202\265"; WX_NIGHT="\357\202\265";;
	61) WX_LABEL="Light rain"; WX_DAY="\357\200\232"; WX_NIGHT="\357\200\232";;
	63) WX_LABEL="Rain"; WX_DAY="\357\200\231"; WX_NIGHT="\357\200\231";;
	65) WX_LABEL="Heavy rain"; WX_DAY="\357\200\231"; WX_NIGHT="\357\200\231";;
	66) WX_LABEL="Freezing rain"; WX_DAY="\357\200\227"; WX_NIGHT="\357\200\227";;
	67) WX_LABEL="Freezing rain"; WX_DAY="\357\200\227"; WX_NIGHT="\357\200\227";;
	71) WX_LABEL="Light snow"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	73) WX_LABEL="Snow"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	75) WX_LABEL="Heavy snow"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	77) WX_LABEL="Snow grains"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	80) WX_LABEL="Showers"; WX_DAY="\357\200\232"; WX_NIGHT="\357\200\232";;
	81) WX_LABEL="Showers"; WX_DAY="\357\200\232"; WX_NIGHT="\357\200\232";;
	82) WX_LABEL="Heavy showers"; WX_DAY="\357\200\235"; WX_NIGHT="\357\200\235";;
	85) WX_LABEL="Snow showers"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	86) WX_LABEL="Snow showers"; WX_DAY="\357\200\233"; WX_NIGHT="\357\200\233";;
	95) WX_LABEL="Thunderstorm"; WX_DAY="\357\200\236"; WX_NIGHT="\357\200\236";;
	96) WX_LABEL="Thunderstorm"; WX_DAY="\357\200\236"; WX_NIGHT="\357\200\236";;
	99) WX_LABEL="Thunderstorm"; WX_DAY="\357\200\236"; WX_NIGHT="\357\200\236";;
	esac
}
wx_icon() { wx_code $1; if [ "$2" = "0" ]; then printf "$WX_NIGHT"; else printf "$WX_DAY"; fi; }
aq_label() {
	if [ $1 -le 20 ]; then echo "Good"; elif [ $1 -le 40 ]; then echo "Fair"; elif [ $1 -le 60 ]; then echo "Moderate"
	elif [ $1 -le 80 ]; then echo "Poor"; elif [ $1 -le 100 ]; then echo "Very poor"; else echo "Extremely poor"; fi
}

uv_label() {
	if [ $1 -le 2 ]; then echo "LOW"; elif [ $1 -le 5 ]; then echo "MODERATE"
	elif [ $1 -le 7 ]; then echo "HIGH"; elif [ $1 -le 10 ]; then echo "VERY HIGH"; else echo "EXTREME"; fi
}

render() {
	eval "WEATHER_NAME=\"\$${INSTANCE}_NAME\" WEATHER_LAT=\$${INSTANCE}_LAT WEATHER_LON=\$${INSTANCE}_LON WEATHER_TZ=\$${INSTANCE}_TZ"
	CSV=$CACHE/weather_$INSTANCE.csv
	AQ=$CACHE/aq_$INSTANCE.csv
	tz=$(echo $WEATHER_TZ | sed 's#/#%2F#g')
	stale=""
	if ! fresh $CSV 43200; then
		url="http://api.open-meteo.com/v1/forecast?latitude=$WEATHER_LAT&longitude=$WEATHER_LON&timezone=$tz&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,wind_direction_10m&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max&forecast_days=6&forecast_hours=13&format=csv"
		if http_get "$url" $RUN/wx.new && grep -q '^time,' $RUN/wx.new; then
			mv $RUN/wx.new $CSV; stamp $CSV
			aqurl="http://air-quality-api.open-meteo.com/v1/air-quality?latitude=$WEATHER_LAT&longitude=$WEATHER_LON&timezone=$tz&current=european_aqi,pm2_5,pm10,nitrogen_dioxide,ozone&format=csv"
			http_get "$aqurl" $RUN/aq.new && grep -q '^time,' $RUN/aq.new && mv $RUN/aq.new $AQ
		elif [ -s $CSV ]; then
			stale="offline, showing last data"
		else
			blank; ctxt 250 32 "$WEATHER_NAME: no connection" bold; footer "Weather"; flush
			TTL=600; return 1
		fi
	fi
	ttl_left $CSV 43200

	eval "$(awk -f $DIR/plugins/weather.awk $CSV)"
	AQI=""; [ -s $AQ ] && eval "$(awk -F, 'NR>1 && $1 ~ /^20/ {printf "AQI=%.0f PM25=%.0f PM10=%.0f NO2=%.0f O3=%.0f\n", $2, $3, $4, $5, $6}' $AQ)"

	blank
	# --- now: city, big icon, big temperature, condition ---
	txt 30 10 46 "$WEATHER_NAME" bold
	txt 24 92 150 "$(wx_icon $C_CODE $C_DAY)" icon
	txt 222 54 176 "$C_T°" bold
	wx_code $C_CODE; txt 30 268 44 "$WX_LABEL" bold

	# --- air quality, top right ---
	rect 548 24 2 300 GRAY9
	txt 575 20 26 "AIR QUALITY"
	if [ -n "$AQI" ]; then
		txt 575 56 110 "$AQI" bold
		txt 575 200 46 "$(aq_label $AQI)" bold
		txt 575 270 26 "PM2.5  $PM25"
	else
		txt 575 80 30 "no data"
	fi

	# --- today: high / low / rain / feels like / UV ---
	rect 30 336 740 3
	txt 30 352 46 "$T_HI°" bold;    txt 32 414 22 "HIGH"
	txt 170 352 46 "$T_LO°" bold;   txt 172 414 22 "LOW"
	txt 310 352 46 "$T_POP%" bold;  txt 312 414 22 "RAIN"
	txt 480 352 46 "$C_FEEL°" bold; txt 482 414 22 "FEELS LIKE"
	txt 640 352 46 "${T_UV:--}" bold; txt 642 414 22 "UV $(uv_label ${T_UV:-0})"

	# --- later today: +3h, +6h, +9h, +12h ---
	rect 30 446 740 1 GRAY9
	k=0
	while [ $k -lt 4 ]; do
		eval "t=\$H${k}_TIME c=\$H${k}_CODE d=\$H${k}_DAY v=\$H${k}_T"
		x=$((30 + k * 190))
		txt $x 458 30 "$t"
		txt $((x + 92)) 456 40 "$(wx_icon $c $d)" icon
		txt $x 498 40 "$v°" bold
		k=$((k + 1))
	done
	footer "Weather" "${stale:-$NOW_DATE}"
	flush
}

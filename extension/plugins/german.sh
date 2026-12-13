# German sentence of the day (B2/C1). Offline: picks a line from german.txt by day number.
render() {
	FILE=$DIR/plugins/german.txt
	n=$(grep -c '|' $FILE)
	day=$(( $(now) / 86400 ))
	line=$(( day % n + 1 )); [ -n "$GERMAN_LINE" ] && line=$GERMAN_LINE
	IFS='|' read DE EN NOTE <<EOF2
$(sed -n "${line}p" $FILE)
EOF2
	# shrink the German text a little for long sentences so it always fits
	len=${#DE}; px=52; [ $len -gt 70 ] && px=46; [ $len -gt 95 ] && px=42
	blank
	txt 40 18 28 "SATZ DES TAGES" bold
	rect 40 60 720 3
	para 40 78 40 $px "$DE" bold
	rect 40 372 120 3 GRAY8
	para 40 390 40 32 "$EN" italic
	footer "Deutsch" "B2 / C1, new sentence daily"
	flush
	# wake up shortly after the next UTC midnight
	TTL=$(( (day + 1) * 86400 - $(now) + 120 ))
}

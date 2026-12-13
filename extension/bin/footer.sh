footer() {
	n=$(screen_count); i=$(cat $RUN/idx 2>/dev/null || echo 0)
	rect 0 $FOOT $W $((H - FOOT)) GRAYD
	txt 20 $((FOOT + 6)) 28 "$1" bold
	txt $((W - 90)) $((FOOT + 6)) 28 "$((i + 1))/$n" bold
}

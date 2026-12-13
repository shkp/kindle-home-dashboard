footer() {
	n=$(screen_count); i=$(cat $RUN/idx 2>/dev/null || echo 0)
	rect 0 $FOOT $W $((H - FOOT)) GRAYD
	txt 20 $((FOOT + 6)) 28 "$1" bold
	[ -n "$2" ] && txt 300 $((FOOT + 12)) 22 "$2"
	txt $((W - 90)) $((FOOT + 6)) 28 "$((i + 1))/$n" bold
}

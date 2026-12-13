# Parses a MOTIS / Transitous /api/v1/stoptimes response into "minutes|line|headsign" rows.
# Vars: NOW (epoch), MODES (comma list, e.g. SUBWAY,SUBURBAN; empty = all), MAX (rows)
function epoch(s,   y, m, d, H, M, S, a, yy, mm, days) {
	# ISO 8601 UTC like 2026-12-13T12:03:00Z
	y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0
	H = substr(s, 12, 2) + 0; M = substr(s, 15, 2) + 0; S = substr(s, 18, 2) + 0
	a = int((14 - m) / 12); yy = y + 4800 - a; mm = m + 12 * a - 3
	days = d + int((153 * mm + 2) / 5) + 365 * yy + int(yy / 4) - int(yy / 100) + int(yy / 400) - 32045 - 2440588
	return days * 86400 + H * 3600 + M * 60 + S
}
function str(rec, k,   m) { if (match(rec, "\"" k "\":\"[^\"]*\"")) return substr(rec, RSTART + length(k) + 4, RLENGTH - length(k) - 5); return "" }
BEGIN { RS = "\"place\":"; n = 0 }
NR > 1 {
	mode = str($0, "mode")
	if (MODES != "" && index("," MODES ",", "," mode ",") == 0) next
	dep = str($0, "departure"); if (dep == "") dep = str($0, "scheduledDeparture"); if (dep == "") next
	mins = int((epoch(dep) - NOW) / 60); if (mins < 0) next
	line = str($0, "routeShortName"); head = str($0, "headsign")
	gsub(/[|`$\\"]/, "", line); gsub(/[|`$\\"]/, "", head)
	sub(/^Hamburg[, ]+/, "", head)
	if (length(head) > 22) head = substr(head, 1, 21) "."
	if (n < MAX) { print mins "|" line "|" head; n++ }
}

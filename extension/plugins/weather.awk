# Parses Open-Meteo CSV (sections: meta, current, hourly, daily) into shell variables.
function r(x) { return sprintf("%.0f", x) == "-0" ? "0" : sprintf("%.0f", x) }
function dow(y, m, d,   h) {
	if (m < 3) { m += 12; y-- }
	h = (d + int(13 * (m + 1) / 5) + y % 100 + int((y % 100) / 4) + int(int(y / 100) / 4) + 5 * int(y / 100)) % 7
	return substr("SatSunMonTueWedThuFri", h * 3 + 1, 3)
}
BEGIN { RS = ""; FS = "\n"; split("N NE E SE S SW W NW", DIRS, " ") }
{
	sec++
	for (i = 2; i <= NF; i++) {
		n = split($i, f, ",")
		if (sec == 2) {
			print "C_T=" r(f[2]) "; C_FEEL=" r(f[3]) "; C_HUM=" f[4] "; C_CODE=" f[5] "; C_DAY=" f[6] "; C_WIND=" r(f[7]) "; C_DIR=" DIRS[int((f[8] + 22.5) / 45) % 8 + 1]
			y = substr(f[1], 1, 4) + 0; mo = substr(f[1], 6, 2) + 0; dd = substr(f[1], 9, 2) + 0
			print "NOW_DATE=\"" dow(y, mo, dd) " " dd " " substr("JanFebMarAprMayJunJulAugSepOctNovDec", mo * 3 - 2, 3) ", " substr(f[1], 12, 5) "\""
		} else if (sec == 3) {
			k = i - 2
			if (k > 0 && k % 3 == 0 && k <= 12) {
				j = k / 3 - 1
				print "H" j "_TIME=" substr(f[1], 12, 5) "; H" j "_T=" r(f[2]) "; H" j "_CODE=" f[3] "; H" j "_POP=" f[4] "; H" j "_DAY=" f[5]
			}
		} else if (sec == 4) {
			k = i - 2
			if (k == 0) {
				print "T_HI=" r(f[3]) "; T_LO=" r(f[4]) "; T_POP=" f[5] "; T_RISE=" substr(f[6], 12, 5) "; T_SET=" substr(f[7], 12, 5) "; T_UV=" r(f[8])
			} else if (k <= 5) {
				j = k - 1
				print "D" j "_NAME=" dow(substr(f[1], 1, 4) + 0, substr(f[1], 6, 2) + 0, substr(f[1], 9, 2) + 0) "; D" j "_CODE=" f[2] "; D" j "_HI=" r(f[3]) "; D" j "_LO=" r(f[4]) "; D" j "_POP=" f[5]
			}
		}
	}
}

# Parses an ADSB.lol /v2/point response (one aircraft object per line) into shell variables,
# sorted by distance. Ground vehicles and aircraft on the ground are skipped.
function str(k,   m) { if (match($0, "\"" k "\":\"[^\"]*\"")) { m = substr($0, RSTART + length(k) + 4, RLENGTH - length(k) - 5); gsub(/ +$/, "", m); return m } return "" }
function num(k) { if (match($0, "\"" k "\":-?[0-9.]+")) return substr($0, RSTART + length(k) + 3, RLENGTH - length(k) - 3) + 0; return "" }
/"hex":/ {
	alt = num("alt_baro"); if (alt == "") next
	cat = str("category"); if (cat ~ /^C/) next
	n++
	D[n] = num("dst"); B[n] = num("dir")
	F[n] = str("flight"); if (F[n] == "") F[n] = str("r"); if (F[n] == "") F[n] = toupper(str("hex"))
	T[n] = str("t"); R[n] = str("r"); A[n] = alt; S[n] = num("gs"); K[n] = num("track"); DESC[n] = str("desc")
}
/"now":/ { if (match($0, /[0-9]+/)) print "API_NOW=" int(substr($0, RSTART, RLENGTH) / 1000) }
END {
	# simple selection sort by distance
	for (i = 1; i <= n; i++) for (j = i + 1; j <= n; j++) if (D[j] < D[i]) {
		t = D[i]; D[i] = D[j]; D[j] = t; t = B[i]; B[i] = B[j]; B[j] = t; t = F[i]; F[i] = F[j]; F[j] = t
		t = T[i]; T[i] = T[j]; T[j] = t; t = R[i]; R[i] = R[j]; R[j] = t; t = A[i]; A[i] = A[j]; A[j] = t
		t = S[i]; S[i] = S[j]; S[j] = t; t = K[i]; K[i] = K[j]; K[j] = t; t = DESC[i]; DESC[i] = DESC[j]; DESC[j] = t
	}
	if (n > 12) n = 12
	print "AC_N=" n
	for (i = 1; i <= n; i++) {
		rad = B[i] * 3.14159265 / 180
		x = int(CX + D[i] / RNM * RPX * sin(rad)); y = int(CY - D[i] / RNM * RPX * cos(rad))
		gsub(/["$`\\]/, "", F[i]); gsub(/["$`\\]/, "", DESC[i])
		printf "AC%d_F=\"%s\" AC%d_T=\"%s\" AC%d_R=\"%s\" AC%d_ALT=\"%s\" AC%d_GS=\"%s\" AC%d_TRK=\"%s\" AC%d_DST=\"%.1f\" AC%d_DIR=\"%.0f\" AC%d_X=%d AC%d_Y=%d AC%d_DESC=\"%s\"\n", \
			i, F[i], i, T[i], i, R[i], i, A[i], i, (S[i] == "" ? "" : int(S[i] + 0.5)), i, (K[i] == "" ? "" : int(K[i] + 0.5)), i, D[i], i, B[i], i, x, i, y, i, DESC[i]
	}
}

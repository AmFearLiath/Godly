#!/bin/sh
# Rechenkern der Glaskugel nach Vertrag V-05:
#   sh tools/atelier_lab.sh <auftrag.json> [ordner]
# Startet je Startwert einen eigenen Godot-Prozess ohne Bild (höchstens vier zugleich),
# jeder mit eigenem Datenordner OMG_DATA. Ein Fehlschlag stört die übrigen Läufe nicht.

set -u

if [ $# -lt 1 ]; then
	echo "Aufruf: sh tools/atelier_lab.sh <auftrag.json> [ordner]" >&2
	exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
to_win() {
	cygpath -m "$1" 2>/dev/null || printf '%s' "$1"
}

JOB_IN="$1"
if [ ! -f "$JOB_IN" ] && [ -f "$ROOT/$JOB_IN" ]; then
	JOB_IN="$ROOT/$JOB_IN"
fi
if [ ! -f "$JOB_IN" ]; then
	echo "[FEHLER] Auftragsdatei nicht gefunden: $1" >&2
	exit 2
fi

JOB_ABS="$(cd "$(dirname "$JOB_IN")" && pwd)/$(basename "$JOB_IN")"
JOB_WIN="$(to_win "$JOB_ABS")"

# Liest name, seeds und without ohne fremde Abhängigkeiten aus dem Auftrags-JSON.
META="$(awk '
	BEGIN { buf = "" }
	{ gsub(/\r/, ""); buf = buf " " $0 }
	END {
		name = ""
		if (match(buf, /"name"[ \t\n]*:[ \t\n]*"[^"]*"/)) {
			s = substr(buf, RSTART, RLENGTH)
			sub(/^[^:]*:[ \t\n]*"/, "", s)
			sub(/"$/, "", s)
			name = s
		}
		seeds = ""
		if (match(buf, /"seeds"[ \t\n]*:[ \t\n]*\[[^\]]*\]/)) {
			s = substr(buf, RSTART, RLENGTH)
			sub(/^[^\[]*\[/, "", s)
			sub(/\][^\]]*$/, "", s)
			gsub(/[" \t\n]/, "", s)
			seeds = s
		}
		without = ""
		if (match(buf, /"without"[ \t\n]*:[ \t\n]*\[[^\]]*\]/)) {
			s = substr(buf, RSTART, RLENGTH)
			sub(/^[^\[]*\[/, "", s)
			sub(/\][^\]]*$/, "", s)
			gsub(/[" \t\n]/, "", s)
			without = s
		}
		printf "%s\n%s\n%s\n", name, seeds, without
	}
' "$JOB_ABS")"

JOB_NAME="$(printf '%s\n' "$META" | sed -n '1p')"
SEEDS_CSV="${SEEDS:-$(printf '%s\n' "$META" | sed -n '2p')}"
WITHOUT_CSV="$(printf '%s\n' "$META" | sed -n '3p')"

[ -n "$JOB_NAME" ] || JOB_NAME="$(basename "$JOB_ABS" .json)"
[ -n "$SEEDS_CSV" ] || SEEDS_CSV="77"

if [ $# -ge 2 ] && [ -n "$2" ]; then
	OUT_DIR="$2"
else
	STAMP="$(date -u +%Y%m%d_%H%M%S)"
	OUT_DIR="${OMG_DATA:-${TMPDIR:-/tmp}/omg_lab}/${JOB_NAME}_${STAMP}"
fi
mkdir -p "$OUT_DIR"
OUT_ABS="$(cd "$OUT_DIR" && pwd)"
OUT_WIN="$(to_win "$OUT_ABS")"

COMMIT="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo "")"
DIRTY="0"
if git -C "$ROOT" status --porcelain 2>/dev/null | grep -q .; then
	DIRTY="1"
fi

WORKERS="${JOBS:-4}"
[ "$WORKERS" -gt 4 ] 2>/dev/null && WORKERS=4
[ "$WORKERS" -lt 1 ] 2>/dev/null && WORKERS=1
LIMIT="${T:-600}"

STATUS_DIR="$(mktemp -d "${TMPDIR:-/tmp}/omg_lab_stat_XXXXXX")"
export ROOT JOB_WIN JOB_NAME OUT_WIN WITHOUT_CSV COMMIT DIRTY LIMIT STATUS_DIR

printf '%s\n' "$SEEDS_CSV" | tr ',' '\n' | sed '/^$/d' | xargs -P "$WORKERS" -I{} sh -c '
	SEED="$1"
	SAFE="$(printf "%s" "$SEED" | tr -c "A-Za-z0-9_-" "_")"
	DATA_TMP="$(mktemp -d "${TMPDIR:-/tmp}/omg_lab_data_XXXXXX")"
	DATA_WIN="$(cygpath -m "$DATA_TMP" 2>/dev/null || printf "%s" "$DATA_TMP")"
	OUT_FILE="${OUT_WIN}/${JOB_NAME}_${SAFE}.jsonl"
	EXTRA=""
	[ -n "$WITHOUT_CSV" ] && EXTRA="without=$WITHOUT_CSV"
	OMG_DATA="$DATA_WIN" timeout "$LIMIT" sh "$ROOT/tools/godot.sh" --headless res://atelier/lab/run.tscn -- atelier "job=$JOB_WIN" "seed=$SEED" "out=$OUT_FILE" "commit=$COMMIT" "dirty=$DIRTY" $EXTRA > "$DATA_TMP/raw.log" 2>&1
	RC=$?
	grep -vE "^Godot Engine|^$|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" "$DATA_TMP/raw.log" > "$DATA_TMP/run.log"
	if [ "$RC" -ne 0 ] || ! grep -q "^\[ok\] " "$DATA_TMP/run.log"; then
		printf "1\n" > "$STATUS_DIR/fail_$SAFE"
		printf "[FEHLER] %s seed=%s (Code %d)\n" "$JOB_NAME" "$SEED" "$RC"
		head -n 20 "$DATA_TMP/run.log"
	else
		grep "^\[ok\] " "$DATA_TMP/run.log" | tail -n 1
	fi
	rm -rf "$DATA_TMP"
	exit 0
' _ {}

FAILS="$(ls "$STATUS_DIR"/fail_* 2>/dev/null | wc -l | tr -d ' ')"
rm -rf "$STATUS_DIR"

if [ "$FAILS" -gt 0 ]; then
	echo "[FEHLER] Glaskugel: $FAILS Lauf/Läufe fehlgeschlagen; übrige Ergebnisse in $OUT_WIN" >&2
	exit 1
fi
exit 0

#!/bin/sh
# Testgruppen ohne Bild. `sh tools/test.sh` = alle, jede Gruppe in eigenem Prozess (höchstens 4 zugleich).
# `DIR=atelier/tests sh tools/test.sh` = Reihen des Studios, die Studio-Module laden dann mit.
cd "$(dirname "$0")/.."
export DIR="${DIR:-tests/suites}"
case "$DIR" in atelier*) export MORE=atelier;; esac
# Lange Reihen zuerst, damit am Ende nicht eine allein nachläuft.
LONG="hunt diet mishaps_hour world life works mishaps divine worlds"; [ "$DIR" = tests/suites ] || LONG=""
G="$*"; [ -n "$G" ] || G="$LONG $(ls game/$DIR/*.gd | xargs -n1 basename | sed 's/\.gd$//' | grep -vxE "$(echo $LONG | tr ' ' '|')")"
# Ein Skriptfehler bricht einen Test ab, ohne dass eine Prüfung fehlschlägt; deshalb zählt er hier als Fehler.
printf '%s\n' $G | xargs -P 4 -I{} sh -c '
	OUT=$(OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_test_${MORE}{}" timeout ${T:-180} sh tools/godot.sh --headless res://tests/runner.tscn -- suite={} dir=res://$DIR $MORE ${ARGS} 2>&1 | grep -vE "^Godot Engine|^$|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" | cut -c1-260 | head -${N:-60})
	case "$OUT" in *"] {}: "*) ;; *) OUT=$(printf "%s\n[FEHLER] {}: kein Ergebnis, nach ${T:-180} s abgebrochen oder abgestürzt" "$OUT");; esac
	case "$OUT" in *"SCRIPT ERROR"*) OUT=$(printf "%s\n" "$OUT" | sed "s/^\[ok\] /[FEHLER, Skriptfehler] /");; esac
	printf "%s\n" "$OUT"'

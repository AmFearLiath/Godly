#!/bin/sh
# Mehrspielertest mit drei echten Prozessen (Server und zwei Clients) auf diesem Rechner. LAG=<ms> verzögert Pakete.
cd "$(dirname "$0")/.."
P=$((27500 + $$ % 400)); D="$(cygpath -m "${TMPDIR:-/tmp}")/omg_net$P"
run() { OMG_DATA="$D$1" timeout 75 sh tools/godot.sh --headless res://tests/nettest.tscn -- port=$P lag=${LAG:-0} $2 ${ARGS} 2>&1 | grep -avE "^Godot Engine|^$|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" | cut -c1-300 | head -40 > "$D$1.txt"; }
run s role=server & run 1 "role=client nr=1" & run 2 "role=client nr=2" & wait
for f in s 1 2; do cat "$D$f.txt"; grep -q "Prüfungen, " "$D$f.txt" || echo "FEHLER Teilnehmer $f ohne Ergebnis (abgestürzt oder Rechner ausgelastet)"; done; rm -rf "${D}s" "${D}1" "${D}2" "${D}s.txt" "${D}1.txt" "${D}2.txt"

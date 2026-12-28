#!/bin/sh
# Testreihen des Studios: sh tools/atelier_test.sh [reihe ...]. Läuft auch aus PowerShell, ohne Variable davor.
cd "$(dirname "$0")/.."
DIR=atelier/tests exec sh tools/test.sh "$@"

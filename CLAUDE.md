# Oh My Gods!

Götterspiel in Godot 4.8, GDScript und C++. Antworten, Kommentare und Doku auf Deutsch, Bezeichner Englisch. Auftrag: `start.md` (nur lokal). Stand und nächste Schritte: `documents/14-status.md`, `documents/18-plan.md`.

## Aufbau
- `game/framework` Kern `Omg`; `game/modules/<name>` alles übrige. Regeln: `documents/16-sdk.md`.
- `native/` Bewohnersimulation, Bau mit `cmd //c ".\\bauen.cmd"` im Ordner `native`.
- `game/atelier` Studio „Der achte Tag“, gebaut von Gemini, lädt nur mit Startparameter `atelier`. Zuständigkeiten, Verträge, Abnahme: `documents/atelier/README.md`.
- `art/` erzeugt Modelle und Texturen. Import: `sh tools/godot.sh --headless res://tools/mesh_import.tscn -- in=… only=…`.
- Neue oder geänderte Modelle in `models/build` und `models/decor`: danach `sh tools/stufen.sh`.

## Prüfen
- `sh tools/pruefen.sh` nach jeder Änderung; neue Klassen vorher mit `sh tools/godot.sh --headless --import` bekannt machen.
- `sh tools/test.sh [reihe …]` nur betroffene Reihen; `repeat`, sobald sich gespeicherter Zustand ändert.
- `DIR=atelier/tests sh tools/test.sh` prüft das Studio.
- `sh tools/netztest.sh`, `sh tools/leistung.sh` (nichts nebenher laufen lassen). `sh tools/altstand.sh <datei.omg>` prüft alte Spielstände an einer Kopie.
- `sh tools/bild.sh ablauf <name> plan="play,look:village:60,shot"` fotografiert den echten Ablauf nach `proben/`. Danach löschen.

## Regeln
- Eingriffe in die Welt nur über `Omg.actions`. Kein `randf()` in der Simulation. Verweise als Nummern, nie als Objekte.
- Jeder Text in `locale/de.json` und `en.json`.
- Tests nutzen eigene Datenordner; echte Spielstände nie anfassen.
- `map.json` nie ausgeben (riesig). Pfade in Anführungszeichen, der Ordner enthält ein `!`.
- `start.md`, `_examples/`, `proben/` nie veröffentlichen. Andere Projekte unter `F:/Projects` nur lesen.

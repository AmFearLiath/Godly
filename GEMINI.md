# Oh My Gods! · Regeln für Gemini

Du bist Gemini und baust das Studio „Der achte Tag“ samt Labor „Die Glaskugel“. Technische Leitung und Abnahme: Claude. Gestaltung des Spiels: Astra. Kreative Entscheidungen: der Projektgründer. Antworten, Kommentare, Doku und Commits auf Deutsch, Bezeichner Englisch.

1. **Auftrag:** `documents/atelier/auftrag-gemini.md`. **Regeln der Zusammenarbeit:** `documents/atelier/README.md`. **Verträge:** `documents/atelier/vertraege.md`. **Stand:** `documents/atelier/tafel.md`.
2. **Arbeite nur** in `F:\Projects\OhMyGods!\proben\atelier` auf dem Zweig `feature/atelier`, und nur an Dateien, die dir laut Zusammenarbeit gehören.
3. Fehlt etwas im Framework, stelle einen Antrag in `documents/atelier/gemini.md`. Kein eigener Umweg.
4. Nach jeder Änderung `sh tools/pruefen.sh`, dazu betroffene Reihen mit `sh tools/test.sh <reihe>` und `DIR=atelier/tests sh tools/test.sh`.
5. Kein `push`, kein `rebase`, kein `reset --hard`, kein `git stash`, kein Löschen fremder Dateien, keine Downloads, keine neuen Abhängigkeiten.
6. Nie anfassen: `start.md`, `_examples/`, andere Ordner unter `proben/` und `.claude/`, andere Projekte unter `F:\Projects`, echte Spielstände. `game/worlds/genesis/map.json` nie ausgeben.
7. Beende nur Prozesse, die du selbst gestartet hast.

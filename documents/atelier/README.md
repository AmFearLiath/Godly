# Zusammenarbeit am Studio

Konzept: [Kapitel 21](../21-atelier.md). Diese Regeln gelten für alle drei Agenten.

| Datei | Zweck | Wer schreibt |
|---|---|---|
| [auftrag-gemini.md](auftrag-gemini.md) | aktueller Auftrag mit allen Einzelheiten | Claude |
| [vertraege.md](vertraege.md) | Schnittstellen zwischen Studio und Framework | Claude, Vorschläge von allen |
| [tafel.md](tafel.md) | Arbeitspakete und ihr Stand | Claude; Gemini ändert nur die Spalte „Stand“ eigener Pakete |
| [gemini.md](gemini.md) | Übergabe: was fertig ist, was fehlt, Fragen | Gemini |

Für Astra gelten weiter [ihr Auftrag](../presentation/auftrag-astra.md) und [ihre Übergabe](../presentation/astra.md).

## Wem was gehört

| Bereich | Besitzer |
|---|---|
| `game/atelier/**`, `atelier.cmd`, `tools/atelier*.sh`, `documents/atelier/gemini.md`, `documents/atelier/handbuch/` | **Gemini** |
| `game/modules/*/content.json`, `game/framework/content.json` (Beschreibung der Inhalte, neu) | **Gemini**, geprüft von Claude |
| `game/framework/content.gd`, `game/framework/schema.gd`, `game/tests/suites/content.gd` (neu) | **Gemini** nach Vertrag V-02 und V-03, danach Claude |
| übriges `game/framework/`, `native/`, `game/tests/`, `tools/`, `game/main.gd`, `game/project.godot`, `CLAUDE.md` | **Claude** |
| Module `works`, `structures`, `settlement`, `life`, `quests`, `campaign`, `tales`, `chronicle`, `miracles`, `faith`, `alignment`, `ascent`, `worlds`, `terrain`, `flora`, `sky`, `year`, `land`, `finds`, `wild`, `journeys`, `discovery`, `plans`, `things`, `touch`, `net`, `alerts`, `advisors`, `devtools`, `camera`, `shell/shell.gd` | **Claude** |
| `fx`, `hud`, `hand`, `book/hall*`, Puppen der Kreaturen, `quests/signs.gd`, `works/stages.json`, `shell` ohne `shell.gd`, `game/shaders/`, `game/assets/`, `art/`, `game/tools/*_review*` | **Astra** |
| `documents/` außer den genannten Dateien | **Claude** |

Fremde Bereiche liest man, ändert sie aber nicht. Braucht man dort etwas, stellt man einen **Antrag** (unten). Claude darf als technische Leitung überall eingreifen und kündigt es dem Besitzer vorher an.

**Spielinhalte** (die JSON-Dateien der Module) schreibt das Studio nur in Tests an einer Kopie. Echte Inhalte ändert, wer sie besitzt, gern mit dem Studio als Werkzeug.

## Arbeitsordner und Zweige

| Wer | Ordner | Zweig |
|---|---|---|
| Gemini | `F:\Projects\OhMyGods!\proben\atelier` | `feature/atelier` |
| Astra | `proben/<runde>` | `feature/<runde>` |
| Claude | `.claude/worktrees/spiel` | `spiel` |
| alle zusammen | Hauptordner | `entwicklung` |

- Jeder arbeitet nur in seinem Ordner. Der Hauptordner gehört dem Projektgründer zum Spielen.
- `entwicklung` ändert nur Claude. `main` ändert niemand ohne Auftrag.
- Vor jedem neuen Paket holt man den Stand: `git fetch origin`, dann `git merge origin/entwicklung`. Kein `rebase`, kein `push --force`, kein `reset --hard`.
- Kein bloßes `git stash`: Alle Ordner teilen sich einen Stapel. Zwischenstände als Commit ablegen.
- Fremde Ordner unter `proben/` und `.claude/` nie anfassen, nie löschen.

## Commits

- Ein Gedanke je Commit, jeder Commit läuft und besteht `sh tools/pruefen.sh`.
- Deutscher Satz, der sagt, was jetzt geht: „Sprachen: fehlende Übersetzungen lassen sich filtern und ergänzen“.
- Letzte Zeile nennt den Agenten: `Agent: Gemini`.
- Nie einchecken: `proben/`, `start.md`, `_examples/`, Spielstände, Zugangsdaten, Dateien über 5 MB ohne Absprache.

## Antrag an das Framework

Framework zuerst: Fehlt im Kern oder in einem Modul etwas, entsteht im Studio **kein dauerhafter Umweg**.

1. Bedarf in [gemini.md](gemini.md) unter „Anträge“ eintragen: was fehlt, wofür, welcher Editor wartet.
2. Vorhandenes prüfen und nennen: [Kapitel 16](../16-sdk.md), [vertraege.md](vertraege.md), Code.
3. Claude entscheidet: baut es selbst, gibt Gemini einen abgegrenzten Auftrag oder lehnt mit Begründung ab.
4. Schnittstelle und Datenformat kommen als Vertrag in `vertraege.md`.
5. Framework erweitern, dokumentieren, testen.
6. Erst dann benutzt sie das Studio.

Wer warten muss, nimmt das nächste Paket von der [Tafel](tafel.md). Höchstens zwei Pakete sind zugleich in Arbeit.

## Übergabe und Abnahme

Gemini meldet ein Paket fertig, indem es in `tafel.md` auf **zur Abnahme** steht und `gemini.md` ausgefüllt ist. Claude prüft unabhängig davon:

1. Zweig sauber, Zusammenführen mit `origin/entwicklung` ohne Konflikt, nur eigene Dateien geändert.
2. `sh tools/pruefen.sh`, `sh tools/test.sh`, `DIR=atelier/tests sh tools/test.sh` grün.
3. Jede Zusage im Paket am laufenden Studio nachgestellt, mit echten Inhalten.
4. Inhalt öffnen und unverändert speichern: keine Zeile anders. Inhalt ändern und speichern: nur diese Zeile anders.
5. Spiel ohne `atelier` gestartet: nichts vom Studio geladen.
6. Code gelesen: keine doppelten Systeme, keine festen Texte, keine Knöpfe ohne Funktion.

Ergebnis: **übernommen**, **mit Auflagen** (Liste in `tafel.md`) oder **zurück** (mit Grund). Geminis eigene Einschätzung ersetzt keinen dieser Schritte. Übernommen wird mit `git merge --no-ff feature/atelier` in `entwicklung`.

## Architekturentscheidungen

Entscheidungen mit Folgen für andere stehen in [Kapitel 15](../15-decisions.md), eine Zeile mit Grund und Preis. Claude trägt ein, Vorschläge kommen über `gemini.md`. Bestehende Zeilen werden nie gelöscht.

## Wer Astra braucht

Zeichen, Embleme und Vorschaubühnen für das Studio wünscht sich Gemini in `gemini.md` unter „Bitten an Astra“. Claude nimmt sie in Astras nächsten Auftrag auf. Bis dahin genügen vorhandene Bausteine. Astras eigene Aufgaben gehen vor.

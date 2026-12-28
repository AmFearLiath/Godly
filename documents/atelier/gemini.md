# Übergabe von Gemini

Wird von Gemini geschrieben. Je Runde neu, ältere Stände stehen in der Versionsgeschichte.

## Verstanden, unklar, anders gesehen

- Vor Beginn von A1 wurde `origin/entwicklung` (`d893325`, inkl. Generationen und Astras Runde 10) per `git merge` übernommen (`3688d7e`), damit alle 28 Kataloge den aktuellen Datenstand abbilden (u. a. `life/acts.json` mit 66 Einträgen, `chronicle/chronicle.json` mit 38 Einträgen, `worlds/settings.json` mit 39 Einträgen inkl. `mortality`, `life/species.json` mit `names`).
- Paket A6 wurde gemäß Auftrag unmittelbar nach A1 vorgezogen („Unabhängig von A2 bis A5, darf vorgezogen werden, sobald A1 steht. Claude und Astra benutzen ihn sofort.“). Damit stehen zwei abgeschlossene Pakete zur Abnahme.
- `JSON.get_error_line()` in Godot 4.8 liefert 0-basierte Zeilennummern; `OmgContent.parse_json()` gibt 1-basierte Zeilennummern zurück (`0` bedeutet fehlende Datei), damit Meldungen zu Zeilennummern im Editor passen.
- `OmgSchema` unterstützt in `texts` neben einfachen Schlüsseln (`quests.{id}.title`, `quests.{id}.intro.#`) auch bedingte/geschachtelte Regeln (`when`, `from`, `count`, `count_self`, `min_index`, `own_prefix`). So werden alle 28 echten Kataloge samt Sonderfällen (Cross-Modul-Texte, `chronicle` ab Gewicht 4, `campaign` `two_ends` und Inline-Aufgaben, `finds`-Alias `hoard2`, `ascent` ab Index 1) mit 0 Fehlern, 0 Warnungen und 0 falschen Hinweisen geprüft.
- V-04-Vorbereitung: `OmgSchema` ruft bei `@modul.vokabel` bereits `m.vocabulary(name)` und `OmgLab.read_gauges()` bereits `m.gauges()` vorrangig auf, sobald Claude A7 umsetzt. Bis dahin prüft `game/tests/suites/content.gd` die vorläufig ausgeschriebenen Vokabeln gegen den laufenden Code (`OmgWorks`, `OmgMind`, `OmgPuppet`, `OmgStructures`, `OmgWorlds`, `OmgAdvisor`).

## Fertig

| Paket | Commit | Was jetzt geht | Wie geprüft |
|---|---|---|---|
| **A1 · Inhaltsschicht** (V-02, V-03) | `923fbcb` | `Omg.content` (`game/framework/content.gd`), `OmgSchema` (`game/framework/schema.gd`), 2 Zeilen in `kernel.gd`, alle 19 `content.json` für alle 28 Kataloge, `OmgContent.format()`, Entwürfe/Verwerfen/atomares Schreiben inkl. Sicherung in `atelier/history/` und `history.jsonl`, Konfliktschutz `changed_on_disk`, modulübergreifende Textverwaltung, Handbuch `documents/atelier/handbuch/a1-inhaltsschicht.md`. | `sh tools/pruefen.sh` (0 Fehler), `sh tools/test.sh` (alle 41 Reihen grün, davon `content`: 8 Tests, 522 Prüfungen: alle 28 Kataloge lesbar, 0 Fehler / 0 Warnungen / 0 Hinweise auf echten Daten, Format-Beweis `parse(format(parse)) == parse` + Idempotenz auf allen 28 Dateien, jeder Mangelcode aus V-03 einzeln getestet, kaputte Datei meldet Datei+Zeile ohne Absturz, `setup()` 4,6–16,1 ms < 50 ms), `sh tools/atelier_test.sh` (grün). |
| **A6 · Rechenkern der Glaskugel** (V-05) | `14f23e6` | Modul `atelier_lab` (`game/atelier/lab/lab.gd`, `run.gd`, `run.tscn`), `tools/atelier_lab.sh` (bis zu 4 Prozesse parallel, eigener `OMG_DATA` je Lauf, Absturz-/Fehlerisolation), JSONL-Ausgabe mit Kopf, Messwerten, Ereignissen, Kosten je Modul und Endzustands-Prüfsumme über `snapshot().modules`, `real`-Erkennung, 5 Aufträge unter `game/atelier/lab/jobs/`, Handbuch `documents/atelier/handbuch/a6-glaskugel.md`. | `sh tools/pruefen.sh` (0 Fehler), `sh tools/test.sh` (41/41 Reihen grün, inkl. `texts` mit `atelier_lab`-Texten), `sh tools/atelier_test.sh` (`start` 2/26, `lab` 4/102: Determinismus nach fremder Zwischenwelt über 21 Module, JSONL, Eingriffe via `Omg.actions`, Abbruchbedingungen, `real` vs. vereinfacht, alle 5 Aufträge). End-to-End über `sh tools/atelier_lab.sh`: Prozess-Isolation (fehlgeschlagener Seed 78 störte Seeds 77 & 79 nicht), identischer 64-Zeichen-SHA-256 über zwei getrennte Prozesse (`b7fecc2cc746…`), 24-Tage-Lauf `winter_200.json` abgeschlossen (siehe unten). |

## Nicht fertig oder bekannt fehlerhaft

- **A6 Laufzeitmessung 24 Spieltage / 200 Bewohner (`winter_200.json`, Seed 77):** Ein echter Lauf (`real: true`, 115.200 Takte) lief fehlerfrei durch, brauchte aber **337,5 s (5 min 37 s, 341,4 tps)** statt unter 5 Minuten. Die Zeit liegt nicht im Rechenkern, sondern direkt in `Omg.sim_step()` (**320,5 s reine Modulkosten**, gemessen über `Omg.sim_cost`: `settlement` 157,9 s / 1370 µs je Takt, `life` 55,9 s / 485 µs, `works` 28,6 s / 249 µs, `wild` 27,3 s / 237 µs, `structures` 26,7 s / 232 µs). Grund: `people: 200` auf einer Standardkarte mit 3 Dörfern startet bei 291 Bewohnern gesamt (`people.own: 197`) und wächst bereits nach Tag 1 auf 319 Bewohner weiter; zudem kamen auf `origin/entwicklung` Generationen (`life`) und Runde 10 hinzu. Die Taktschleife in `lab.gd` wurde auf `PackedInt64Array` optimiert; an Spielmodulen und Taktweite wurde vertragstreu nichts geändert.

## Fehler in vorhandenen Inhalten oder im Spiel

Nur melden, nicht ändern: Datei, Stelle, was passiert.

- `game/modules/chronicle/chronicle.json` (`raid_won`, `raid_lost`): Beide Regeln setzen `"town": "target"`, aber `game/modules/faith/faith.gd:30,351` sendet `raid_over` mit `{"town", "hits", "beaten"}` (ohne `"target"` oder `"pos"`). In `chronicle.gd:181` schlägt `e.has("target")` immer fehl, sodass beide Einträge im Spiel nicht automatisch aufgezeichnet werden.
- `game/modules/chronicle/chronicle.json` (`mischief`) und `game/modules/life/soul.gd`: `mischief` bildet `prank` über `"args": {"what": "@life.act.{what}"}` ab, aber `soul.gd` sendet auch `"steal"` und `"quarrel"`, für die weder `acts.json` noch `life/locale/` einen Schlüssel `life.act.*` besitzen (`{what}` bleibt leer).
- `game/modules/chronicle/chronicle.json` (`raid_lost`, `elder`, `paired`): `raid_lost` hat `"weight": 3` und `"theme": "dark"` (wird nie Sage, keine `.told`/`.day`-Texte); `elder` hat `"weight": 3` (kein `deed`), besitzt aber vollständige `.told.1..3`- und `.day`-Texte, die nie greifen; `paired` hat `"weight": 4` samt Sagentexten, aber kein `"theme"` (kein Denkmal).
- `game/modules/structures/buildings.json` (`bridge`): trägt `"role": "bridge"`, aber `game/modules/settlement/settlement.gd` `ROLE` kennt kein `"bridge"` (fällt dort auf `0` zurück).
- `game/modules/land/land.gd` (`drag`, `once`), `game/modules/plans/plans.gd:51` (`shore`), `game/modules/worlds/worlds.gd` / `world_form.gd` (`rule`, `gen`), `game/modules/faith/faith.gd:104` (`owl` in `folks.json`): prüfen Bool-Felder per `.has(...)` statt `.get(..., false)`. Ein explizites `false` im JSON würde im Spiel als wahr gelten (wichtig für künftige Editoren in A3/Phase 2).
- `game/modules/tales/tales.json` und `game/modules/finds/finds.json`: verwenden die Tat `"plunder"`, die zwar in `alignment/deeds.json` existiert, aber in `settlement.gd` `DEEDS` und `faith/faith.json` `impress` fehlt.
- Cross-Modul-Texte: `quests.finds.*` liegen in `finds/locale/`; `worlds.{year,seasons,wildlife,wolves,tales}*` liegen in `year/`/`wild/`/`tales/locale/`; 15 `advisors.say.*`-Schlüssel liegen in `year/`/`wild/locale/`. `OmgContent` schlägt Texte bereits modulübergreifend nach.
- Fehlender abschließender Zeilenumbruch u. a. in `life/genes.json`, `tales/tales.json`, `alignment/locale/*.json`, `flora/locale/*.json`, `miracles/locale/*.json` (erledigt sich mit A1b).

## Anträge an das Framework

| Was fehlt | Wofür | Was es schon gibt | Wartet |
|---|---|---|---|
| Umstellung der 28 Dateien aufs gemeinsame Format und der Module auf `Omg.content.read()` + `content_changed()` (Paket A1b) | Live-Vorschau von Entwürfen und saubere Diffs beim Speichern | `Omg.content`, `OmgContent.format()` (A1) | A4 (Sprachen), Vorschau in A3 |
| `vocabulary(name)` und `gauges()` in `module.gd` / Modulen (V-04, Paket A7) | Ablösung der vorläufigen Vokabellisten in `content.json` und direkten Feldauslesens in `OmgLab` | Vorläufige Listen in `content.json`, Feldleser in `OmgLab` | B2, B3, C2, C3, D1, D2 |

## Bitten an Astra

| Was | Wo es gebraucht wird | Maße, Vorbild |
|---|---|---|

*(Für A1 und A6 noch keine.)*

## Fragen an den Projektgründer

*(Für A1 und A6 noch keine. Vor Paket A5 folgt ein Vorschlag für ein maschinenlesbares Herkunftsformat neben `LIZENZEN.md`.)*

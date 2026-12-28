# Verträge zwischen Studio und Framework

Ein Vertrag legt Schnittstelle und Datenformat fest, bevor jemand baut. Änderungen nur mit Claudes Zustimmung.

| Nr. | Gegenstand | Baut | Stand |
|---|---|---|---|
| V-01 | Studio-Module laden | Claude | **fertig**, getestet |
| V-02 | Inhaltsschicht `Omg.content` | Gemini, Umstellung der Module: Claude | freigegeben |
| V-03 | Beschreibung der Inhalte und Prüfung | Gemini | freigegeben |
| V-04 | Vokabeln und Messwerte der Module | Claude | nach V-02 |
| V-05 | Versuche der Glaskugel | Gemini | freigegeben |
| V-06 | Karten außer `genesis` | Claude | geplant für Phase 2 |
| V-07 | Pakete aus reinen Daten | Gemini nach Freigabe | Entwurf |
| V-08 | Werte aus dem Code in Daten | Claude | laufend |
| V-09 | Inhalte im Netz vergleichen | Claude | nach V-02 |
| V-10 | Völker, Arten und Baustile entsperren | Claude, Bild: Astra | geplant für Phase 2 |

## V-01 · Studio-Module laden

- Module liegen in `game/atelier/<name>/` mit `module.json` wie in [Kapitel 16](../16-sdk.md). Kennungen beginnen mit `atelier_`, nur das Fenster selbst heißt `atelier`. `side` ist `client`, beim Rechenkern `both`.
- Geladen werden sie nur mit dem Startparameter `atelier` (`OmgModules.ATELIER`, `OmgModules.folders(args)`).
- `without=hud,shell` lässt Module für diesen Start weg. Im Studio: `without=hud,shell,book,alerts,advisors,hand,quests,campaign`. Wer Aufgaben oder Kapitel bearbeitet, lädt `quests` und `campaign` mit und blendet deren Anzeige aus.
- Tests liegen in `game/atelier/tests/<reihe>.gd`, Aufruf `DIR=atelier/tests sh tools/test.sh [reihe]`. Die Reihe `texts` des Spiels prüft die Sprachdateien des Studios mit.

## V-02 · Inhaltsschicht

Neue Datei `game/framework/content.gd`, Klasse `OmgContent`, erreichbar als `Omg.content`. In `kernel.gd` kommen dafür zwei Zeilen hinzu, im Startauftrag freigegeben: `var content := OmgContent.new()` und `content.setup(self)` direkt nach `loc.setup(self)`.

Eine Kennung ist `<modul>/<katalog>`, zum Beispiel `works/works`, `quests/quests`, `life/genes`. Die Erscheinungen des Kerns heißen `framework/appearance`, ihre Beschreibung liegt in `game/framework/content.json`.

**Unabhängig von geladenen Modulen:** Die Schicht sucht ihre Kataloge selbst in `res://framework` und in den Ordnern aus `OmgModules.folders(args)`, nicht über laufende Module. Beim `setup` liest sie nur die Beschreibungen, Inhalte erst beim ersten Zugriff. So steht sie schon in jedem `setup()` bereit, und Inhalte von Modulen, die mit `without=` fehlen, lassen sich trotzdem bearbeiten. Dasselbe gilt für Texte: Sie kommen aus `<ordner>/locale/<sprache>.json`, nicht aus `Omg.loc.tables`, denn dort fehlen nicht geladene Module, und die Tabellen kennen das Modul eines Schlüssels nicht. Nach dem Setzen eines Textes bekommt `Omg.loc` den neuen Stand, damit die Vorschau ihn zeigt.

| Aufruf | Wirkung |
|---|---|
| `read(id) -> Variant` | gültiger Inhalt: Grundlage, darüber Pakete, darüber Entwurf. Aufrufer dürfen das Ergebnis nicht verändern |
| `base(id) -> Variant` | nur die Datei |
| `list() -> Array[Dictionary]` | alle Kataloge: `{id, module, file, shape, version, count, digest, draft}` |
| `about(id) -> Dictionary` | Beschreibung aus V-03 |
| `check(id, data) -> Array[Dictionary]` | Mängel, siehe V-03 |
| `draft(id, data)`, `discard(id)` | Entwurf setzen oder verwerfen; nur mit `atelier`, sonst Fehler |
| `write(id, data) -> Dictionary` | prüfen, sichern, schreiben; `{ok, faults, path}` |
| `text(key, lang)`, `set_text(module, key, lang, value)` | Texte lesen und als Entwurf setzen; `write` nimmt zugehörige Texte mit |
| `digest() -> String` | Prüfsumme aller gültigen Inhalte ohne Entwürfe, für Netz, Labor und Fehlerberichte |
| Signal `changed(id)` | nach Entwurf, Verwerfen, Schreiben |

**Lesen:** Fehlt eine Datei oder ist sie kaputt, meldet die Schicht das mit Datei und Zeile (`JSON.parse()` mit `get_error_line()`) und liefert leer. Kein Absturz.

**Schreiben:**

1. Hat sich die Datei seit dem Laden geändert (Prüfsumme), wird verweigert: Mangel `changed_on_disk`. Drei Agenten arbeiten gleichzeitig, das kommt vor.
2. Mängel der Stufe `error` verhindern das Schreiben, `warn` nicht.
3. Die alte Fassung kommt nach `<Datenordner>/atelier/history/<zeit>-<modul>-<katalog>.json`, dazu eine Zeile in `history.jsonl` mit Zeit, Katalog, geänderten Pfaden und Notiz.
4. Geschrieben wird erst daneben, dann umbenannt, wie in `framework/saves.gd`.
5. In der Entwicklung geht es in die Projektdatei (`ProjectSettings.globalize_path`), wie heute bei `devtools.gd save_advisors()`. Im exportierten Spiel ist `res://` schreibgeschützt, dort gibt es bis V-07 nur Lesen.

**Format der Dateien.** Godot liest jede Zahl als Kommazahl und schriebe `1` als `1.0` zurück. Deshalb schreibt nur ein gemeinsamer Schreiber (`OmgContent.format(data) -> String`):

- UTF-8, Zeilenende LF, Tabulator, Datei endet mit Zeilenumbruch.
- Reihenfolge der Schlüssel bleibt, Neues kommt ans Ende.
- Ganze Zahlen ohne Nachkommastelle, sonst so kurz wie möglich ohne Verlust.
- Ein Eintrag der obersten Ebene steht in einer Zeile: `"key": {"a": 1, "b": [1, 2]}`. Ist sie länger als 160 Zeichen, bricht die nächste Ebene nach derselben Regel um.
- Unbekannte Felder bleiben immer erhalten.

Die 28 vorhandenen Dateien sind verschieden gesetzt. Sie werden **einmal** umgestellt, von Claude, in einem eigenen Commit ohne inhaltliche Änderung. Gemini liefert dafür den Schreiber und einen Test, der beweist: `parse(format(parse(datei)))` ist gleich `parse(datei)`, und `format` ändert eine bereits umgestellte Datei nicht mehr. Bis dahin schreibt kein Editor in Projektdateien.

**Module umstellen** (Claude, danach): `JSON.parse_string(FileAccess.get_file_as_string("res://modules/x/y.json"))` wird zu `Omg.content.read("x/y")`. Dazu kommt in `module.gd` die leere Methode `content_changed(id: String)`. Module, die sie überschreiben, zeigen Entwürfe ohne Neustart; bei allen anderen startet die Vorschau ihre Welt neu.

## V-03 · Beschreibung der Inhalte

Je Modul eine neue Datei `game/modules/<name>/content.json`. Sie steht neben den Daten, damit Beschreibung und Inhalt zusammenbleiben, und ist neu, damit niemand in fremde Dateien greift.

```
{
	"quests": {
		"file": "quests.json", "version": 1, "shape": "map",
		"texts": {"must": ["quests.{id}.title"], "may": ["quests.{id}.intro.#", "quests.{id}.step.#", "quests.{id}.outro.#"]},
		"entry": {
			"sign": {"type": "text", "must": true},
			"needs": {"type": "refs", "to": "quests/quests"},
			"after": {"type": "int", "min": 0, "unit": "s"},
			"start": {"type": "pick", "of": "@quests.starts"},
			"intro": {"type": "list", "of": {"type": "tuple", "of": [{"type": "pick", "of": ["good", "bad"]}, {"type": "text"}]}},
			"steps": {"type": "list", "must": true, "of": {"type": "row", "fields": {"event": {"type": "text"}, "n": {"type": "int", "min": 1},
				"mark": {"type": "tag", "of": "@quests.marks"}, "check": {"type": "call", "of": {"found": [], "grip": [{"type": "int"}], "stock": [{"type": "text"}]}}}}}
		}
	}
}
```

Das Beispiel zeigt die Form und ist nicht vollständig. Felder, Grenzen und Werte entnimmt Gemini dem Code, der sie liest, nie der Vermutung.

| `shape` | Aufbau |
|---|---|
| `map` | Schlüssel → Eintrag |
| `list` | Liste von Einträgen |
| `parts` | feste Abschnitte mit eigener Beschreibung, etwa `order` und `kinds` in `works.json`; `"parts": {"kinds": {"shape": "map", "entry": {…}}}` |

| `type` | Bedeutung | Zusätze |
|---|---|---|
| `int`, `float` | Zahl | `min`, `max`, `step`, `unit`, `std` |
| `bool`, `text`, `color`, `point` | Wahrheitswert, Zeichenkette, `#rrggbb`, Koordinaten | |
| `pick`, `picks` | eine oder mehrere Auswahlen | `of`: Liste oder `@modul.vokabel` aus V-04 |
| `ref`, `refs` | Verweis auf einen Eintrag | `to`: `works/works.kinds` |
| `file` | Datei unter `res://assets` | `kind`: `model`, `image`, `sound` |
| `list`, `map`, `row`, `tuple` | geschachtelt; `tuple` ist eine Liste fester Länge wie `["good", "point"]` | `of`, `fields` |
| `call` | Liste, deren erster Wert bestimmt, was folgt: `["found"]`, `["grip", 1]`, `["stock", "food"]` (`check`, `show`, `reach` in Aufgaben) | `of`: Wort → Liste der weiteren Felder |
| `tag` | Wort mit wahlweisem Zusatz: `nest`, `store:0`, `center:3` (`mark` in Aufgaben) | `of` prüft den Teil vor dem Doppelpunkt |
| `either` | eine von mehreren Formen, etwa ein Wert oder eine Liste davon (`where` in Aufgaben) | `of`: Liste von Feldern |
| `any` | noch nicht beschrieben, nur als Rohtext bearbeitbar | |

Jedes Feld kann `must`, `std` und `since` (Fassung) haben. Feldnamen und Hilfen zeigt das Studio über Textschlüssel `atelier.field.<modul>.<katalog>.<feld>` und `….tip`; sie liegen im Studio, nicht im Spiel.

**Mangel:** `{level: "error"|"warn"|"hint", code, id, path, args}`. `path` ist eine Liste wie `["steps", 2, "check"]`, damit ein Klick zum Feld springt. Text dazu unter `atelier.fault.<code>`.

| Stufe | Codes | Folge |
|---|---|---|
| `error` | `broken_json`, `missing`, `type`, `not_in_list`, `dead_ref`, `missing_text` (Pflichttexte), `placeholder`, `duplicate`, `changed_on_disk` | Speichern gesperrt |
| `warn` | `range`, `missing_file`, `missing_text` (wahlweise Texte), `too_long` | Speichern erlaubt, bleibt sichtbar |
| `hint` | `unknown_field`, `not_described`, `maybe_unused` | nur Hinweis; unbekannte Felder bleiben erhalten |

Meldet eine Prüfung bei echten, im Spiel funktionierenden Inhalten einen Fehler, ist zuerst die Beschreibung verdächtig, nicht der Inhalt.

Regeln über mehrere Kataloge hinweg (Kapitel lösbar, Bauwerk erreichbar) schreibt jeder Editor als eigene Prüfung und meldet sie im selben Format.

## V-04 · Vokabeln und Messwerte

Zwei neue leere Methoden in `module.gd`, die Claude in den Modulen füllt:

```
func vocabulary(name: String) -> Array        # quests: "starts", "marks", "checks"; tales: "effects", "needs"; structures: "styles"; works: "does"
func gauges() -> Dictionary                   # {"people.count": 212, "stock.food": 340.0, …}, nur lesen, nichts verändern
```

Bis dahin steht die Liste vorläufig ausgeschrieben unter `of` in `content.json` und ein Test vergleicht sie mit dem Code. Messwerte liest das Labor so lange aus öffentlichen Feldern der Module.

## V-05 · Versuche der Glaskugel

Aufruf: `sh tools/atelier_lab.sh <auftrag.json> [ordner]`. Dahinter steht je Startwert ein eigener Prozess: `--headless res://atelier/lab/run.tscn -- atelier job=… seed=… out=…`, höchstens vier zugleich, jeder mit eigenem `OMG_DATA`.

```
{"name": "winter_hunger", "world": {"map": "random", "people": 200, "year": 8}, "more": {"hour": 9.0},
 "seeds": [77, 78, 79], "days": 24, "every": 0.25, "gauges": ["people.count", "stock.food"],
 "events": ["hardship", "chronicle"], "do": [{"day": 3.0, "action": "weather", "args": {"kind": "storm"}}],
 "stop": [{"gauge": "people.count", "below": 1}], "without": []}
```

- `world` geht durch `Omg.mod("worlds").params(world, more)`. Eine unbekannte Karte direkt an `Omg.begin_world` bricht ab.
- Gerechnet wird ausschließlich mit `Omg.sim_step()`. Ein Takt ist 0,1 s, ein Tag 4800 Takte. Schrittweite und Regeln bleiben unberührt.
- Eingriffe laufen über `Omg.actions`, wie im Spiel.
- Ergebnis je Startwert eine Datei `.jsonl`. Erste Zeile: `{"job", "seed", "commit", "dirty", "digest", "gen", "api", "without", "real": true, "started"}`. Danach `{"t": 12000, "day": 2.5, "g": {…}}` und `{"t": 12040, "e": "hardship", "a": {…}}`. Letzte Zeile: Dauer, Takte je Sekunde, Kosten je Modul, Prüfsumme des Endzustands.
- `real` ist nur wahr, wenn `without` leer ist und keine Regel für den Versuch gelockert wurde. Sonst zeigt jede Auswertung deutlich „vereinfacht“.
- Derselbe Auftrag liefert zweimal dieselbe Prüfsumme des Endzustands. Dafür gibt es einen Test.
- `Omg.saves.snapshot()` nennt unter `meta.saved` die Uhrzeit. Verglichen wird deshalb nur `snapshot().modules`, mit `OmgModule.differ`.

## V-06 · Karten außer `genesis`

Heute lässt `worlds.clean()` nur `genesis` und `random` zu, `_read()` sucht nur unter `res://worlds/`. Geplant ist ein **Rezept**:

```
{"id": "drei_buchten", "version": 1, "gen": {"v": 3, "seed": 77, "shape": 0, …},
 "edits": [{"do": "raise", "at": [120, -40], "r": 18, "by": 2.5}, …],
 "places": {"village": [30, 7, 24, 0]}, "towns": […], "marks": […], "rules": {…}}
```

Die Änderungen laufen über die vorhandenen Landwerkzeuge (`land.json`, `terrain.sculpt`, `flatten`, `paint`). Einzelheiten legt Claude vor Phase 2 fest. Gemini sammelt bis dahin in `gemini.md`, was der Editor braucht.

## V-07 · Pakete aus reinen Daten (Entwurf)

`package.json`: `id`, `version`, `title` (je Sprache), `author`, `license`, `sources` (Herkunft je Datei), `game` (nötige API-Fassung wie `^0.1`), `requires` (andere Pakete), `content` (Kataloge), `override` (Einträge, die Vorhandenes ersetzen), `digest`.

- Ablage `<Datenordner>/packages/<id>/`. Dateinamen nur aus `a-z 0-9 _ - . /`, keine Verweise nach außen, höchstens 200 MB, höchstens 2000 Dateien.
- Erlaubt: `.json .png .webp .jpg .ogg .wav .glb`. Alles andere wird abgewiesen, besonders `.gd .gdshader .tscn .tres .res .dll .so`.
- Jeder Katalog durchläuft V-03. Einträge heißen `<paket>:<name>`, so stößt nichts zusammen; ersetzen darf ein Paket nur, was unter `override` steht.
- Im Netz bestimmt der Server die Pakete. Wer abweicht, bekommt gesagt, welches fehlt. Kein selbsttätiges Herunterladen.
- Spielstände nennen ihre Pakete. Fehlt eins, warnt das Spiel vor dem Laden.

Format und Prüfung gehören in Phase 5. Verteilung, Bewertung und Marktplatz sind nicht freigegeben.

## V-08 · Werte aus dem Code in Daten

Balance beginnt dort, wo Werte Daten sind. Claude überführt Konstanten nach und nach in Kataloge `<modul>/balance.json`. Erste Kandidaten: `life/soul.gd`, `life/physique.gd` (`EFFORT`), `life/diet.gd` (`FARES`), `life/mind.gd` (`RATE`, `DECAY`), `miracles.gd` (`WEATHER`, `HOLD`), `worlds.gd _towns()`, Grenzwerte der Chronik. Gemini meldet, welche Werte bei Auswertungen am meisten fehlen.

## V-09 · Inhalte im Netz

`net._fingerprint()` vergleicht nur Namen und Fassungen der Module. Zwei Rechner mit verschiedenen Inhalten würden heute unbemerkt auseinanderlaufen. Nach V-02 kommt `Omg.content.digest()` hinzu.

## V-10 · Völker, Arten und Baustile entsperren

| Sperre | Ort |
|---|---|
| zweites Volk fest als „das andere“ | `settlement/folks.gd assign()`, `alignment.gd MISTY`, `settlement/crowd.gd` |
| Baustile und ihre Namen | `structures.gd STYLES`, `joinery.gd`, `trim.gd`, `fx/eyrie.gd`, `fx/square.gd` |
| Arten | `shell/choice.gd KINDS`, `shell/regalia.gd`, `fx/brood.gd`, `fx/morsel.gd`, `life.gd` |

Bis dahin zeigen die Editoren diese Grenzen offen an: „Ein drittes Volk braucht noch eine Erweiterung im Spiel“, statt etwas speichern zu lassen, das nicht wirkt.

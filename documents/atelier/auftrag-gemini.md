# Auftrag an Gemini, Runde 2: Das Studio geht auf

Stand 28. Dezember 2026, abends. Grundlage ist `origin/entwicklung`. Runde 1 (A1 Inhaltsschicht, A6 Rechenkern) ist übernommen, die Rückmeldung steht in der [Tafel](tafel.md#rückmeldungen-von-claude).

## Was jetzt zu tun ist

| Schritt | Paket | Fertig, wenn |
|---|---|---|
| 1 | **A1c · Auflagen** aus der Abnahme | alle sechs Punkte der Tafel erledigt, je mit Test |
| 2 | **A2 · Fenster des Studios** | siehe unten |
| 3 | **A3 · Gemeinsame Bausteine** | siehe unten |
| 4 | **A4 · Sprachen** | siehe unten; beginnt erst, wenn A1b auf der Tafel „übernommen“ heißt |
| 5 | **A5 · Bibliothek** | siehe unten |
| nebenbei | **Messreihe** mit der Glaskugel, siehe unten | Bericht liegt vor |

Der Reihe nach, höchstens zwei Pakete zugleich. Lieber A1c und A2 ganz fertig als alles halb. Vor dem Beginn und vor jedem Paket `git fetch origin` und `git merge origin/entwicklung`: Ich stelle gerade die Inhaltsdateien aufs gemeinsame Format um und die Module auf `Omg.content` (A1b). Deshalb in dieser Zeit **keine Inhaltsdateien schreiben**, auch nicht zum Ausprobieren; Schreibtests laufen wie bisher in eigenen Ordnern.

**Zur Zusammenarbeit an `framework/content.gd` und `schema.gd`:** Sie bleiben deine Dateien. Ich habe `OmgSchema._same()` ergänzt und füge für A1b `OmgContent.copy(id)` hinzu. Neue Haltungen, Arten oder Bauten tragen Astra und ich selbst in die `content.json` des Moduls ein; der Test `content` erinnert uns daran.

### Messreihe: Ist das Spiel so schwer, wie wir glauben?

Alle Zahlen zum Schwierigkeitsgrad sind bisher geschätzt. Lass nach A1c deine fünf Aufträge mit je mindestens sechs Startwerten laufen, während du an A2 arbeitest, höchstens drei Läufe zugleich. Bericht in `documents/atelier/berichte/01-erste-messreihe.md`, höchstens zwei Seiten:

- Welche Frage, welche Antwort, wie viele Läufe, wie groß die Streuung. Median und schlechtester Fall, nicht nur Mittelwerte.
- Überstehen Dörfer mit 24, 80 und 200 Leuten drei Winter ohne Hilfe des Gottes? Woran scheitern sie?
- Wie oft zieht Grollmar los, wie oft gewinnt er ein Dorf?
- Auffälliges mit Startwert und Tag, damit ich es nachstellen kann. Ursachen nur nennen, wenn sie belegt sind, sonst als Vermutung kennzeichnen.
- Keine Änderungen an Spielwerten. Vorschläge sind willkommen, entschieden wird im Spieltest.

## Grundlagen

Dieser Teil gilt seit Runde 1 unverändert.

Willkommen im Team. Du baust das Studio, mit dem **Oh My Gods!** seine Inhalte bekommt, und das Labor, das nachmisst, ob sie funktionieren. Claude leitet die Technik und nimmt ab, Astra gestaltet das Spiel, der Projektgründer entscheidet über alles Kreative.

**Bitte zuerst lesen, in dieser Reihenfolge:**

1. [Zusammenarbeit](README.md): was dir gehört, was nicht, wie übergeben wird. **Verbindlich.**
2. [Kapitel 21](../21-atelier.md): was das Studio ist, wie es gebaut wird, was schon da ist.
3. [Verträge](vertraege.md): V-01, V-02, V-03 und V-05 brauchst du in dieser Runde.
4. [Kapitel 16](../16-sdk.md): Module, Kern, Datenformate. Dein wichtigstes Nachschlagewerk.
5. [Kapitel 19](../19-art-bible.md) und unten „Aussehen“.

## Start

| | |
|---|---|
| Dein Ordner | `F:\Projects\OhMyGods!\proben\atelier` (eigener Arbeitsbaum, nur hier arbeiten) |
| Dein Zweig | `feature/atelier` |
| Engine | Godot 4.8, `F:\Projects\_engine\Godot_v4.8-stable_win64_console.exe`; Skripte finden sie selbst |
| Konsole | PowerShell in einer Sandbox; die Skripte laufen mit `sh`. Pfade in Anführungszeichen, der Ordner enthält ein `!` |
| Sprache | Doku, Kommentare, Commits Deutsch; Bezeichner Englisch |

```
git fetch origin && git merge origin/entwicklung      # vor jedem Paket
sh tools/godot.sh --headless --import                  # nach neuen Klassen (class_name) oder Dateien
sh tools/pruefen.sh                                    # Schreibfehler in allen Skripten, nach jeder Änderung
sh tools/test.sh core texts                            # Reihen des Spiels, ohne Namen alle
sh tools/atelier_test.sh                             # Reihen des Studios
```

**Konsole und Rechte:** Startet dich Claude über die Kommandozeile, läuft deine Konsole abgeschottet: Schreiben geht nur in deinem Ordner. Git und `sh tools/…` brauchen Zugriff außerhalb. Fordere dafür die Ausführung außerhalb der Sandbox an, das ist freigegeben. Bedingung: ein Befehl je Aufruf, ohne Pipe, Umleitung, Verkettung oder Variable davor. Was abgelehnt wird, umgehst du nicht, sondern trägst es in `gemini.md` ein.

Alle Prüfungen laufen am 28.12.2026 fehlerfrei: 41 Reihen des Spiels, 3 Reihen des Studios (`start`, `lab`, `mutations`). Volle Testläufe dauern einige Minuten; während der Arbeit genügen die betroffenen Reihen, vor der Übergabe laufen alle.

Du hast diesen Auftrag am 28.12.2026 vorab gelesen und fünf Lücken gemeldet (Kennung von `appearance.json`, Ladezeitpunkt der Inhaltsschicht, Feldtypen der Aufgaben, Reihenfolge von A1 und A2, Einstellungen ohne `shell`). Alle sind in Auftrag und Verträgen eingearbeitet.

**Beginne mit Paket A1c.** Neue Unklarheiten kommen in `gemini.md`; arbeite an allem weiter, was davon nicht abhängt.

## Was du unbedingt wissen musst

- **`Omg` ist der Kern** (Autoload, `game/framework/kernel.gd`). Alles andere ist ein Modul und mit `Omg.mod("name")` erreichbar, `null` wenn es fehlt.
- **Es gibt genau eine Welt.** `Omg.begin_world(params)` beginnt sie, `Omg.end_world()` beendet sie, `Omg.sim_step()` rechnet einen Takt (0,1 s). Parameter baut immer `Omg.mod("worlds").params(wahl, mehr)`. Eine falsche Karte direkt an `begin_world` bricht ab.
- **Die Simulation ist wiederholbar.** Zufall kommt aus `OmgRng`, nie aus `randf()`. Eingriffe laufen über `Omg.actions.request(name, args)`. Das Studio ändert nie heimlich Felder fremder Module.
- **Texte** liegen in `locale/de.json` und `en.json` je Modul. Im Code nur `OmgLoc.t(key, args)` und `OmgLoc.bind(knoten, eigenschaft, key, args)`; `bind` hält beim Sprachwechsel alles aktuell. Mehrzahl: `{n|one=ein Haus|other={n} Häuser}`. Der Test `texts` findet feste Texte im Code und schlägt an.
- **`game/worlds/genesis/map.json` nie ausgeben oder in einen Editor laden**, sie ist riesig.
- **Zahlen:** `JSON.parse_string` macht aus jeder Zahl eine Kommazahl. `int(...)`, wo eine ganze gebraucht wird; schreiben nur über den gemeinsamen Schreiber aus V-02.
- **Datenordner:** Tests und Studio nutzen einen eigenen über die Umgebungsvariable `OMG_DATA`. Echte Spielstände unter `%APPDATA%\OhMyGods` nie anfassen.
- Weltweite Klassen (`class_name`) beginnen mit `Omg`. Sieh nach, ob es den Namen schon gibt.
- Module mit `"side": "client"` fehlen in Läufen ohne Bild.

### Vorhandenes, das du benutzt

| Aufgabe | Hier |
|---|---|
| Fenster, Knöpfe, Beschriftung | `framework/style.gd`: `OmgStyle.get_theme()`, `.label(key, art)`, `.button(key, fn)` |
| Farben je Gesinnung | `framework/appearance.gd`: `Omg.look.color(key)`, Signal `changed` |
| Dunkle Bänder, Zierrat | `modules/hud/band.gd` `OmgBand.make/strip`, `modules/hud/ornament.gd` `skin()`, `inlay()`; Zeichen: `modules/hud/glyph.gd` |
| Einstellungen | `Omg.config.define(key, standard, {min, max, group, label})` |
| Sprachprüfung | `framework/loc.gd`: `tables`, `folders`, `audit()`, `slots()`, `variants` |
| Sicheres Schreiben | `framework/saves.gd` (daneben schreiben, umbenennen, `.bak`) |
| Schreiben ins Projekt | `modules/devtools/devtools.gd`, `save_advisors()` |
| Weltvorschau | `modules/worlds/worlds.gd`: `preview()`, Signal `previewed`; Formular `world_form.gd` |
| Bild eines Bauwerks | `modules/plans/thumbs.gd`: `want(art, ziel)` |
| Welt im Teilfenster | Kapitel 21, „Echte Vorschau“; Beispiel mit eigener Kamera: `modules/book/hall.gd` |
| Zustand vergleichen | `OmgModule.differ(a, b)` nennt die erste abweichende Stelle |
| Kosten je Modul | `Omg.sim_cost` (Mikrosekunden) |
| Start ohne Bild | `game/tests/runner.gd`, `tools/test.sh` als Muster für parallele Prozesse |
| Werkzeuge, Befehle | `framework/tools.gd`; Befehle stehen in Kapitel 16 |

### Die Inhalte in Zahlen

Alle unter `game/modules/`. Die Textschlüssel sind aus den Sprachdateien abgeleitet, `#` ist eine laufende Nummer.

| Katalog | Datei | Einträge | Texte je Eintrag |
|---|---|---|---|
| Stätten | `works/works.json` (`order`, `kinds`) | 47 | `structures.kind.{id}`, `works.about.{id}`, mit Stufen `works.stage.{id}.#` |
| Ausbaustufen | `works/stages.json` | 8 | |
| Grundbauten | `structures/buildings.json` | 35 | `structures.kind.{id}` |
| Handlungen der Kreatur | `life/acts.json` | 59 | `life.act.{id}`, `life.think.{id}` (58 von 59) |
| Gene | `life/genes.json` (`chromosomes`, `genes`) | 37 auf 8 | `life.gene.{id}` |
| Arten | `life/species.json` | 2 | `life.species.{id}`, `shell.choice.{id}` |
| Völker | `settlement/folks.json` | 2 | `settlement.folk.{id}`, `worlds.folk.{id}` |
| Namen, Dörfer | `settlement/names.json`, `towns.json`, `worlds/names.json` | | |
| Wunder | `miracles/miracles.json` | 6 | `miracles.kind.{id}`, `miracles.info.{id}` |
| Wunderbausteine, Verbindungen | `miracles/blocks.json`, `pairs.json` | 16, 7 | `miracles.block.{id}` |
| Aufgaben | `quests/quests.json` | 16 | `quests.{id}.title`, `.intro.#`, `.step.#`, `.outro.#`, `.outro.good.#`, `.outro.bad.#` |
| Kapitel | `campaign/chapters.json` (`order`, `chapters`) | 6 | `campaign.{id}.title`, `.motto`, `.about`, `.pro.#.#`, `.end.good/even/bad` |
| Begebenheiten | `tales/tales.json` | 12 | `tales.{id}.title`, `.good`, `.bad`, `.<schritt>`, `.<schritt>.<antwort>`, `….end` |
| Chronik | `chronicle/chronicle.json` | 33 | `chronicle.{id}.title`, `.true`, ab Gewicht 4 `.told.#`, `.day` |
| Funde | `finds/finds.json` | 7 | `finds.kind.{id}`, `.about.{id}`, `.found.{id}`, `.talk.{id}.#` |
| Weltregeln | `worlds/settings.json` | 38 | `worlds.{id}`, `worlds.{id}.tip` |
| Voreinstellungen | `worlds/presets.json` | 4 | `worlds.preset.{id}` |
| Beraterzeilen | `advisors/lines.json` | 53 Themen, 85 Zeilen | `advisors.say.{id}.#` |
| Gesinnung | `alignment/deeds.json` (`axes`, `weights`, `effects`, `deeds`) | 26 Taten | `alignment.deed.{id}` |
| Ränge | `ascent/ascent.json` | 6 | `ascent.rank.#`, `.gives.#`, `.goal.#`, `.rise.#.1/.2` |
| Glaube, Land, Pläne, Pflanzen | `faith/faith.json`, `land/land.json`, `plans/plans.json`, `flora/kinds.json` | –, 10, 8, 20 | `land.tool.{id}`, `land.tip.{id}`, `flora.kind.{id}` |
| Erscheinung (als einzige unter `game/framework/`) | `appearance.json`, Kennung `framework/appearance` | 3 | |

Dazu 2550 Texte je Sprache.

## Arbeitspakete

Der Reihe nach, höchstens zwei zugleich. Nach jedem Paket: Commit, `tafel.md`, `gemini.md`. **Lieber drei ganz fertig als sieben halb.**

### A1 · Inhaltsschicht (übernommen)

Vertrag V-02 vollständig, aus V-03 das Format der Beschreibungen, Lesen und Prüfen.

- Neu: `framework/content.gd`, `framework/schema.gd`, `game/tests/suites/content.gd`. In `framework/kernel.gd` darfst du dafür genau die zwei Zeilen aus V-02 ergänzen. Mehr nicht.
- `content.json` zuerst für `quests`, `works`, `worlds`, `miracles`, `life`, `settlement`, danach die übrigen. Felder aus dem Code ablesen, der sie benutzt.
- **Fertig, wenn:** alle 28 Kataloge gelistet und lesbar sind; die Prüfung auf allen echten Inhalten null Mängel der Stufe `error` meldet; jeder Mangel aus V-03 einen eigenen Test hat; `format` den Beweis aus V-02 für alle Dateien besteht; eine absichtlich kaputte Datei eine Meldung mit Zeile ergibt und nichts abstürzt; der Start des Spiels höchstens 50 ms länger dauert.
- Findet die Prüfung echte Fehler in den Inhalten, ändere sie nicht, sondern trage sie in `gemini.md` ein.

### A2 · Fenster des Studios

`game/atelier/bench/`, Modul `atelier`, Szene `bench.tscn`, dazu `atelier.cmd` im Hauptverzeichnis nach dem Muster von `titel.cmd`, mit `OMG_DATA=%~dp0proben\atelier-daten`. Der Ordner entsteht im jeweiligen Arbeitsbaum und wird nicht eingecheckt. Wie `titel.cmd` startet es die Fassung ohne Konsole; `_console.exe` ist für Prüfungen da.

- Aufbau: oben ein Band mit Name, Suche, Sprache und Speichern; links Bereiche und Bibliothek; Mitte der Editor; rechts Eigenschaften; unten Mängel und Verlauf. Alle Ränder verschiebbar und einklappbar, die Anordnung bleibt gespeichert.
- **Anmeldung der Editoren** über das Modul, damit neue ohne Änderung am Fenster dazukommen: `Omg.mod("atelier").add_editor({id, title, sign, order, catalogues, open: Callable})`. Ein Bereich erscheint erst, wenn es seinen Editor gibt. Keine Vorschau auf Kommendes, keine toten Knöpfe.
- Rückgängig und Wiederholen über alle Editoren hinweg (`Strg+Z`, `Strg+Y`), zusammengehörige Änderungen als ein Schritt. Verlauf mit Zeit und Beschreibung, Rückkehr zu jedem Punkt.
- Schnellsuche (`Strg+K`) über alle Einträge und Befehle, Speichern `Strg+S`, Vor und Zurück wie im Browser, Tastenübersicht.
- Ungespeichertes ist sichtbar markiert. Beim Schließen wird gefragt. Nach einem Absturz sind Entwürfe wieder da.
- `shell` ist im Studio nicht geladen, dort steht aber die Einstellung `access/text`. Fehlt sie in `Omg.config.entries`, meldet das Studio sie mit denselben Grenzen (0,85 bis 1,4) selbst an und setzt `content_scale_factor` wie `shell.gd _apply()`. `access/reduced_motion` kommt aus `camera`, das Modul bleibt geladen.
- **Fertig, wenn:** Start in unter 5 Sekunden, bedienbar bei 1280 × 720 und 2560 × 1440, nur mit Tastatur bedienbar, Sprachwechsel im Betrieb, Test für Rückgängig mit 200 gemischten Schritten.

### A3 · Gemeinsame Bausteine

`game/atelier/parts/`: Liste mit Filter, Mehrfachauswahl und Kontextmenü; **Formular, das aus der Beschreibung (V-03) von selbst entsteht**; Feld für Texte in allen Sprachen nebeneinander; Auswahl für Verweise mit Vorschau; Mängelliste mit Sprung zum Feld; Vergleich zweier Fassungen; Bühne für Modelle; Teilfenster mit echter Welt.

- Ist ein Feld noch nicht beschrieben, erscheint es als Rohtext. Nichts verschwindet.
- Listen bleiben bei 5000 Einträgen flüssig.
- **Fertig, wenn:** sich jeder Katalog mit Liste und Formular öffnen, ändern, prüfen und als Entwurf in der Vorschau sehen lässt, ganz ohne eigenen Editor. Damit sind einfache Inhalte bereits pflegbar.

### A4 · Sprachen

`game/atelier/words/`, der erste vollständige Editor und die Probe für A1 bis A3.

- Tabelle aller Schlüssel mit allen Sprachen nebeneinander, Suche im Schlüssel und Text, Filter nach Modul, fehlend, gleich wie Deutsch, Platzhalter ungleich, zu lang.
- Ungenutzte Schlüssel als Hinweis. Achtung: Viele Schlüssel setzt der Code zusammen (`"works.about." + art`). `game/tests/suites/texts.gd` zeigt, wie man sie erkennt. Zweifelsfälle heißen „vielleicht ungenutzt“.
- Vorschau im echten Bauteil mit echten Werten, Mehrzahlformen einzeln, Länge im Vergleich zum Platz.
- Neue Sprache anlegen, Fortschritt je Sprache, Austausch als CSV (UTF-8) in beide Richtungen mit Prüfung vor der Übernahme.
- **Fertig, wenn:** ein Text im Studio geändert, gespeichert und im Spiel zu sehen ist; Öffnen und Speichern ohne Änderung keine Datei verändert; CSV-Ausgabe und Einlesen zusammen nichts ändern.

### A5 · Bibliothek

`game/atelier/library/`: alle Inhalte und Dateien unter `game/assets` mit Kategorien, Suche, Vorschau (Modell drehbar, Bild, Klang), Größe, Verwendung und Herkunft.

- Verwendung aus Beschreibungen (V-03), Szenen und Skripten. Zusammengesetzte Namen (`<teil>_light`, `<teil>_dark`, `decor_…`) berücksichtigen.
- Herkunft: `LIZENZEN.md` ist eine Tabelle in Fließtext. Schlage in `gemini.md` ein maschinenlesbares Format vor und baue es erst nach Zustimmung.
- Die Vorschaubilder liegen im Datenordner, nie im Projekt.
- **Fertig, wenn:** jede Datei gefunden wird, „fehlend“ keine falschen Treffer zeigt und das Studio nichts löschen kann.

### A6 · Rechenkern der Glaskugel (übernommen)

`game/atelier/lab/run.gd`, `tools/atelier_lab.sh`, Vertrag V-05. Noch ohne Oberfläche, Ergebnis sind Dateien.

- Unabhängig von A2 bis A5, darf vorgezogen werden, sobald A1 steht. Claude und Astra benutzen ihn sofort.
- Mitliefern: fünf Aufträge unter `game/atelier/lab/jobs/` mit einem Satz, welche Frage sie beantworten, etwa „Übersteht ein Dorf mit 80 Bewohnern drei Winter?“.
- **Fertig, wenn:** derselbe Auftrag zweimal dieselbe Prüfsumme liefert, auch nach vorherigen Welten im selben Prozess; ein Absturz in einem Lauf die übrigen nicht stört; 24 Spieltage mit 200 Bewohnern in unter 5 Minuten fertig sind (gemessen: 8 s je Tag).

### Danach

Phase 2 bis 5 stehen in [Kapitel 21](../21-atelier.md#reihenfolge) und auf der [Tafel](tafel.md). Jede Runde bekommt einen eigenen Auftrag mit derselben Genauigkeit, sobald das Fundament abgenommen ist.

## Die Welt, für die du baust

Du brauchst sie für Texte, Beispiele und Tonfall. Erfinde keine neue Geschichte, schlage sie vor.

- Der Spieler ist ein **junger Gott**: eine leuchtende Hand, eine Handvoll Gläubige und ein Tier, das größer wird als ihre Häuser. Ziel ist der Thron der Götter.
- **Pip** (weiß, flauschig, Federflügel) und **Grimm** (rot, ledrige Flügel, Grinsen) beraten ihn, gegensätzlich und selten hilfreich.
- **Grollmar** ist der Rivale. Er hält jede Abmachung, der Spieler darf sie brechen.
- **Talvolk** (`vale`): Fachwerk, bodenständig, eigenes Dorf Morgenthal. **Nebelvolk** (`mist`): Holz und Eulen; es wechselt den Gott nur nachts, wenn seine Eule wach ist.
- **Brumm** (`brumm`) und **Ringel** (`ringel`) sind die wählbaren Kreaturen. Jedes Tier hat eigene Lieblinge, Ängste und Macken. Es ist das Herz des Spiels.
- **Sechs Kapitel:** Der erste Ruf, Hinter den Wolken, Winter der Wölfe, Grollmar, Das Nebelvolk, Der Thron der Götter.
- **Chronik:** Die Welt merkt sich, was geschah, und erzählt es jedes Jahr größer.
- **Humor** entsteht aus dem Zusammenspiel der Systeme. Trocken, warm, nie auf Kosten Schwächerer, keine Anspielungen auf reale Religionen.

Grundlagen: [Vision](../00-vision.md), [Kreaturen, Völker und Chroniken](../20-living-world.md), [KI und Ethik](../13-ai-ethics.md).

## Aussehen

Das Studio ist die **Werkstatt eines Gottes bei Nacht**: ruhig, dunkel, aufgeräumt, mit goldenen Fäden. Es ist zuerst ein Werkzeug.

- Der Projektgründer lehnt weiße Kästen und Textwände ab. **Dunkle Flächen, seitlich auslaufende Bänder, helle Schrift.** Bausteine: `hud/band.gd`, `hud/ornament.gd`.
- Überschriften in Crimson Text, alles andere in Inter (`game/assets/fonts`). Fließtext mindestens 15 px, Kontrast mindestens 4,5.
- Zierrat nur im Rahmen, nie in Listen, Formularen und Diagrammen. Dort zählen Ausrichtung, ruhige Abstände und Dichte.
- Göttlich, irdisch, höllisch: Das Studio bleibt neutral. Die Vorschau zeigt jede Gesinnung.
- Farbe trägt nie allein eine Bedeutung, immer mit Zeichen oder Wort.
- Fehlermeldungen sagen, was falsch ist, wo, und wie man es behebt. Ohne Witz. Humor gehört in leere Zustände und Erfolge, höchstens ein Satz.
- „Bewegung verringern“ und Textgröße aus den Spieleinstellungen gelten auch hier (`access/text`).
- Brauchst du Zeichen oder Embleme, trage sie als Bitte an Astra ein und nimm bis dahin Vorhandenes.

## Qualität

Unverhandelbar:

- Keine funktionslosen Schaltflächen, keine angedeuteten Editoren.
- Keine Beispieldaten anstelle der echten Spieldaten.
- Keine zweite Engine, keine nachgebaute Simulation, kein zweites Wunder-, Aufgaben- oder Sprachsystem.
- Keine unkontrollierten Änderungen an Spielinhalten, kein selbsttätiges Löschen.
- Keine festen Texte im Code, jeder Text auf Deutsch und Englisch.
- Keine neuen Abhängigkeiten, Add-ons oder Downloads ohne Zustimmung des Projektgründers.
- Keine Zugangsdaten, keine persönlichen Angaben, nichts veröffentlichen.

Jedes Paket bringt Tests für jeden Rechenweg und ein Kapitel im Handbuch mit (`documents/atelier/handbuch/<paket>.md`, für Leute, die das Studio benutzen). Code wie im Projekt: Tabulatoren, kurze Funktionen, Kommentar nur, wo der Grund nicht offensichtlich ist.

**Bilder zur Prüfung:** nur das Spielfenster, nie der ganze Bildschirm (`tools/bild.sh` als Muster). Testfenster mittig öffnen. Eigene Bilder danach löschen, ausgewählte Belege höchstens 5 je Paket als JPG unter 200 kB in `documents/atelier/`.

**Fremde Prozesse:** Auf dem Rechner laufen oft mehrere Godot-Fenster und Tests anderer. Beende nur, was du selbst gestartet hast, über seine Prozessnummer.

## Übergabe

[gemini.md](gemini.md) ausfüllen, Paket in [tafel.md](tafel.md) auf **zur Abnahme** setzen, alles eingecheckt. Was nicht fertig ist, steht dort offen. Claude prüft nach der Liste in [README.md](README.md#übergabe-und-abnahme) und antwortet in der Tafel.

# 16 · SDK: Module schreiben

Alles im Spiel außer dem Kern ist ein Modul in `game/modules/<name>/`. Eigene Erweiterungen funktionieren genauso.

## Kleinstes Modul

```
game/modules/regenbogen/
  module.json      {"id": "regenbogen", "version": "0.1.0", "script": "regenbogen.gd",
                    "requires": {"sky": "^0.1"}, "optional": {"fx": "^0.1"}, "side": "both", "ticks": true}
  regenbogen.gd    extends OmgModule
  locale/de.json   {"regenbogen.name": "Regenbogen"}
  locale/en.json   {"regenbogen.name": "Rainbow"}
```

`requires` bestimmt die Ladereihenfolge, `optional` lädt auch ohne den Partner, `side` ist `both` oder `client` (nur mit Bild), `ticks` schaltet `sim_tick` ein.

## Lebenslauf

| Methode | Wann | Wofür |
|---|---|---|
| `setup()` | einmal beim Laden | Ereignisse, Einstellungen, Befehle, Handlungen anmelden |
| `start()` | wenn alle Module geladen sind | sich mit anderen verbinden |
| `world_begin(params)`, `world_ready()` | neue oder geladene Welt | Zustand anlegen |
| `sim_tick(dt)` | zehnmal je Sekunde | Spielregeln |
| `save_state()`, `load_state(s)` | Speichern, Laden, Netz | vollständiger Zustand |
| `dismiss()` | Esc im Spiel | oberstes eigenes Fenster schließen und `true` liefern; erst wenn keines offen ist, kommt die Pause |
| `world_end()` | Welt wird verlassen | aufräumen |

## Kern

| Dienst | Aufruf |
|---|---|
| Module | `Omg.mod("terrain")`, liefert `null`, wenn es fehlt |
| Handlungen | `Omg.actions.define(name, fn, {right, rate, check})`, `Omg.actions.request(name, args)` |
| Ereignisse | `Omg.events.define(name, schema)`, `.on(name, fn)`, `.send(name, daten)` |
| Einstellungen | `Omg.config.define(key, standard, {min, max, group, label})`; erscheint von selbst im Menü |
| Texte | `OmgLoc.t(key, args)`, `OmgLoc.bind(knoten, eigenschaft, key, args)` |
| Erscheinung | `Omg.look.color(key)`, `.value(key)`, `.weights`, Signal `changed` |
| Werkzeuge | `Omg.tools.add_command(name, hilfe, fn, verändert_welt)`, `add_panel(id, titel, gruppe, fn)` |
| Sicht | `Omg.mod("discovery").knows(ort)`, `.reveal(ort, radius)`; Ereignisse `discovered`, `scout_sent`, `scout_back` |
| Funde | `Omg.mod("finds").list`, `.uses(nummer)`, `.danger(punkt)`, `.gang` (Zug der Wegelagerer); Ereignis `gang_near`; Handlung `find_use`; Ereignisse `found`, `find_used`; neue Funde in `finds.json` |
| Kreatur tragen | Handlungen `creature_lift` und `creature_drop`; `Omg.mod("life").lift.of(spieler)` |
| Bewegungen der Bewohner | `OmgCrowd.WISHES`: Platz, Name in `clips.json`, Ersatz; Last im Shader `load` (0 leer, 1 Nahrung, 2 Holz, 3 Stein) |
| Wunder | Ereignisse `miracle`, `combo {kind, pos, radius}`; `Omg.mod("miracles").cast(art, ort, umsonst, gott, stärke)` |
| Verkehr | Ereignisse `moved`, `caravan`, `traded`; Weg zwischen zwei Orten mit `Omg.mod("settlement").people.route(ax, az, bx, bz)`, er führt über Brücken; für Wild `trail` mit denselben Angaben, es meidet Wasser und watet nur, wenn es keinen trockenen Weg gibt. Standhöhe samt Stufen und Planken: `people.height(x, z)`. Jeder Bau der Art `bridge` meldet sich selbst als Weg an, solange alle Planken liegen |
| Zufall | `OmgRng.new(startwert)`; in der Simulation nie `randf()` |
| Tafeln | `hud/ornament.gd`: `skin()` als Theme, `inlay(tafel)`; Stile `Card`, `Bubble`, `Goal`, `Sheet`; freie Bänder mit `OmgBand.make(…)` und `OmgBand.strip(…)` |
| Göttersaal | `Omg.mod("book").open(station)`, `.close()`, `.is_shown()`; Stationen in `PAGES` (`book.gd`) und `STAND` (`hall.gd`); Bauteile aus `models/hall` über `_part(name, …)` |
| Schließen mit Esc | `dismiss() -> bool` im Modul: oberstes Fenster schließen; erst wenn keines offen ist, kommt die Pause |
| Spielstände | `Omg.saves.save(platz)`, `.load_slot(platz)`, `.snapshot()`, `.restore(stand)` |

## Regeln für netzfähige Module

1. Alles, was ein Spieler auslöst, läuft über `Omg.actions.request`. `check(args, who)` prüft und begrenzt fremde Angaben.
2. Der Zustand in `save_state()` muss vollständig und exakt sein: Kommazahlen nicht runden, Zufallszustand (`_rng.state`) mitspeichern, Reihenfolgen erhalten.
3. `load_state()` darf nur Unterschiede anwenden und muss sich beliebig oft wiederholen lassen.
4. Verweise als Nummern speichern, nie als Objekte. Körper findet `Omg.mod("things").by_id(id)`.
5. Ergebnisse dürfen nicht von Kamera, Bild oder Rechnerzeit abhängen.
6. Was nur im Netz abgeglichen wird, gehört in `sync_state()` und `sync_apply()`; große Zustände brauchen ein schnelles `sync_hash()`.

7. Die Lage loser Dinge rechnet die Physik auf jedem Rechner ein wenig anders. Entscheidungen lesen deshalb `thing.spot`, die vereinbarte Ruhelage; sie ist `INF`, solange das Ding fliegt, rollt oder gehalten wird. `global_position` ist nur für Bild, Ton und Anzeige.

Der Test `repeat` deckt Verstöße auf und nennt die erste abweichende Stelle. Im Netztest zeigt `ARGS="netdebug=1" sh tools/netztest.sh` je Abweichung Modul und Wert.

## Wichtige Modulschnittstellen

| Modul | Auswahl |
|---|---|
| terrain | `height`, `normal`, `water`, `place(ort)`, `sculpt`, `flatten`, `paint` |
| flora | `around(ort, radius, eigenschaft)`, `plant`, `uproot`, `ignite`, `bless` |
| things | `make(art, daten, lage, schwung)`, Signale `hit`, `settled`, `splash` |
| structures | `raise(art, ort, drehung)`, `strike`, `tear`, `ignite`, `restyle`, `whole`, `accuse(ort, umkreis, schuld)` (was hier gleich bricht, war der Gott), `fallen(haus)`, `put_back(haus, teil)`; Zierrat ohne Spielwirkung in `trim.gd` |
| settlement | `person(id)`, `lift`, `put`, `give`, `deed(tat, ort, …)`, `people` (nativ) |
| life | `create`, `breed`, `orders.give`, `leash` (Handlungen `leash`, `leash_tie`, `leash_off`), `praise`, `explain(id)`, `refit(kreatur)` nach einer Altersänderung |
| camera | `jump`, `fly`, `solids`: Körper, in die die Kamera nie eintaucht, als `Callable() -> [[Ort, Radius], …]` |
| miracles | `cast(art, ort)`, `power`, `make(platz, wunder)`, `blocks` (Bausteine), `element(art)`; Wunder in `miracles.json`, Verbindungen in `pairs.json` |
| alignment | `judge(tat)`, `lean()` |
| advisors | `remark(thema)`; Zeilen in `lines.json`, Texte `advisors.say.<thema>.<n>` |
| faith | `push(dorf, gott, menge)`, Eindruck je Tat in `faith.json`, Ereignisse beim Wechsel eines Dorfs |
| quests | Aufgaben, Bedingungen und Belohnungen in `quests.json`, `mark(id)` für den Wegweiser |
| plans | `cost(bau)`, `fault(bau, ort, drehung)` nennt den Hinderungsgrund, `place`, `arm` |
| land | `shape(werkzeug, von, nach, radius, stärke, neu, spieler)`, `quote(ort)`, `undo(spieler)` |
| worlds | `params(wahl)`, `to_code`, `from_code`, `set_rule(regel, wert)`; Katalog in `settings.json`, Voreinstellungen in `presets.json` |
| works | `define(art, angaben)`, `missing(art, dorf)`, `has(dorf, art)`, `uses(id)`, `use(id, wie)`, `boost(ort)` |
| wild | Rudel, Jagd, Wölfe am Dorf, Tiere in der Hand, siehe [Wildtiere](#wildtiere) |
| finds | Funde in `finds.json`, `gang` für Zug und Kampf der Wegelagerer, Ereignisse `find_used` und `gang_fight` |
| tales | `begin(name, {who, after})`, `choices(name)`, `pick(name, schritt, antwort)`; Ereignisse `tale`, `tale_told` |
| campaign | sechs Kapitel in `chapters.json`, `params(kapitel)`, `is_open(kapitel)`, Signal `passed`; Ereignis `chapter_done` |
| chronicle | `note(art, werte, ort, dorf, tier)`, `book(tier, nur_sagen)`, `truth(e)`, `told(e)`, `holidays(dorf)`; Ereignisse `chronicle`, `saga`, `holiday`; Regeln in `chronicle.json` |
| customs | `ways(dorf, "dishes"/"signs"/"feasts")`, `mood(dorf)`, `dread(dorf)`, `begin(dorf, fest)`, `describe(dorf)`; Ereignisse `custom`, `omen`, `custom_learned`; Regeln je Volk in `settlement/folks.json` |
| mishaps | `now` (laufender Vorfall), `mood(dorf)`, `nickname(person)`, `tell(args)`, `show_now()`, `force(irrtum, tat, dorf, ding)`; Ereignis `mishap` mit `step` `start`, `true`, `clear` oder `taken`; Bausteine in `mishaps.json` |
| mending | `mend(haus)` beginnt oder hält an, `cost(haus)`, `aimed(ziel)` (gemeintes Haus unter der Hand), `about(haus)`, `snap(ding)`; Aktion `mend`, Ereignis `mended` mit `own` und `whole`; Preise in `prices.json` |
| year | `frost`, `famine` je Dorf, `outlook()`; Ereignisse `season_changed`, `hardship` |
| alerts | fragt `alerts() -> Array` jedes Moduls ab: `{id, pos, sign, tone, text, args, level, open}`; `view()`, `open(id)`, `jump()` |
| touch | `held(spieler)`, `take`, `nearest` |
| net | `host(port, passwort)`, `join(adresse, port, passwort, name)`, Signale `joined`, `refused`, `lost` |

## Eigene Stätte in fünf Zeilen

```
"teahouse": {"group": "life", "form": "house", "w": 4, "d": 3, "work": 30, "style": "timber", "role": "square", "cap": 8,
             "needs": {"people": 40, "has": ["well"]}, "gifts": {"social": 0.1, "cheer": 0.03}}
```

Der Eintrag gehört in `works.json` oder an `Omg.mod("works").define(...)`, dazu die Texte `structures.kind.teahouse` und `works.about.teahouse`. Bauleiste, Vorschaubild, Bedarf, Bauablauf, Besuch durch Bewohner und Zuschläge folgen daraus von selbst.

## Ausbaustufen eines Bauwerks

```
"den": {"group": "beast", "form": "court", "w": 4, "d": 4, "work": 30, "does": "den",
        "stages": [{"work": 26, "needs": {"people": 35}, "brings": ["visit"], "gifts": {"social": 0.04}},
                   {"work": 58, "needs": {"people": 70}, "guard": 0.12}]}
```

- `stages` in `works.json` nennt Aufwand, Bedarf und Wirkung der Stufen 2 und 3: `brings` (Fähigkeiten), `gifts` (Zuschläge), dazu wahlweise `role`, `cap`, `yard`, `staff`, `guard`. `since` sagt, ab welcher Stufe das alte `does` gilt.
- `works/stages.json` nennt die Teile je Stufe: `{"den": {"2": [["lantern", x, y, z, winkel], …]}}`, vom Mittelpunkt aus in Metern. Ein Teil `a|b|c` steht für neutral, gütig, schrecklich; ein Teil `@name` ist ein Stück aus dem Baukasten im Stil des Hauses. Fehlt die Angabe mit `|`, sucht das Spiel selbst nach `<teil>_light` und `<teil>_dark`.
- `Omg.mod("structures").grade(id)` nennt die Stufe, die gerade wirkt. Ist die Hälfte einer Stufe zerstört, ruht sie, die darunter wirkt weiter. `works.stages.offers(art, stufe)` nennt ihre Fähigkeiten, `works.grade(fähigkeit, ort, umkreis)` die beste Stufe in der Nähe.
- Ausbau bestellen: Handlung `work_grow {id}`. Werkzeug: `stage 3 den`. Texte: `works.stage.<art>.<stufe>`.
- Wettkämpfe (`works/contest.gd`): Disziplinen `pull`, `race`, `charm`; Ereignis `contest {id, who, game, won, grand, pos}`.

## Eintrag in die Chronik ohne Code

```
"raid_won": {"on": "raid_over", "if": {"beaten": true}, "town": "target", "weight": 4, "tone": 1, "sign": "sword", "theme": "good"}
```

Der Eintrag gehört in `modules/chronicle/chronicle.json`, dazu die Texte `chronicle.<art>.title` und `.true` (was geschah), ab Gewicht 4 auch `.told.1` bis `.told.3` (was man erzählt) und `.day` (Name des Festtags). Der Test `chronicle` prüft sie alle.

- `on` und `if`: Ereignis und Bedingung; ein Feld mit Liste passt auf jeden Wert darin, `seen` und `count` sind Mindestwerte. `during: ["year", "famine"]` verlangt, dass das Dorf dort gerade eingetragen ist.
- Ort: `town` (Feld mit der Dorfnummer oder `"pos"`), `building`, `person`, `home` (eigenes Hauptdorf), `any` (auch fremde Dörfer), `pet` (Feld mit der Kreatur), `private` (nur im Lebenslauf der Kreatur).
- `args`: Werte für den Text. `{feld}` übernimmt ein Feld, `@schlüssel.{feld}` wird erst beim Lesen übersetzt, `town:feld`, `person:feld` `beast:feld` und `building:feld` liefern Namen. `{town}`, `{folk}`, `{name}` und `{count}` gibt es immer. Ganze Zahlen wachsen beim Weitererzählen.
- Wiederholung: `merge` (Tage, in denen Gleiches nur gezählt wird), `once`, `first` (nur das erste Mal je Wert), `add` (Feld, das sich summiert).
- `by`: Name eines Moduls, das den Eintrag selbst formuliert. Es liefert mit `tell(args)` die Werte `title` und `story`, mit `known(args)` die Auskunft, ob es einen alten Eintrag noch versteht; sonst entfällt er beim Laden.
- `theme` wählt das Denkmal: `good`, `dark`, `beast`. Weltregel `holidays` schaltet Feiertage ab.

## Kapitel der Kampagne

Ein Kapitel in `campaign/chapters.json` besteht aus `world` (wie bei „Neue Welt“), `with` (Startwerte wie `people`, `others`, `day`, `hour`), `prologue` (Kamerafahrten: `for`, `at`, `far`, `turn`, `tilt`, `say`, `tell`) und `tasks` (Aufbau wie in `quests.json`; ein bloßer Name übernimmt die Aufgabe aus den freien Welten). `brake: [jahreszeit, aufgabe]` hält das Jahr an, bis die Aufgabe erfüllt ist. Der Fortschritt liegt in `campaign.dat` neben den Spielständen, Gesinnung und Kreatur ziehen von Kapitel zu Kapitel mit. `chapter wolves` in der Konsole trägt ein Kapitel als bestanden ein, `chapter:wolves` im Fotowerkzeug beginnt es.

## Eigenes Wunder ohne Code

```
"blessing": {"cost": 60, "radius": 18, "tint": "#ff9ad0", "deed": ["wonder", 0.7, 0.8, 0.9],
             "effects": [{"do": "mend", "power": 0.6}, {"do": "plant", "what": "blossom", "n": 8}]}
```

Der Eintrag gehört in `miracles.json`, dazu die Texte `miracles.kind.blessing` und `miracles.info.blessing`. Im Spiel geht es ohne Datei: Die Wunderwerkstatt öffnet sich über das Plus neben den Wundern, sobald eine Akademie steht, und jederzeit im Werkzeugfenster (F10). Ein fertiges Wunder lässt sich als Code `OMGW1-…` weitergeben; fremde Codes werden vor dem Einbau auf erlaubte Werte begrenzt.

Bausteine: `heal`, `bless`, `rain`, `douse`, `plant`, `stock`, `mend`, `cheer`, `belief`, `calm`, `warm`, `grove`, `strike`, `ignite`, `blast`, `storm`. Ein Modul meldet weitere an mit `Omg.mod("miracles").blocks.define(name, angaben, funktion)`; Aufbau der Angaben wie in `blocks.json`, dazu der Text `miracles.block.<name>`. Die Werkstatt zeigt ihn dann von selbst.

## Eigene Begebenheit ohne Code

```
"lost_ring": {"sign": "leaf", "needs": {"people": 20}, "cast": {"who": "adult", "place": "who"},
              "steps": {"start": {"help": {"power": -10, "love": 0.05, "next": "thanks", "in": 90}, "laugh": {"love": -0.03}},
                        "thanks": {"accept": {"food": 20}, "wave": {"belief": 0.02}}}}
```

Der Eintrag gehört in `modules/tales/tales.json`, dazu die Texte `tales.<name>.title`, `.good` und `.bad` (Meinung der Berater), `.<schritt>`, `.<schritt>.<antwort>` und `.<schritt>.<antwort>.end`. Platzhalter: `{name}`, `{g}`, `{beast}`, `{town}`. Die letzte Antwort gilt, wenn niemand entscheidet, sie sollte also nichts kosten.

- Bedingungen `needs`: `people`, `food`, `stone`, `food_below`, `day`, `temple`, `miracles`, `creature`, `night`.
- Auslöser `on` statt Zufall: `{"find": "wreck", "use": "rescue", "after": 150}`; `cast.who` ist dann `given`.
- Wirkungen: `food`, `wood`, `stone`, `power`, `love`, `belief`, `push`, `deed`, `harm`, `heal`, `brave`, `join`, `leave`, `away`, `weather`, `fire`, `trees`, `calm_raids`, `bond`, `might`; dazu `beast` (nur mit Kreatur wählbar), `tone`, `next` und `in` (Sekunden).
- Bild, falls vorhanden: `assets/ui/tales/<name>.png`, 1024 × 384. Probe im Werkzeugfenster: `tale lost_ring`. Der Test `tales` spielt jede Antwort durch.

## Eigener Vorfall ohne Code

Ein Vorfall besteht aus Tat, Ding, Zeuge und Irrtum. Jeder neue Baustein verbindet sich mit allen vorhandenen, die passen.

```
"deeds":  {"sneeze": {"who": {"age": [16, 200]}, "trace": ["noise", "inside"], "thing": ["hollow"], "pose": 13}}
"twists": {"oracle": {"sign": "star", "trace": ["there", "words", "noise"], "witness": ["pious", "curious"], "crowd": 10,
                      "true": {"belief": 0.05, "mood": 0.04}, "clear": {}}}
```

Der Eintrag gehört in `modules/mishaps/mishaps.json`, dazu die Texte `mishaps.deed.<tat>`, `mishaps.twist.<irrtum>.title`, `.start` (was der Zeuge glaubt), `.true`, `.clear`, `.lore` (was das Dorf danach für wahr hält) und, mit `fame`, `.fame` (Beiname). Der Test `mishaps` meldet Bausteine, die zu nichts passen.

- **Tat:** `on` und `if` binden sie an ein Ereignis, `cast` nennt die Felder für die Beteiligten; ohne `on` gehört sie zum Alltag. `who` begrenzt Alter und Beruf, `when` die Lage (`dark`, `day`, `fog`, `snow`, `warm`, `dry`, `wind`, `rival`), `thing` die Merkmale des Dings, `trace` das, was davon zu sehen ist.
- **Irrtum:** mindestens eine `trace` muss zur Tat passen, `thing` und `not` prüfen das Ding, `witness` die Art des Zeugen. `form` ist `ring`, `line` (Schlange) oder `round` (alle laufen im Kreis).
- **Wirkungen** für `true` und `clear`: `food`, `wood`, `stone`, `goods`, `power`, `love`, `belief`, `mood`, `push`, `heal`, `brave`, `weather`, `marry`.
- **Ding:** `model`, `size`, `turn` (Grad, um Flaches aufzustellen), `mass`, `tags`.
- Probe in der Konsole: `mishap oracle sneeze`, dann `mishap true`, `clear` oder `taken`. Ein `-` steht für „egal“. Fotowerkzeug: `mishap:oracle sneeze:20`.

## Eigener Hinweis in der Welt

```
func alerts() -> Array:
	return [{"id": "well:3", "pos": ort, "sign": "well", "tone": "bad", "level": 2, "text": "mymod.dry", "args": {"town": name}}] if trocken else []
```

Mehr braucht es nicht: Zeichen, Randpfeil, Lichtsäule, Kartenpunkt und Taste N folgen daraus. `level` 0 zeigt sich nur vor Ort, 1 ist wissenswert, 2 dringend und läutet, 3 passiert jetzt. Mit `open` öffnet ein Klick etwas Eigenes, statt hinzufliegen. Die Funktion darf nichts verändern.

## Jahreszeiten

`Omg.mod("sky")` kennt `season` (0 Frühling bis 3 Winter, fließend), `quarter()`, `until_next()` und `along(punkte)`. Eine eigene Folge ist eine Liste aus acht Werten ab Frühlingsmitte; der dritte gilt im Sommer und in Welten ohne Jahreszeiten:

```
const EGGS := [1.5, 1.2, 1.0, 0.8, 0.5, 0.2, 0.0, 0.6]
var eggs := sky.along(EGGS)
```

Zum Ausprobieren hält der Befehl `season 3` den Winter fest, `season` lässt ihn wieder laufen. Im Netzspiel ist er gesperrt.

## Wildtiere

`Omg.mod("wild")` hält Rudel (`herds`) und Tiere (`beasts`), was ein Rudel vorhat, entscheidet `herds.gd`. Ein Tier hat keine laufende Position, sondern eine Strecke; `pos(tier)` rechnet sie für jeden Zeitpunkt aus.

| Aufruf | Wirkung |
|---|---|
| `settle(art, punkt, zahl)` | neues Rudel, Art `deer` oder `wolf` |
| `game(punkt, umkreis)`, `wolves(punkt, umkreis, nur_angreifer)` | nächstes Wild, nächstes Wolfsrudel, 0 wenn keines da ist |
| `place(tier)`, `pack_at(rudel)` | Ort in der Welt, `Vector3.INF` wenn es fort ist |
| `pounce(tier, können, von, kreatur)` | eine Kreatur springt zu, wahr bei Erfolg |
| `lift(tier)`, `put(ding)` | in die Hand nehmen, lebend zurücksetzen |
| `hurt(punkt, umkreis, schaden)`, `acts.startle(punkt, umkreis)` | verletzen, nur erschrecken |

Ein gegriffenes oder erlegtes Tier ist ein loser Körper der Art `beast`. Ereignisse: `howl`, `kill` (`by`: `wolf`, `creature`, `hunter`, `hand`, `wrath`, `town`; `who`: Nummer der Kreatur, sonst 0), `wolves_near`, `wolves_over`. Regeln: `wildlife` (0 bis 2) und `wolves`. Zum Ausprobieren: Befehl `wild deer 6`, `wild wolf`, `wild raid` oder die Knöpfe im Entwicklerfenster unter Welt.

**Jagdhütte:** `Omg.mod("wild").hunters` führt je Hütte eine Gruppe (`bands`) mit den Zuständen `idle`, `snare`, `stalk` und `fetch`. `about(nummer)` liefert die Angaben für die Infokarte, `law(nummer, schonen)` das Jagdgesetz, `warm(dorf)` die Wirkung der Felle von 0 bis 1. Im Spiel stellt man das Gesetz mit der Handlung `work_use` um (`hunt_all`, `hunt_spare`). Ereignis `spear` bei jedem Wurf, `kill` mit `by`: `hunter`. Zum Ausprobieren: Befehl `wild hunt`.

Klänge lädt das Spiel aus `assets/sfx` als OGG oder WAV; fehlt einer, bleibt es still. Erwartet werden `wolfruf`, `wolfknurr`, `wolfjaul`, `rehschreck` und `hufe`.

## Kreaturenarten

`life/species.json` beschreibt jede Art: `name` (Vorgabe für das Namensfeld), `puppet` (Skript der Darstellung, erbt von `OmgPuppet`), `bulk` (drei Kugeln für Hinterleib, Brust und Kopf: x, y, z, Radius je Meter Körpermaß), `hull` (Kapsel: Radius, Länge, Höhe, Versatz), `genes` (Verschiebung der Mittelwerte) `likes` (Zuschlag je Handlung) und `names` (zwei Listen: weibliche und männliche Namen für Junge; sind alle vergeben, folgen römische Zahlen).

- Die Art steht im Erbgut: `creature.genome.kind`, `OmgGenome.wild(rng, "ringel")`. Erbgut ohne Angabe ist `brumm`, unbekannte Arten werden abgelehnt.
- Beim Weltstart zählt `Omg.world.creature_kind`. `shell.choose(params)` zeigt vorher die Auswahlbühne.
- Texte: `life.species.<art>` in beiden Sprachen, dazu `shell.choice.<art>`, wenn sie zur Wahl steht.
- Trefferflächen prüfen: `sh tools/bild.sh ablauf <name> plan="play:ringel,face:4"` schickt aus acht Richtungen Strahlen auf Kopf, Brust und Hüfte.

## Aufstieg und Gesinnung

Das Modul `ascent` macht aus Gläubigen Macht. Es gilt nur in Welten mit `Omg.world.awaken`; ältere Spielstände und die Voreinstellung „Sandbox“ haben es nicht, dort sind alle Wunder wach.

- `ascent.json` beschreibt die Ränge: `folk` (nötige Gläubige), `limit` (Fassungsvermögen), dazu `wakes` (Wunder, die erwachen, auch `weather`), `reach`, `thrift` oder `gain` als Faktor. Texte: `ascent.rank.<n>`, `ascent.gives.<n>`, `ascent.goal.<n>`, `ascent.rise.<n>.1` und `.2`.
- Lesen: `rank`, `folk`, `needs(wunder)` (0 heißt wach), `limit(sonst)`, `factor(was)`, `gives(rang)`. Ein erreichter Rang geht nie verloren. Ereignis: `ascended {rank}`. Konsole: `rank <n>`.
- `miracles.flow()` ist die Kraft je Sekunde aus dem Alltag, `miracles.asleep(wunder)` die Frage nach dem Erwachen. Kraft gibt man über `miracles.add_power(menge)`, nie direkt.
- **Folgen der Gesinnung** stehen in `effects` in `alignment/deeds.json`, je ein Faktor für ganz gut und ganz böse. `alignment.side()` liefert −1 bis 1, `alignment.factor(was)` den jetzigen Faktor. Neue Folge: Eintrag in `effects`, Aufruf von `factor`, Zeile in `ascent/path.gd`.
- `alignment.envision(wert, sekunden)` zeigt die Welt himmlisch (1) oder höllisch (−1), ohne etwas zu verändern; `wake_up()` beendet das.
- **Startsequenz:** `shell.play({…, "arrival": true})` spielt `ascent/arrival.gd`. Jedes Bild ist eine Funktion in `_scenes`. Währenddessen ruhen die Aufgaben, und die Berater sagen nur, was mit `tell(…, true)` kommt. `advisors.resume()` startet danach oder nach dem Laden, was noch aussteht.
- Zu Fuß zuziehende Familien meldet `pilgrims {town, count, pos}` aus `journeys`.
- Bilder: `plan="arrive:seed=7,scene:6:4,shot"` springt zu einem Bild der Startsequenz, `path` öffnet „Dein Weg“.

## Völker

`settlement/folks.json` beschreibt jedes Volk: `id` (fest, steckt in der Familiennummer), `style`, `rough` und `temple` (Baustile aus `STYLES` in `structures.gd` für Häuser, einfache Bauten und Tempel), je 32 Namen in `m`, `f` und `family`, `likes` (Faktor je Tat auf den Glauben), `feel` (Wertung je Tat statt der üblichen) und Eigenheiten wie `owl`.

- `town.folk` nennt das Volk eines Dorfs, `OmgFolks.of(town)` seine Beschreibung. Wer sein Dorf wechselt, behält seine Herkunft: `OmgFolks.of_family(familie)`.
- `Omg.world.folk` ist das gewählte Volk des Spielers, das erste freie Dorf bekommt das andere. Grollmars Dorf bleibt beim Talvolk.
- Ein neuer Baustil braucht alle Teile von `timber_*` mit denselben Maßen und Nullpunkten und einen Eintrag in `STYLES`.
- Tracht: Der Personenpuffer trägt für das zweite Volk ein Merkmal, `crowd.gd` wählt danach die Kleidung.

## Verhandeln

`faith.parley` (`faith/parley.gd`) führt die Gespräche mit dem Rivalen. Der Stand liegt in `faith.foe.deal` und damit im Spielstand.

- Handlung `parley {what}` mit `gift`, `truce`, `tribute`, `bet`, `mock`, dazu `yes` und `no` auf eine Frage von ihm. `parley.fault(what)` nennt den Grund, warum etwas nicht geht, als Textschlüssel.
- Lesen: `peace()` (Takte Waffenruhe), `lead()` (−1 bis 1, wer stärker ist), `mood()` (`friendly`, `calm`, `tense`, `furious`), `deal().ask`, `deal().bet`, `deal().respect`.
- Sätze stehen unter `faith.say.<anlass>.<nummer>`, ihre Zahl in `says` in `faith.json`. Die Miene dazu wählt `mood_of` in `hud.gd`.
- Taten: `treaty`, `mercy`, `threat`, `oathbreak`.

## Wetter

- `sky.weather` ist die Lage (`clear`, `cloudy`, `fog`, `rain`, `storm`), `cloud`, `rain`, `storm`, `wind` und `fog` sind die fließenden Stärken von 0 bis 1. Regen fällt im Winter als Schnee.
- Der Spieler ruft Wetter über die Handlung `weather {kind}`; ein leerer Name gibt es der Natur zurück. Preis, Gefühl und Ehrfurcht stehen in `WEATHER` in `miracles.gd`, die Dauer in `HOLD`. `sky.called` nennt gerufenes Wetter, `sky.held()` die Restzeit.
- Folgen: Regen lässt Felder reifen und löscht, Nebel hält Wölfe und Überfälle fern, ein gerufenes Gewitter schlägt siebenmal rund um das Dorf ein. Taten heißen `weather_<art>`.

## Körper der Kreatur

`OmgPhysique` in `life/physique.gd` führt zwei Werte an jeder Kreatur: `fat` von -1 (dürr) bis 1 (kugelrund) und `might` von 0 bis 1 (Muskeln).

- **Rund** wird sie durch Mahlzeiten über den Hunger hinaus (`meal`), **dürr** durch leeren Bauch (`tick`), **muskulös** durch Übung (`train`). Welche Handlung wie viel übt, steht in `EFFORT`.
- **Folgen:** `pace` (Tempo), `weight` (Kraft in `heft()`), `chill` (Kälte), `word` (Wort für die Infokarte).
- **Bild:** `puppet.build(fat, might)` setzt die Formregler 8 bis 10. Übersicht: `R=1400x430 sh tools/bild.sh studio figur body=figur cols=1`.
- **Wahl des Spielers:** Handlung `creature_plan {id, plan}` mit `""`, `slim`, `round` oder `strong`. Der Plan verschiebt nur Neigungen, siehe `OmgDiet.guide`. Der Auftrag `heave` lässt sie einen Baum oder Felsen stemmen.
- Das Ereignis `creature_body` meldet `fat`, `thin` oder `strong`, sobald eine Schwelle fällt.

## Wesen der Kreatur

`life/soul.gd` gibt jedem Tier bei der Geburt ein eigenes Wesen, teils aus dem Erbgut, teils aus dem gespeicherten Zufall der Simulation: Leibspeise, Abscheu, Lieblingsspiel, Sammelstück, Lieblingsstunde, Ängste und fünf Eigenarten (`pride`, `jealous`, `mischief`, `shy`, `stubborn`). Der Zustand liegt als Wörterbuch in `creature.soul` und wird gespeichert.

- `soul.recall(tier, was, werte)` legt eine Erinnerung an (Text `life.past.<was>`), sie steht auch im Lebenslauf der Chronik. `soul.reveal(tier, was)` deckt eine Eigenheit auf, `soul.offend(tier, grund)` kränkt es, `soul.thought(tier)` liefert, was es denkt.
- Ereignisse: `creature_known`, `creature_memory`, `prank`.
- Eine Tat in `acts.json` darf `show` nennen: die Haltung der Puppe. Kennt die Puppe sie nicht, spielt die Grundbewegung.
- `wind` (Ausdauer) und `poise` (Geschick) wachsen durch Laufen, Tragen, Parcours und Kletterwand; siehe `physique.gd`.

## Lebenslauf und Familie

`life/kin.gd` (`OmgKin`, erreichbar als `Omg.mod("life").kin`) führt Alter, Erschöpfung, Abschied, Fürsorge und Partnerwahl.

- **Alter:** `creature.lived` zählt Tage, `OmgKin.years(tier)` Weltjahre, `span` die Lebensspanne aus dem Gen `longevity`, `stage` nennt `cub`, `young`, `prime` oder `elder`, `frail` geht im Alter von 0 bis 1. Die Puppe ergraut über `aged(0..1)`. `age` ist nur das Wachstum.
- **Weltregel `mortality`:** `OmgKin.rule()` liefert `ETERNAL`, `WEARY` oder `MORTAL`, Konsole `rule mortality 2`. Wunden immer über `kin.wound(tier, menge, grund)` zufügen, nie `health` selbst senken; `kin.soothe(tier, tage)` verkürzt die Erschöpfung.
- **Das eigene Tier:** `life.own()` statt `life.list.values()[0]`. Es kann `null` sein, wenn das Tier gegangen ist und das Ei noch liegt. Handlungen: `creature_chosen {id}`, `creature_name {id, name}`.
- **Verwandtschaft:** `parents`, `siblings`, `young`, `generation`, `related`, `heir`. Alles liest das Stammbuch `life.book`, das auch Verstorbene behält (`died`, `years`, `grave`).
- **Verhalten:** Eltern versorgen (`nurse`) und unterrichten (`coach`) Junge, geben Gelerntes und Gesinnung weiter, gute wie schlechte. Partner müssen sich gegenseitig mögen und bleiben sich treu.
- Ereignisse: `creature_stage`, `creature_paired`, `creature_spent`, `creature_recovered`, `creature_farewell`, `creature_died`, `generation`.
- Bilder: Der Fotoschritt `kin[:jahre[:spent]]` in `tools/ablauf.gd` stellt eine Familie über vier Generationen auf, `kin:end` lässt das eigene Tier gehen.

## Kost der Kreatur

`OmgDiet` in `life/diet.gd` entscheidet nach der Gesinnung: `side(moral)` nennt `good`, `mid` oder `bad`, `eats(kreatur, handlung)`, was in Frage kommt. Neue Nahrung ist eine Handlung in `acts.json` und eine Zeile dort.

- Futterstätten: Handlung `fare {id, fare}` mit `mixed`, `fruit`, `honey` oder `meat`, `auto` richtet sich nach dem Pflegeplan. `life.fare(id, kreatur)` liefert, was gerade im Trog liegt. Sättigung, Fettgehalt, Kraftfutter und Kosten stehen in `FARES`.
- Kühe und Schafe: `OmgLivestock` in `settlement/livestock.gd`. `spots(ort)` nennt die Plätze einer Weide, `here`, `nearest` und `take` fragen und holen ein Tier, nach anderthalb Tagen ist es nachgewachsen. Die Anzeige `fx/meadow.gd` richtet sich danach.

## Erfolgsmeldung

`Omg.mod("hud").triumph.proclaim(kopf, titel, zeile, dark)` zeigt eine feierliche Meldung in der Bildmitte. Sie erscheint von selbst nach erledigten Aufgaben, am Ende einer Begebenheit, nach Siegen über Wölfe, Räuber und Überfälle und wenn ein Dorf sich bekehrt. Mehrere stellen sich an, offene Fenster gehen vor. Konsole: `triumph good` oder `triumph bad`, abschaltbar mit `game/triumph`.

## Wege, Gassen und Treppen

Landstraßen kommen aus dem Weltgenerator und stehen in `terrain.info.paths`. Im Dorf ersetzt sie ein Gassennetz (`settlement/lanes.gd`): eine Hauptgasse über den Platz, davon abzweigende Gassen mit mindestens 16 m Abstand zwischen zwei Einmündungen, Bauplätze zu beiden Seiten. Sind die Plätze vergeben, legt das Dorf neue Gassen an.

- `settlement.all_ways()` liefert alle Wege als `[[Linie, halbe Breite], …]`.
- `settlement.way_under(ort, r)` sagt, ob ein Weg durch diesen Kreis führt. **Wer etwas baut, pflanzt oder abstellt, fragt das vorher ab.** Bauplätze des Spielers, Funde, Pflanzwunder und die Kreatur tun das bereits.
- Trampelpfade (`settlement/trails.gd`) entstehen aus Schritten. `settlement.trails.level(ort)` nennt 0 bis 3 (nichts, Pfad, Erdweg, Straße). Nativ: `traces(verblassen)`, `keep_traces`, `take_traces`, `trace(x, z, menge)`.
- Felsgruppen: `OmgOutcrops.plan` in `flora/outcrops.gd` legt sie aus dem Startwert fest, `flora.make_room()` entfernt Pflanzen, die mitten in einem Findling stünden, `flora.boulders()` nennt die großen Findlinge.
- Treppen (`settlement/stairs.gd`) entstehen von selbst ab 30 % Steigung und mindestens 0,9 m Höhe. Modelle: `decor/step.glb` und `decor/step_post.glb`, Nullpunkt an der Vorderkante oben, die Stufe reicht nach −Z. Auf sanfteren Aufgängen werden die Platten bis zur nächsten Vorderkante verlängert (`basis.z`), ragt der Boden darüber, steigen sie samt Nachbarn. Vor Tempelsockeln enden sie (`settlement.steppable`).
- Grundriss von oben, ohne Grafikkarte: `sh tools/godot.sh --headless res://tools/grundriss.tscn -- out=<datei.png> map=random seed=77 span=240 at=village`; `span=0` zeigt die ganze Insel, `paths=1` nennt die Steigungen, Treppen sind violett.

## Felder und Fischer

- `settlement.fields` ist die Liste aller Felder: `at`, `site`, `town`, `kind` (`wheat`, `cabbage`, `pumpkin`), `ripe` (0 bis 1) und `cut` (0 bis 1, wie weit ein reifes Feld abgeerntet ist).
- `settlement.crops` (`settlement/fields.gd`): `tend(ort, r, menge)` lässt wachsen oder frisst weg, `burn(ort, r)` vernichtet, `under(ort)` und `find(stätte)` suchen.
- `works.fishers` (`works/fishers.gd`): `spots(hafen)` nennt die Angelplätze mit Blickrichtung, `bite(hafen)` die Laune der Fische. Ein Bauwerk mit `"does": "fish"` und einem Steg (`decor_pier`) bekommt alles von selbst.
- Neuer Beruf: Nummer in `enum Job` am Ende ergänzen, `job_site`, `WORKERS`, Bedarf in `administrate` und den Fall in `WORK` eintragen, dazu `settlement.job.<nummer>` in beiden Sprachen. Alte Spielstände füllt `EarlierTown` auf.

## Modelle in der Ferne

`OmgLods.refine(netz, name)` ergänzt Zwischenstufen, ohne das Modell zu verändern. Für alles unter `models/build` und `models/decor` liegen sie fertig in `models/lods.res`; nach Änderungen dort `sh tools/stufen.sh` aufrufen. Fehlt ein Eintrag oder passt er nicht mehr, rechnet das Spiel beim ersten Auftritt nach (bis 50 ms je Netz).

## Fassungen der Landschaft

Welten entstehen aus Startwert, Einstellungen und Fassung. Jede Änderung am Ergebnis von `native/worldgen.cpp` braucht eine neue `GEN_VERSION` und eine Abzweigung `version >= n`, damit ältere Welten gleich bleiben. Der Test `worlds` vergleicht die Prüfsumme jeder Fassung.

## Regeln einer Welt

`Omg.rule("births", 1.0)` liest eine Regel. Neue Regeln kommen mit `"rule": true` in `worlds/settings.json`; sie erscheinen dann unter „Neue Welt“ (mit `"of": […]` als Auswahl benannter Stufen, gespeichert wird deren Nummer) und lassen sich in der Konsole mit `rule births 1.5` ändern. Ein Server startet mit `seed=…` oder `world=OMG1-…`.

## Entwicklerwerkzeuge

Taste **F10** im Spiel: Konsole, Ereignisse, Leistung, Module, Sprachen, Zeit und Bau, Bewohner, Kreatur mit Alter und Genomeditor, Gesinnung, Beratereditor, Wunderwerkstatt, Kreaturengebäude, Chronik. Befehle zeigt `help`. Als Gast in einer fremden Welt ist das Fenster gesperrt.

**Inhalte lesen:** `use_content("faith", func(d: Dictionary) -> void: data = d)` in `setup()` holt den Katalog `<modul>/faith` aus der Inhaltsschicht, als eigene Kopie. Ändert das Studio ihn, kommt die neue Fassung über denselben Empfänger. Außerhalb von Modulen: `Omg.content.copy("faith/faith")` (eigene Kopie) oder `read` (gemeinsame Fassung, nie verändern). Neue Kataloge brauchen eine Beschreibung in `content.json`, siehe [Vertrag V-03](atelier/vertraege.md). `sh tools/godot.sh --headless res://tools/inhalte.tscn -- atelier` setzt alle Dateien ins gemeinsame Format.

**Studio:** Module in `game/atelier/<name>/` laden nur mit dem Startparameter `atelier`, ihre Tests mit `sh tools/atelier_test.sh`. `without=hud,shell` lässt einzelne Module für einen Start weg. Konzept in [Kapitel 21](21-atelier.md), Schnittstellen in den [Verträgen](atelier/vertraege.md).

## Eigener Server

`server.cmd port=27420 pass=geheim people=200`. Der Server lädt seine Welt wieder, sichert alle fünf Minuten und versteht im Fenster `save`, `stop`, `net`, `kick <nummer>` und alle Werkzeugbefehle. Nötig ist ein offener UDP-Port. Die Übertragung ist nicht verschlüsselt; das Passwort geht nur als gesalzene Prüfsumme über die Leitung.

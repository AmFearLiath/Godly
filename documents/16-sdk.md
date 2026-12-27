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
| Zufall | `OmgRng.new(startwert)`; in der Simulation nie `randf()` |
| Spielstände | `Omg.saves.save(platz)`, `.load_slot(platz)`, `.snapshot()`, `.restore(stand)` |

## Regeln für netzfähige Module

1. Alles, was ein Spieler auslöst, läuft über `Omg.actions.request`. `check(args, who)` prüft und begrenzt fremde Angaben.
2. Der Zustand in `save_state()` muss vollständig und exakt sein: Kommazahlen nicht runden, Zufallszustand (`_rng.state`) mitspeichern, Reihenfolgen erhalten.
3. `load_state()` darf nur Unterschiede anwenden und muss sich beliebig oft wiederholen lassen.
4. Verweise als Nummern speichern, nie als Objekte. Körper findet `Omg.mod("things").by_id(id)`.
5. Ergebnisse dürfen nicht von Kamera, Bild oder Rechnerzeit abhängen.
6. Was nur im Netz abgeglichen wird, gehört in `sync_state()` und `sync_apply()`; große Zustände brauchen ein schnelles `sync_hash()`.

Der Test `repeat` deckt Verstöße auf und nennt die erste abweichende Stelle.

## Wichtige Modulschnittstellen

| Modul | Auswahl |
|---|---|
| terrain | `height`, `normal`, `water`, `place(ort)`, `sculpt`, `flatten`, `paint` |
| flora | `around(ort, radius, eigenschaft)`, `plant`, `uproot`, `ignite`, `bless` |
| things | `make(art, daten, lage, schwung)`, Signale `hit`, `settled`, `splash` |
| structures | `raise(art, ort, drehung)`, `strike`, `tear`, `ignite`, `restyle`, `whole`; Zierrat ohne Spielwirkung in `trim.gd` |
| settlement | `person(id)`, `lift`, `put`, `give`, `deed(tat, ort, …)`, `people` (nativ) |
| life | `create`, `breed`, `praise`, `explain(id)`, `refit(kreatur)` nach einer Altersänderung |
| camera | `jump`, `fly`, `solids`: Körper, in die die Kamera nie eintaucht, als `Callable() -> [[Ort, Radius], …]` |
| miracles | `cast(art, ort)`, `power`; neue Wunder in `miracles.json` und `_strike` |
| alignment | `judge(tat)`, `lean()` |
| advisors | `remark(thema)`; Zeilen in `lines.json`, Texte `advisors.say.<thema>.<n>` |
| touch | `held(spieler)`, `take`, `nearest` |
| net | `host(port, passwort)`, `join(adresse, port, passwort, name)`, Signale `joined`, `refused`, `lost` |

## Entwicklerwerkzeuge

Taste **F10** im Spiel: Konsole, Ereignisse, Leistung, Module, Sprachen, Zeit und Bau, Bewohner, Kreatur mit Alter und Genomeditor, Gesinnung, Beratereditor. Befehle zeigt `help`. Als Gast in einer fremden Welt ist das Fenster gesperrt.

## Eigener Server

`server.cmd port=27420 pass=geheim people=200`. Der Server lädt seine Welt wieder, sichert alle fünf Minuten und versteht im Fenster `save`, `stop`, `net`, `kick <nummer>` und alle Werkzeugbefehle. Nötig ist ein offener UDP-Port. Die Übertragung ist nicht verschlüsselt; das Passwort geht nur als gesalzene Prüfsumme über die Leitung.

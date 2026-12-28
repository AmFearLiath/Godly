# Auftrag an Astra, Runde 7: Göttliche Tafeln, der Körper der Kreatur und Ringelschweif

Stand 28. Dezember 2026. Runde 6 ist übernommen und liegt auf `origin/entwicklung`: Eis, Spuren, Speerwurf, Kitz, Kinderspiele und die 16 Zeichen der Werkstatt. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/goettliche-tafeln`. Die Reihenfolge entspricht den Wünschen des Gründers. Lieber 1 bis 3 ganz fertig als alles halb.

**Entschieden:** Die zweite Kreaturenart wird **C · Ringelschweif**.

**Neu seit dem 28. Dezember, morgens:** der [Nachtrag](#nachtrag-weiter-nach-punkt-5) mit den Punkten 6 bis 11. Wer 1 bis 5 fertig hat, macht dort auf demselben Zweig weiter.

## 1 · Die Anzeige im Spiel wird göttlich

Wunsch des Gründers: *Die Ingame-UI muss noch göttlicher sein, keine Holzoptik in den Tafeln.*

- **Weg damit:** die Maserung aus `shaders/patina.gdshader` (`grainy`, bei neutraler Gesinnung am stärksten) und der Pergamentton `vellum` als Grundfläche. Auch keine Bretter, Nägel oder Lederriemen.
- **Neutral:** heller Alabaster oder Mondstein mit feinen Adern, schmale Goldfassung, ein Hauch Licht hinter der Kante.
- **Gut:** durchscheinendes Glas über Wolkenlicht, Goldfiligran, Sternenstaub in den Ecken, ein langsam wandernder Glanz.
- **Böse:** Obsidian mit Glutadern, geschwärztes Gold, Asche und Funken am Rand.
- **Dynamisch:** Der Übergang folgt `omg_divine` und `omg_infernal` stufenlos. Taten lassen die Fassung kurz aufleuchten, wie bisher über `deed`.
- **Überall gleich:** Ziel- und Auftragstafel, Infokarte am Zeiger, Wunderleiste, Beraterfenster, Meldungen, Stammbaumkarte, Handel, Werkstatt, Weltkarte, Entwicklertafel. Hauptmenü und Pause sollen dazu passen.
- **Lesbar bleiben:** Kontrast wie bisher mindestens 5,3 zu 1 (`readable`), auch mitten im Übergang, bei Schnee und bei Nacht. Größen und Trefferflächen bleiben. „Bewegung reduzieren“ hält alles still.

Dateien: `hud/patina.gd`, `hud/ornament.gd`, `hud/glyph.gd`, `shaders/patina.gdshader`, `framework/style.gd`, Farben in `Omg.look`.

## 2 · Majestätische Erfolgsmeldung

Neu im Spiel: `hud/triumph.gd`. Endet ein Auftrag, eine Geschichte oder ein Ereignis, erscheint in der Bildmitte eine Meldung und vergeht nach 4,2 Sekunden. Ablauf, Warteschlange und `proclaim()` bleiben, **alles unter „Bild“ gehört dir.**

- Wunsch: feierlich, groß und göttlich. Denkbar sind Strahlenkranz, Schwingen, aufziehende Wolken, ein Siegel, das sich schließt, und Goldstaub, der in die Welt rieselt.
- Eigene Fassung für düstere Siege (`dark`): Glut, Hörner, berstender Stein.
- Kleine Abstufung nach Anlass: Auftrag, Kapitel einer Geschichte, Sieg über Wölfe oder Räuber, bekehrtes Dorf.
- Zwei Klänge dafür, `triumph_good` und `triumph_bad`, höchstens vier Sekunden. Lieber keiner als ein künstlich klingender.
- **Ansehen:** Konsole mit F10, dann `triumph good` oder `triumph bad`.

## 3 · Dick, dürr, muskulös

Wunsch des Gründers: Die Kreatur passt sich an ihren Gott an. Wer sie vollstopft, bekommt eine dicke, wer sie hungern lässt, eine dürre, und wer sie viel mit Bäumen, Steinen und Gegenständen üben lässt, eine muskulöse. Die Regeln sind fertig (`life/physique.gd`), **die Figuren machst du.**

- **Schnittstelle:** Formregler 8 `fat`, 9 `thin` und 10 `brawn` in `art/kreatur.py`, Funktion `figure()`. Dort stehen meine einfachen Platzhalter. Reihenfolge und Nummern bitte behalten, der Inhalt ist frei. Körper, Fellsträhnen und Schatten übernehmen die Formen selbst.
- **Anwendung:** `life/puppet.gd`, Funktion `_figure()`. `fat` reicht von -1 (Haut und Knochen) bis 1 (kugelrund), `brawn` von 0 bis 1. Beides mischt sich, es gibt also auch Muskeln unter Speck.
- **Dick:** runder, schwerer Bauch, Doppelkinn, Pausbacken, dicke Schenkel. Der Bauch wippt beim Gehen, die Kreatur watschelt, plumpst beim Hinsetzen und schnauft nach dem Laufen.
- **Dürr:** Rippen, eingezogener Bauch, hervortretende Hüften und Schultern, hohle Wangen, stumpfes, lückiges Fell, hängender Kopf, müder Gang.
- **Muskulös:** breite Brust, starker Nacken, deutliche Oberarme und Schenkel, glänzendes Fell, stolzer Gang. Ab und zu spannt sie die Muskeln an und schaut, ob jemand hinsieht.
- Auf 60 m soll man die drei Formen am Umriss erkennen. Beim Gesunden darf sich nichts ändern.
- **Ansehen:** `R=1400x430 sh tools/bild.sh studio figur body=figur cols=1` zeigt gesund, dick, dürr und muskulös nebeneinander. Im Spiel gibt es Regler in der Entwicklertafel unter „Kreatur“.
- Körper neu bauen: `python art/kreatur.py`, danach der Import aus `CLAUDE.md` mit `only=kreatur,kreatur_fell`.

## 4 · Ringelschweif, die zweite Art

Vorlage ist dein [Entwurf C](art-c.jpg): goldenes Fell, weiße Mähne und Bart, langer geringelter Schwanz, zwei schwarze Hörner mit Goldschmuck, ledrige Greifhände, türkise Spirale auf der Schulter, blaue Augenmaske, freches Grinsen.

- **Dateien:** `assets/bodies/ringel.res` und `ringel_fell.res`, Quelle `art/ringel.py`.
- **Gleicher Vertrag wie bei Brumm:** die 26 Knochennamen, die Formregler 0 bis 10 in derselben Reihenfolge, Gelenkpunkte als `joint_pos`, dieselben Detailstufen. Zusätzliche Schwanzknochen `tail4` bis `tail7` und Finger sind willkommen, sie stehen am Ende der Liste.
- **Bewegung:** Knöchelgang auf vier Gliedern, im Stand aufrecht sitzend, der Schwanz als fünfte Hand. Bitte als eigene Klasse `life/puppet_ringel.gd`, die von `OmgPuppet` erbt. Tragen, Streicheln, Leine und alle Gesten der Handlungen müssen auch hier sitzen.
- **Alle elf Formregler**, also auch dick, dürr und muskulös.
- Auf 300 m unverwechselbar gegenüber Brumm.
- Auswahl beim Spielbeginn, Erbgut, Wesen, Spielstand und Netz baue ich, sobald das Modell steht. Bis dahin reicht eine Studioansicht.

## 5 · Kleinigkeiten

- **Treppen:** Steile Wege sind jetzt Treppen, siehe `settlement/stairs.gd`. Deine Modelle ersetzen die Platzhalter unter denselben Namen: `decor/step.glb`, eine ausgetretene Steinstufe von 3,0 m Breite, 0,55 m Tiefe und 0,22 m Höhe mit dem Nullpunkt in der Mitte der Vorderkante oben (sie reicht von dort nach hinten: in Blender +Y, im Spiel −Z), und `decor/step_post.glb`, ein niedriger Pfosten für den Rand.
- **Wege** in Dörfern und außerhalb werden schmaler und schlängeln sich. Ein schöner Rand aus Gras, Kieseln und Trittspuren im Bodenshader wäre passend.

# Nachtrag: weiter nach Punkt 5

Sortiert nach Wirkung im Spiel. Auch hier gilt: lieber drei Punkte ganz fertig als alle halb. Die Regeln zu 6 und 7 baue ich gleichzeitig, sie liegen bald auf `origin/entwicklung`.

## 6 · Felder, denen man beim Wachsen zusieht

Dein Weizen in `fx/homestead.gd` richtet sich bisher nur nach dem Kalender. Künftig hat jedes Feld einen eigenen Zustand: Arbeit und Regen lassen es wachsen, Feuer vernichtet es, die Ernte leert es.

- **Schnittstelle:** jeder Eintrag in `settlement.fields` bekommt `kind` (`"wheat"`, `"cabbage"`, `"pumpkin"`) und `ripe` von 0 (frisch gepflügt) bis 1 (reif). Nach der Ernte fällt `ripe` zurück.
- **Bild:** drei gut unterscheidbare Früchte. Weizen wogt, Kohl liegt in Reihen, Kürbisse leuchten zwischen Ranken. Wuchshöhe und Farbe folgen `ripe` stufenlos, dazu Stoppeln und Furchen kurz nach der Ernte.
- **Aus 85 m** soll man reife Felder an der Farbe erkennen.

## 7 · Fischer am Ufer

Der Hafen bekommt einen eigenen Beruf. Fischer angeln vom Steg und vom Ufer und tragen ihren Fang ins Lager.

- **Bewegungen:** `fish-cast` (Auswerfen), `fish-wait` (Angel halten, ab und zu zupfen, gähnen) und `net-haul` (Netz einholen). Alle 32 Plätze in `clips.json` sind belegt, ich erweitere auf 48. Deine neuen Namen kommen ans Ende der Liste, die Zuordnung findet das Spiel selbst.
- **Kleidung:** Schlapphut, Schürze, hohe Stiefel, Korb auf dem Rücken.
- **Gegenstände:** `decor/fishrack.glb` (Trockengestell mit Fischen), `decor/fishnet.glb` (Netz über Pfosten), `decor/fishbasket.glb` (Korb mit Fang), jeweils Nullpunkt mittig am Boden, Vorderseite nach +Z. Bis dahin stehen Platzhalter unter diesen Namen.
- **Wasser:** Schatten von Fischschwärmen vor dem Steg, ab und zu springt einer. Nur Bild.

## 8 · Heilung und Regen, die man spürt

Beide Wunder wirken neben Feuerball und Blitz zu zahm.

- **Heilung:** Licht steigt vom Boden auf, Bewohner richten sich auf und atmen durch, welkes Gras wird im Umkreis grün.
- **Regen:** Die Wolke zieht sichtbar zusammen, Vorhänge aus Regen, Pfützen und Tropfringe, danach dampfender Boden und manchmal ein Regenbogen. Auf Feldern (Punkt 6) soll man sehen, dass er guttut.
- Böse Fassungen beider Wunder: Heilung mit Preis, giftgrüner Regen. Wirkung und Kosten bleiben unverändert.

## 9 · Steile Wege als Blickfang

Treppen sind im Spiel. Dazu fehlen Trockenmauern am Hang, Geländer auf der Talseite, Laternen an langen Aufgängen und eine Bank mit Aussicht am Ende des Bergpfads.

- **Schnittstelle:** `settlement.all_ways()` liefert alle Wege, `OmgStairs.plan(…)` die Stufen und Pfosten. Alles ist reines Bild und kommt nicht in den Spielstand.
- **Der Weg bleibt frei.** Wunsch des Gründers: Nichts darf auf einem Weg stehen. `settlement.way_under(ort, r)` sagt dir, ob eine Stelle frei ist.

## 10 · Häuser mit eigenem Gesicht

Die Häuser stehen jetzt an Gassen, haben aber überall dieselben Grundformen.

- Anbauten, Erker, Gauben, Außentreppen, Vordächer und schiefe Schornsteine als Zierrat über `structures/trim.gd`: Er hängt am Bauteil, fällt mit ihm und steht weder im Bauplan noch im Spielstand.
- Der Zufall kommt aus dem Startwert des Hauses. Nachbarn sollen sich erkennbar unterscheiden.
- Zur Gasse hin darf höchstens 0,8 m überstehen, sonst ragt etwas in den Weg.
- Aus 85 m muss der Aufwand gleich bleiben, also Fernstufen ohne das Beiwerk.

## 11 · Klang und Bild je Baustein der Werkstatt

Ein selbst gebautes Wunder soll man ohne Text erkennen. Die 16 Zeichen sind da, es fehlen je Baustein ein kurzer Klang und ein eigener Akzent im Effekt. Bausteine und Farben stehen in `miracles/blocks.gd`.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Wieder frei:** `settlement/crowd.gd` und `shaders/crowd.gdshader`. Die weichen Übergänge sind fertig, bitte erhalte die Mischung aus alter und neuer Bewegung. **Nicht anfassen:** `native/`, `settlement/settlement.gd`, `lanes.gd` und `stairs.gd`.
- **Leistung:** „Hoch“ soll über 60 Bildern je Sekunde bleiben. Das Dorf aus 85 m liegt bei 61, dort darf nichts dazukommen, ohne dass anderswo gespart wird. Ich suche selbst nach Luft. Bei der Kreatur aus 16 m ist nichts mehr frei, die zweite Art darf also höchstens so viel kosten wie Brumm.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-6.md`.

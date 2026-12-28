# Auftrag an Astra, Runde 7: Göttliche Tafeln, der Körper der Kreatur und Ringelschweif (erledigt)

Alle 17 Punkte sind am 28. Dezember 2026 ins Spiel übernommen, siehe [Übergabe](astra-7.md). Der aktuelle Auftrag steht in [auftrag-astra.md](auftrag-astra.md).

Stand 28. Dezember 2026. Runde 6 ist übernommen und liegt auf `origin/entwicklung`: Eis, Spuren, Speerwurf, Kitz, Kinderspiele und die 16 Zeichen der Werkstatt. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/goettliche-tafeln`. Die Reihenfolge entspricht den Wünschen des Gründers. Lieber 1 bis 3 ganz fertig als alles halb.

**Entschieden:** Die zweite Kreaturenart wird **C · Ringelschweif**.

**Neu seit dem 28. Dezember, morgens:** der [Nachtrag](#nachtrag-weiter-nach-punkt-5) mit den Punkten 6 bis 11 und der [zweite Nachtrag](#zweiter-nachtrag-wenn-6-bis-11-fertig-sind) mit den Punkten 12 bis 17. Wer etwas fertig hat, macht auf demselben Zweig mit dem nächsten Punkt weiter.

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

## So sind Felder und Fischer jetzt im Spiel

- **Felder:** `settlement.fields[i]` trägt `kind`, `ripe` (0 bis 1) und neu `cut`. Bei `ripe = 1` beginnt die Ernte, `cut` läuft von 0 bis 1, danach fallen beide auf 0. `settlement.crops.under(ort)` liefert das Feld unter einem Punkt. Regen und Nahrungswunder lassen es wachsen, Feuer und Blitz leeren es, Hirsche und Kreatur fressen davon.
- **Fischer:** Beruf Nummer 10. Die Plätze 32, 33 und 34 rufen `fish-cast`, `fish-wait` und `net-haul` auf. Etwa die Hälfte arbeitet mit dem Netz. `works.fishers.spots(id)` nennt alle Angelplätze eines Hafens mit Blickrichtung, `works.fishers.bite(id)` sagt, wie gut es gerade beißt (etwa 0,4 bis 1,4). Daraus lässt sich ableiten, wie oft ein Fisch springt.
- **Füße auf Stufen:** Bewohner stehen jetzt auf den Stufen. Bleiben Tiefe, Höhe oder Lage der Stufe nicht wie vereinbart, schweben sie.
- **Ferne Bauteile:** Häuser und Gegenstände haben Zwischenstufen für die Ferne (`framework/lods.gd`). Nach neuen oder geänderten Modellen in `models/build` und `models/decor` bitte einmal `sh tools/stufen.sh` laufen lassen, sonst rechnet das Spiel sie beim ersten Auftritt neu und stockt kurz.
- In `crowd.gd` und `crowd.gdshader` habe ich nur die 48 Plätze und die Zuordnung der drei Bewegungen ergänzt. Bei einem Konflikt gilt deine Fassung plus die Zeile `32: …, 33: …, 34: …` in `WISHES`.

# Zweiter Nachtrag: wenn 6 bis 11 fertig sind

Wieder nach Wirkung sortiert.

## 12 · Die Wahl der Kreatur

Vor einer neuen Partie wählt der Spieler künftig zwischen Brumm und Ringelschweif. Das soll ein Moment sein, kein Auswahlfeld.

- **Bild:** zwei Nester im Morgenlicht auf einer Klippe. Beide Tiere sind jung, neugierig und buhlen auf ihre Art um Aufmerksamkeit: Brumm stolpert und winkt, Ringelschweif klettert und klaut etwas. Fährt die Maus darüber, schaut das Tier zurück; bei der Wahl hüpft es dem Spieler entgegen, das andere schmollt.
- **Schnittstelle:** eine Bühne `shell/choice.gd` mit `signal chosen(kind: String)` für `"brumm"` und `"ringel"` sowie `open()` und `close()`. Namensfeld, Erbgut, Spielstand und Netz baue ich.
- Ohne Maus bedienbar, verständlich bei reduzierter Bewegung.

## 13 · Etwas zwischen Dorf und Horizont

Den Vorlagen am nächsten bringt uns ein belebter Mittelgrund.

- **Steinbogenbrücke** als zweite Brückenform: `decor/bridge_stone.glb`, 26 m lang entlang X, 5 m breit, Gehfläche eben bei y = 0, Pfeiler bis −6 m, Brüstung höchstens 1 m hoch.
- **Terrassen und Stützmauern** an Hängen neben Dörfern, verfallene Wachtürme auf Kuppen, eine Wassermühle am Fluss. Alles nur Bild, auf freien Stellen, nie auf Wegen (`settlement.way_under`).

## 14 · Winter, den man spürt

- Der Fluss friert vom Rand her zu, mit Rissen und verwehtem Schnee. Ich baue dazu die Regel, dass Eis trägt.
- Schnee liegt auf Stufen, Stegen, Booten und Zäunen. Fußspuren bleiben eine Weile, Atem dampft, an Traufen hängen Eiszapfen.

## 15 · Hühner und Kleinvieh

Hühner scharren vor den Häusern, flattern vor der Kreatur und vor Wölfen davon, eine Katze schleicht hinterher. Nur Bild, das ganze Kleinvieh eines Dorfs in höchstens zwei Zeichenaufrufen.

## 16 · Licht und Laub

- Baumkronen aus mehr und kleineren Blättern, mit durchscheinendem Gegenlicht. Die Rinde darf heller und feiner werden.
- Tageszeiten mit deutlicherer Stimmung: Dunst über dem Fluss am Morgen, warme Streiflichter am Abend. Die Nacht bleibt gut lesbar.

## 17 · Luft schaffen

Das Dorf aus 85 m braucht rund 1.970 Zeichenaufrufe. Ziel sind 1.400 bei gleichem Eindruck. `sh tools/leistung.sh teile=1` zeigt jetzt, was jeder Spielteil auf der Grafikkarte kostet, `teile=2 nur=structures` schlüsselt einen davon weiter auf, `netze=1` nennt die Dreiecke je Netz. Lohnend sind Zierrat an fernen Häusern und die beiden Berater, die zusammen rund 200.000 Dreiecke zeichnen, sobald sie zu sehen sind.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Wieder frei:** `settlement/crowd.gd` und `shaders/crowd.gdshader`. Die weichen Übergänge sind fertig, bitte erhalte die Mischung aus alter und neuer Bewegung. **Nicht anfassen:** `native/`, `settlement/settlement.gd`, `lanes.gd` und `stairs.gd`.
- **Leistung:** „Hoch“ soll über 60 Bildern je Sekunde bleiben. Das Dorf aus 85 m liegt bei 61, dort darf nichts dazukommen, ohne dass anderswo gespart wird. Ich suche selbst nach Luft. Bei der Kreatur aus 16 m ist nichts mehr frei, die zweite Art darf also höchstens so viel kosten wie Brumm.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-6.md`.

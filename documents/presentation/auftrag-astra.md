# Auftrag an Astra, Runde 7: Göttliche Tafeln, der Körper der Kreatur und Ringelschweif

Stand 28. Dezember 2026. Runde 6 ist übernommen und liegt auf `origin/entwicklung`: Eis, Spuren, Speerwurf, Kitz, Kinderspiele und die 16 Zeichen der Werkstatt. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/goettliche-tafeln`. Die Reihenfolge entspricht den Wünschen des Gründers. Lieber 1 bis 3 ganz fertig als alles halb.

**Entschieden:** Die zweite Kreaturenart wird **C · Ringelschweif**.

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

- **Treppen:** Steile Wege werden bald zu Treppen, daran baue ich gerade. Dafür brauche ich `decor/step.glb`, eine ausgetretene Steinstufe von 3,0 m Breite, 0,55 m Tiefe und 0,22 m Höhe mit dem Nullpunkt in der Mitte der Vorderkante oben (die Stufe reicht von dort nach hinten: in Blender +Y, im Spiel −Z; `art/treppe.py` zeigt es), und `decor/step_post.glb`, einen niedrigen Pfosten für den Rand. Bis dahin stehen Platzhalter unter denselben Namen.
- **Wege** in Dörfern und außerhalb werden schmaler und schlängeln sich. Ein schöner Rand aus Gras, Kieseln und Trittspuren im Bodenshader wäre passend.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Nicht anfassen in dieser Runde:** `settlement/crowd.gd` und `shaders/crowd.gdshader`. Dort mache ich gerade die Übergänge zwischen Gehen, Arbeiten und Stehen weicher. Fällt dir etwas auf, schreib es in die Übergabe.
- **Leistung:** „Hoch“ soll über 60 Bildern je Sekunde bleiben. Bei der Kreatur aus 16 m ist nichts mehr frei, die zweite Art darf also höchstens so viel kosten wie Brumm.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-6.md`.

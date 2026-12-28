# OH MY GODS! · Göttliche Tafeln und Ringelschweif

Runde 7 vom 28. Dezember 2026 auf `feature/goettliche-tafeln`. [Auftrag mit beiden Nachträgen](auftrag-astra-7.md) · [Vorige Runde](astra-6.md) · [Herkunft der Modelle und Klänge](../../LIZENZEN.md)

[![Ringelschweif sitzt vor der Lichtung](tafel7-ringel.jpg)](tafel7-ringel.jpg)

Die Aufnahmen stammen aus Godot 4.8, für die Spielwelt mit Startwert 7. Die Bildproben stellen unter anderem den Wechsel der Tierart, Feldzustände und Fischer gezielt nach. Im Arbeitsverzeichnis des Zweigs startet `titel.cmd dorf` eine Partie im Testprofil. Die Aufrufe für die Bildproben stehen unten.

## 1 · Vom Mondstein zur Glut

| Gut | Neutral | Böse |
| --- | --- | --- |
| [![Wolkenglas](tafel7-gut.jpg)](tafel7-gut.jpg) | [![Mondstein](tafel7-mond.jpg)](tafel7-mond.jpg) | [![Obsidian](tafel7-glut.jpg)](tafel7-glut.jpg) |

Die Tafeln wechseln mit der Gesinnung von hellem Stein zu Glas mit Goldfäden und Sternen oder zu Obsidian mit Glutadern. Das gemeinsame Thema färbt auch später geöffnete Fenster, Karten, Felder, Listen und Schaltflächen. Die Fassung leuchtet nach einer Tat auf. [Ein Auftrag an Brumm in der Abenddämmerung](tafel7-auftrag.jpg) zeigt die dunkle Beschriftungsfläche. Das Hauptmenü und die Pause verwenden die gleiche Farbwelt.

Bei 101 Mischungen von −1 bis +1 lag das kleinste berechnete Kontrastverhältnis der geprüften Text- und Flächenfarben bei **6,55 zu 1**. Die Schrift wechselt zwischen dunkler und heller Tinte. Die Messung gilt für die Farbpaare vor der Zusammensetzung mit der Spielwelt. Sie erfasst keine einzelnen Bildpunkte hinter dem Glas. Die Einstellung „Bewegung reduzieren“ hält den Glanz und die Verzierungen an.

## 2 · Der Sieg gehört auf die Bühne

| Goldene Schwingen | Hornkrone |
| --- | --- |
| [![Erfolg bei guter Gesinnung](tafel7-sieg.jpg)](tafel7-sieg.jpg) | [![Erfolg bei böser Gesinnung](tafel7-dunkel.jpg)](tafel7-dunkel.jpg) |

Die Schwingen öffnen sich über einem tiefblauen Band. In der dunklen Fassung glühen die Kanten der Hörner und Fledermausflügel. Die Mitte zeigt je nach Anlass Wappen, Buch, Waffen oder Dorf. Der Aufruf `proclaim()`, die Warteschlange und die Dauer von 4,2 Sekunden bleiben erhalten. Die beiden Fanfaren [triumph_good](../../game/assets/sfx/triumph_good.wav) und [triumph_bad](../../game/assets/sfx/triumph_bad.wav) dauern je 3,8 Sekunden. Im Spiel öffnet F10 die Konsole für `triumph good` und `triumph bad`.

## 3 · Wie Brumm lebt

[![Gesund, dick, dürr und muskulös, jeweils von vorn und von der Seite](tafel7-brumm.jpg)](tafel7-brumm.jpg)

Von links nach rechts stehen vier Varianten derselben Kreatur. Die Rundung am Bauch, Pausbacken, Kinn und schwere Schenkel verändern den Gang. Nach einem Sprint schnauft Brumm, beim Hinsetzen schwingt sein Gewicht nach. Die magere Form zeigt Rippen und Hüften, schütteres Fell und einen tieferen Kopf. Der kräftige Brumm hebt die Brust, spannt einen Arm an und späht zur Seite. Die Formregler 8, 9 und 10 behalten ihre Position. Muskelmasse und Körperfülle lassen sich mischen.

## 4 · Ringelschweif

| Die Hand an der Mähne | Die Leine am Hals |
| --- | --- |
| [![Streicheln](tafel7-blick.jpg)](tafel7-blick.jpg) | [![Leine](tafel7-leine.jpg)](tafel7-leine.jpg) |

Die zweite Art geht auf den Knöcheln, setzt sich zum Beobachten aufrecht hin und legt die Wange zum Schlafen zwischen die Hände. Die letzte Schwanzwindung hält [kleine Lasten](tafel7-tragen.jpg). Steine über 0,43 m Radius und Bäume bleiben am Arm. Im [Fernvergleich bei 300 m](tafel7-fern.jpg) ist die Kamera zum Prüfen der Silhouette auf 2° Öffnungswinkel eingestellt.

- `art/ringel.py` erzeugt Körper und Fell. Die beiden Dateien liegen unter `game/assets/bodies`. Die 26 gemeinsamen Knochen bleiben an ihren Positionen. Danach kommen vier weitere Schwanzgelenke und zehn Finger. Beide Netze haben elf Formregler.
- `OmgPuppetRingel` erbt von `OmgPuppet`. Der Test tauscht die Darstellung vor Ort aus. Er prüft die gemeinsamen Knochenindizes, Gesten, Lasten, Streicheln, Schlag, Leine und Zeigen. Im Durchlauf mit allen Handlungen wurden 41 Haltungen angesteuert.
- **Für Claude** bleibt der Anschluss der Auswahl aus Punkt 12 an den Spielstart samt Vererbung, Wesen, Spielstand und Netz. Beim Einbau bitte die Trefferform am Gesicht prüfen. Die bestehende Brumm-Schnauze reicht weiter vor als Ringelschweifs Gesicht. Bei einem Blickwinkel traf der Strahl zur Kopfmitte zuerst eine Pflanze. Über die Wange gelang der Gestentest.

## 5 und 9 · Wege am Hang

[![Aufgang mit abgetretenen Platten, Trockenmauer, Handlauf und Laternen](tafel7-weg.jpg)](tafel7-weg.jpg)

Die Kalksteinstufe misst in Godot 3,00 × 0,22 × 0,55 m in X, Y, Z. Der Ursprung liegt mittig oben an der Vorderkante. Kies, Gras und vereinzelte Sohlenabdrücke folgen der Wegmaske. Die Randbauten verwenden die bereits von `OmgStairs.plan` berechneten Stufenlagen. Nach einer Änderung des Bodens entstehen sie erneut. Eine Probe entlang jedes Abschnitts hält den Laufweg frei. Die zusätzlichen Bauten verschwinden in der Ferne.

Auf der Testkarte gab es 167 Stufen, 42 Geländerabschnitte, 46 Stücke Trockenmauer, sieben Laternen und zwei Bänke. Alle geprüften Mittelpunkte lagen außerhalb der Wegmaske. **Offen für die Wegeplanung** ist der oberste Anschluss des längsten Aufgangs mit 73 Stufen. Die letzten Stufen treffen dort auf die senkrechte Tempelgründung. Am Fuß schneidet stellenweise der Boden in die Platten. `stairs.gd` und die Gründung blieben in Claudes Bereich.

## 6 · Felder

| Drei reife Kulturen in der oberen Reihe | Ernte bei 48 Prozent |
| --- | --- |
| [![Weizen, Kohl und Kürbisse aus rund 85 m](tafel7-acker.jpg)](tafel7-acker.jpg) | [![Die ersten Reihen sind abgeerntet](tafel7-schnitt.jpg)](tafel7-schnitt.jpg) |

`homestead.gd` liest pro Feld `kind`, `ripe` und optional `cut`. Vor der Umstellung funktionieren auch Kalenderfelder ohne diese Werte. Das Korn wogt, Kohl bildet Köpfe und [Kürbisse reifen zwischen Ranken](tafel7-kuerbis.jpg). Nach dem Schnitt bleiben Furchen und bei Weizen Stoppeln. Je Kultur teilen sich die Felder zwei Detailstufen, mit einem MultiMesh pro sichtbarem Feld. Die Nahstufe reicht 47 m, die Fernstufe 136 m. Die Vergleichsbilder verwenden gezielt gesetzte Testwerte.

## 7 · Am Hafen

| Auswerfen, warten, Netz einholen | Schwarm vor dem Steg |
| --- | --- |
| [![Kostüm- und Bewegungsprobe am Brunnen](tafel7-fischer.jpg)](tafel7-fischer.jpg) | [![Fischschatten im Wasser](tafel7-fisch.jpg)](tafel7-fisch.jpg) |

Das Trockengestell, das Netz und der volle Korb kommen aus `art/fischmarkt.py`. Die Modelle stehen mittig auf dem Boden und schauen nach +Z. Der Hut, die Schürze, Stiefel und der Rückenkorb begleiten den Fischer. Die drei Bewegungen liegen in `clips.json` und `bones.res` auf **32** (`fish-cast`), **33** (`fish-wait`) und **34** (`net-haul`). Die Mischung zwischen vorheriger und neuer Bewegung bleibt aktiv. Vor fertigen Häfen schwimmt eine Gruppe von 15 Fischen. Gelegentlich springt einer.

Die Kostümprobe ist am Dorfbrunnen inszeniert. Die Grafiktabelle hat 48 Plätze. Claudes Stand `d271730` ist übernommen. Beruf 10 und die drei Clips lösen die Fischertracht aus. Die Sprünge über Wasser folgen `works.fishers.bite(id)` und setzen bei Eis aus. Angelplatz und Transport des Fangs bleiben bei der Simulation.

## 8 · Heilung und Regen

| Heilung | Heilung mit Preis |
| --- | --- |
| [![Lichtfäden und frisches Grün](tafel7-heilung.jpg)](tafel7-heilung.jpg) | [![Rote Gegenströmung](tafel7-preis.jpg)](tafel7-preis.jpg) |
| [![Wolke und Regenwand](tafel7-regen.jpg)](tafel7-regen.jpg) | [![Giftgrüner Regen](tafel7-gift.jpg)](tafel7-gift.jpg) |

Bei der Heilung steigt das Licht vom Boden auf, Gräser werden grüner und die Bewohner richten sich auf und atmen durch. Im dunklen Gegenstück zieht ein roter Wirbel Licht ab. Wolke, Vorhänge, Einschläge und Ringe des Regens teilen sich den vorhandenen Vorrat von 1.552 Flächen. Nach dem Schauer dampft der Boden. Manchmal bleibt ein [Regenbogen über den Äckern](tafel7-bogen.jpg). Die Kosten und die Wirkung legt weiterhin die Simulation fest.

## 10 · Häuser an der Gasse

| Verschläge, Treppe und Markise | Erker mit Konsolen |
| --- | --- |
| [![Hauseingang](tafel7-anbau.jpg)](tafel7-anbau.jpg) | [![Fenster über Eck](tafel7-erker.jpg)](tafel7-erker.jpg) |

Der Startwert des Hauses bestimmt die Ausführung jedes Bauteils. Auch Gauben und geknickte Schornsteine variieren. Die Wäscheleine umgeht Erker und der Rauch setzt an der Spitze der Esse an. Die neuen Aufsätze hängen über `OmgTrim.of` an den Bauteilen und verschwinden mit ihnen. Für die neuen Details liegt die Sichtgrenze bei 56 m. Die geprüften Eingangstreppen ragten höchstens 0,772 m vor, Erker und Anbauten 0,764 m. Die Gauben sitzen einen Meter hinter der Wandachse.

## 11 · Wunder nach Gehör

[![Segen, Ruhe, Freude und Feuer in einem Werkstattwunder](tafel7-werkstatt.jpg)](tafel7-werkstatt.jpg)

Jeder Baustein bekommt eine Lichtform, die zwischen den bestehenden Zeichen auf seiner Flugbahn erscheint. Bei Kombinationen folgen die kurzen Klänge und die Lichtformen im Abstand von 180 ms in der Reihenfolge des Rezepts. Die 16 Klänge wurden in `art/werkklang.py` aus Resonatoren und gefiltertem Rauschen erzeugt. Beispiele sind [Segen](../../game/assets/sfx/sigil_bless.wav), [Regen](../../game/assets/sfx/sigil_rain.wav), [Reparatur](../../game/assets/sfx/sigil_mend.wav) und [Sturm](../../game/assets/sfx/sigil_storm.wav). Die Effekte teilen sich weiterhin die sechs vorbereiteten Siegel mit je 84 Lichtflächen.

## 12 · Wer kommt mit dir?

[![Brumm und Ringelschweif auf der Klippe](tafel7-wahl.jpg)](tafel7-wahl.jpg)

Brumm winkt, gerät ins Stolpern und landet auf der Nase. Während er sich berappelt, [klaut Ringelschweif den Apfel](tafel7-apfel.jpg). Beide reagieren auf den Blick des Spielers. Das gewählte Tier springt nach vorn, das andere schmollt. Bei reduzierter Bewegung bleiben Blickrichtung, Beschriftung und Licht als Hinweise. Die Bühne hat eine eigene 3D-Welt und verwendet einen eigenen Zufallsgenerator.

**Anschluss für Claude** — `OmgChoice.new()` als Kind hinzufügen, `chosen` und `cancelled` verbinden und dann `open()` aufrufen. Nach der Begrüßung sendet `chosen(kind: String)` einmal `"brumm"` oder `"ringel"`. Der Empfänger schließt die Bühne mit `close()`. Beim Abbruch schließt sie sich selbst und sendet `cancelled`. Der reguläre Start wartet auf die Einbindung der Art und des Namens durch die Spielleitung.

In `choice_review.tscn` lässt sich die Bühne schon direkt spielen. Maus oder Pfeiltasten wechseln das Tier, Eingabe bestätigt, Escape geht zurück. Der automatisierte Durchlauf wählte mit der Tastatur erst Ringelschweif und bei reduzierter Bewegung Brumm.

## 13 · Vom Dorf in die Ferne

| Ruine auf der Kuppe | Terrassengärten |
| --- | --- |
| [![Wachturm](tafel7-turm.jpg)](tafel7-turm.jpg) | [![Terrassen mit Stützmauern](tafel7-terrasse.jpg)](tafel7-terrasse.jpg) |

`fx/hillside.gd` sucht auf der Karte nach trockenen, freien Flächen abseits der Wege. Am Fluss steht eine Mühle mit eigenem Rad, das bei Frost langsamer wird und bei Eis stehen bleibt. Wird eine Gasse verlängert oder ein Gebäude errichtet, prüfen die betroffenen Standorte ihre Fläche erneut. In der Probe wurden alle sechs auf einen Weg versetzten Dekorationsobjekte einschließlich des Mühlrads ausgeblendet. Kleinere Details an den Häusern bleiben dem Nahbereich vorbehalten.

Die [Modellprobe der Steinbrücke](tafel7-bruecke.jpg) zeigt die drei Bögen zur Kontrolle frei über dem Platz. In Godot misst `decor/bridge_stone.glb` 26 m entlang X und 5 m entlang Z. Die ebene Gehfläche liegt bei 0 m, die Pfeiler reichen bis −6 m, die Brüstung bis +0,989 m. Die Wahl der zweiten Brückenform beim Brückenbau liegt bei Claude.

## 14 und 16 · Ein Tag und ein Winter an der Mühle

| Morgendunst | Abendlicht |
| --- | --- |
| [![Die Mühle im Morgenlicht](tafel7-morgen.jpg)](tafel7-morgen.jpg) | [![Die Mühle am Abend](tafel7-abend.jpg)](tafel7-abend.jpg) |
| Erste Eisschollen am Ufer | Zugefrorener Fluss |
| [![Die Ufer vereisen zuerst](tafel7-eis.jpg)](tafel7-eis.jpg) | [![Eis mit Rissen und verwehtem Schnee](tafel7-winter.jpg)](tafel7-winter.jpg) |

Die Baumkronen tragen kleinere, dichtere Blattgruppen, die im Gegenlicht durchscheinen. Die Rinde ist heller. Der Dunst folgt morgens dem Fluss und löst sich mit der Tageszeit auf. [Nachts](tafel7-nacht.jpg) bleiben Gelände und Häuser im blauen Licht erkennbar.

Die Eisdecke wächst von den Ufern auf die Flussmitte zu. Die Oberseiten von [Stufen](tafel7-frost.jpg), Booten, Stegen und Zäunen nehmen Schnee an. Atem, Spuren und Eiszapfen aus Runde 6 bleiben erhalten. Die Tragfähigkeit des Eises bestimmt weiterhin die Simulation.

## 15 · Eine Katze zu viel

| Anschleichen | Aufflattern |
| --- | --- |
| [![Die Katze schleicht zum Hühnerhof](tafel7-katze.jpg)](tafel7-katze.jpg) | [![Die Hühner fliegen auf](tafel7-flucht.jpg)](tafel7-flucht.jpg) |

Die Katze duckt sich und setzt zum Sprung an. Die Hühner scharren, picken und flattern bei Gefahr durch Wölfe oder die Kreatur auf. Die Probe löst das Erschrecken gezielt aus. Alle Hühner eines Dorfes teilen sich einen Zeichenaufruf. Für die Katze kommt in der Nähe ein zweiter dazu.

## 17 · Weniger Zeichenaufrufe

In derselben Dorfansicht aus 85 m entfielen von ursprünglich 1.985 Aufrufen zunächst 231 durch gemeinsame Oberflächen für Putz, Holz, Glas und Stein. Die Materialkennung im zweiten Satz Texturkoordinaten lässt die Maserung und Fensterkreuze stehen. Kleine Beschläge verschwinden früher. Innenböden und kleine Requisiten werfen keine eigenen Schatten mehr. Bei der Sonne mit zwei Schattenbereichen folgen die Grenzen enger der Kamerahöhe. So bleibt der Aufwand auf die sichtbaren Häuser konzentriert. Die beiden Berater behalten ihre Geometrie.

## Nachstellen

Für die Bildproben einen eigenen, beschreibbaren Ordner über die Umgebungsvariable `OMG_DATA` setzen. Die Probeszenen unter `game/tools` laufen über Godot mit `--path game`. Die Optionen folgen nach `--`.

| Szene | Einzelne Aufrufe |
| --- | --- |
| `world_review.tscn` | `align=1`, `triumph=1`, `steps=1`, `crops=1`, `dock=1`, `spring=1`, `gables=1`, `sigils=1`, `hills=1`, `winterbank=1`, `kitten=1`, `calls=1` |
| `choice_review.tscn` | Ohne Optionen interaktiv, mit `probe=1` automatisiert |
| `bond_review.tscn` | `figure=1`, `ringel=1`, `ringel=1 cargo=1`, `ringel=1 acts=1 all=1`, `ringel=1 vergleich=1` |
| `studio.tscn` | `body=figur cols=1 w=1280` bei 1280 × 360 oder `body=ringel pose=far w=1280` bei 1280 × 720, jeweils mit `out=…png` |

## Prüfung und Leistung

Godot 4.8 stable mit Vulkan auf einer GeForce RTX 3060 Laptop, Startwert 7 und 294 Bewohner beim Start. Das Fenster war mit 1920 × 1080 angefordert, Godot meldete 1954 × 1080. Die Messungen liefen nacheinander. Stufe 2 entspricht „Hoch“. Die Zahlen sind Mittelwerte eines Laufs, keine garantierten Mindestwerte.

| Ort | Bilder/s | Mittel in ms | 99. Perzentil in ms | GPU in ms | Aufrufe | Mio. Dreiecke |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Dorf 85 m | 76 | 13,2 | 15,9 | 12,6 | 1.346 | 3,5 |
| Dorf 28 m | 64 | 15,7 | 18,9 | 15,0 | 1.291 | 4,7 |
| Lichtung 70 m | 81 | 12,4 | 16,1 | 11,5 | 989 | 2,9 |
| Kreatur 16 m | 60 | 16,6 | 21,3 | 15,6 | 1.277 | 6,3 |
| Sturm 85 m | 82 | 12,2 | 18,3 | 10,9 | 1.342 | 2,9 |

Mit `sh tools/leistung.sh stufen=2` liegt die Dorfansicht etwa 32 % unter den vorherigen 1.985 Aufrufen. Ein weiterer Durchlauf ergab 1.347 Aufrufe bei 74 Bildern/s, bei der Kreatur 62 Bilder/s. Die Nahansicht der Kreatur liegt damit direkt am Zielwert. Der Grafikspeicher lag bei 572 MB.

Im direkten Wechsel bei 16 m, gleichem Alter von 20 und angehaltener Spielzeit hat jede Art vier Durchgänge mit je 25 Bildern zum Anlaufen und 100 Messbildern. Die GPU brauchte für das gesamte Bild im Median **10,83 ms mit Brumm** und **9,62 ms mit Ringelschweif**.

Für die separate Aufschlüsselung mit `teile=1` erkennt `leistung.gd` derzeit nur Ortsnamen der Geländekarte. `creature:16` schlägt dort bei `terrain.place("creature")` fehl. Die normale Bildratenmessung behandelt die Kreatur korrekt. Eine lokale Messkopie hat die Kameraposition aus dieser Messung auch für `_parts()` verwendet. Bei zwei Durchgängen entfielen dort etwa 1,64 ms auf `life`. Die Kopie ist kein Bestandteil des Spiels.

### Wunder

Mit `sh tools/leistung.sh wunder=1 spitzen=1` werden die Wunder zweimal nacheinander im selben Dorf ausgelöst. Die Werte zeigen Mittel und längstes Bild in Millisekunden. Die Anzahl laufender Aufgaben ändert sich durch die Zerstörung im ersten Durchlauf.

| Wunder | Erstes Mal | Zweites Mal |
| --- | ---: | ---: |
| Ohne Zauber | 13,0 / 16,1 | 14,9 / 23,3 |
| Heilung | 13,2 / 18,4 | 15,0 / 19,5 |
| Regen | 14,3 / 19,0 | 14,0 / 23,6 |
| Nahrung | 15,4 / 94,1 | 14,9 / 23,5 |
| Wald | 14,6 / 18,7 | 15,7 / 27,2 |
| Feuerball | 15,3 / 28,3 | 15,5 / 34,1 |
| Blitz | 15,5 / 26,0 | 15,7 / 22,4 |

**Hinweis für Claude** — In zwei Läufen während des ersten Nahrungswunders brauchte ein Bild bei Takt 116 jeweils 84,3 bzw. 94,1 ms. Die Messung ordnet 58,6 bzw. 65,2 ms dem Modul `works` zu. Bei diesem Takt wird unter anderem `_wish()` für alle Dörfer aufgerufen. Die Bauplatzsuche wäre dort ein Kandidat für eine getrennte Messung. Die einzelnen Funktionen innerhalb von `works` wurden hier nicht gemessen.

### Funktionsprüfung

- `sh tools/pruefen.sh` meldete null fehlerhafte Skripte. `sh tools/test.sh` bestand in 28 Gruppen mit 204 Tests und 2.013 Prüfungen, einschließlich der neuen Feld- und Fischertests. Danach wurden noch die rein grafische Freigabe neu bebauter Hangflächen und die zugehörige Bildprobe ergänzt und separat mit der Skriptprüfung und Vulkan geprüft.
- `tools/altstand.sh` lud eine Kopie bei Takt 121 mit 296 Bewohnern und 219 Bauten. Nach 60 Sekunden waren es 299 Bewohner, alle sieben Funde lagen frei und die Brücke war begehbar.
- Die lokale Netzprobe bestand mit acht Sekunden Vorlauf für den Server. Server und zwei Clients meldeten 4, 14 und 11 Prüfungen ohne Fehler. Beim gemeinsamen Start hatte zuvor die Passwortprüfung zu früh geendet. Unter paralleler Last trat in einem früheren Lauf auch ein Zugriff auf `held` an einem `RigidBody3D` in `things.gd:163` auf. In den getrennten Wiederholungen trat er nicht mehr auf.
- Die vorberechneten Zwischenstufen in `lods.res` umfassen 161 Netze und 2.835 KiB. Beim Erzeugen warnt Godot vor dem veralteten `SurfaceTool.generate_lod()` und meldet für einzelne Reduktionen `index_count == 0`. `framework/lods.gd` überspringt leere Ergebnisse. Die Laufzeitproben zeigten diese Meldung nicht.

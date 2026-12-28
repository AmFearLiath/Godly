# OH MY GODS! · Das Nebelvolk

Runde 8 vom 28. Dezember 2026 auf `feature/zweites-volk`, einschließlich der Nachträge bis `830fa35`. [Auftrag](auftrag-astra-8.md) · [Drei Völker und Bildaufträge](voelker.md) · [Runde 7](astra-7.md) · [Herkunft](../../LIZENZEN.md)

[![Die drei Wollmützen und ihre Eulen](nebel8-wolle.jpg)](nebel8-wolle.jpg)

## Die Eule hat das letzte Wort

Der Gründer hat **B** gewählt. Die Bewohner tragen Wollkragen, bestickte Säume und Eulenschließen. Derselbe Blick begrüßt einen auf dem geschnitzten Giebel. Auf der Wetterseite der steilen Schindeldächer wächst Moos.

| [Studie B](volk-b.jpg) | [Bauprobe im Spiel](nebel8-dorf.jpg) | [Giebel und Haustür](nebel8-giebel.jpg) |
| --- | --- | --- |
| ![Entwurf](volk-b.jpg) | ![Platz, Haus und Tempel](nebel8-dorf.jpg) | ![Wohnen](nebel8-giebel.jpg) |

Alle 31 Bauteile aus `art/nebel.py` liegen neben ihren Gegenstücken aus Fachwerk in `game/assets/models/build/mist_*.glb`. Die Maßprobe in Godot vergleicht die lokalen Grenzen einschließlich der Lage zum Nullpunkt mit `timber_*`. Die Abweichung bleibt unter einem Millimeter. Platz, Tempel, Brunnen und Fahnenmast bekommen Eulenschmuck. Die Bauprobe setzt die Teile in der laufenden Welt für das Foto zusammen.

**Für Claude**

Das Volk braucht noch seine Zuweisung im regulären Spiel. Vor dem Anlegen des ersten Dorfs bitte `mist` in `structures.gd::STYLES` registrieren, für den Anfang mit den Materialwerten von `timber`. Den Stil an Dorf und Hausbau weitergeben. Bei Tempel und Schrein setzt die Siedlung gegenwärtig fest `stone` ein. Für den Giebel auf dem Bild braucht auch dieser Bau den neuen Stil. Namen, Verteilung und Eigenschaften liegen bei dir.

Die Tracht für Mann, Frau und Kind folgt vorerst dem Standort im Umkreis von 119 m um ein Nebeldorf. Der native Personenpuffer liefert keine Heimatkennung. Für Reisende wäre ein Merkmal im Renderpuffer hilfreich. Bis dahin kann ein Besucher beim Wechsel des Ortes die Kleidung wechseln. Für einzelne Darsteller gibt es `OmgCrowd.outfit_mist(actor)`.

## Ringelschweif beim Apfeldiebstahl

| [Entwurf C](art-c.jpg) | [Spielmodell in der Apfelpose](nebel8-apfel.jpg) |
| --- | --- |
| ![Vorlage mit Apfel](art-c.jpg) | ![Greifhand mit Apfel](nebel8-apfel.jpg) |

[Gesicht und Griff aus der Nähe](nebel8-grinsen.jpg) · [Auswahl auf der Klippe](nebel8-wahl.jpg)

Längere Arme und Beine, schmalere Mitte, kleinerer Kopf, blaue Lider, asymmetrisches Grinsen und eine helle Mähne. Die ererbte Farbe verschiebt den sandgoldenen Grundton. Für kleine Lasten greifen die Finger zu. Alle 40 Knochen und elf Formregler bleiben erhalten. Die Bilder sind in Godot mit einer Apfelrequisite aufgenommen. Perspektive und Haltung sind angenähert. Besonders an den Augen, den Haarspitzen und der Fingerhaltung sieht man noch den Unterschied zur gemalten Vorlage.

Die Mitte der Kopftrefferfläche folgt der neuen Haltung. Der Radius bleibt nach dem Test mit gespeichertem Erbgut bei 0,80. Die Probe `plan="play:ringel,face:4"` trifft Kopf, Brust und Hüfte je achtmal. Zusätzlich prüft `bond_review` mit der echten Artwahl und dem Mauszeiger alle 24 Richtungen und Körperstellen. Die Klippenbühne läuft bis `close()` weiter.

## Kinderstube und Futter

| [Kurz vor dem Schlüpfen](nebel8-schale.jpg) | [Die beiden Kleinen](nebel8-junge.jpg) | [Fellpflege](nebel8-putzen.jpg) |
| --- | --- | --- |
| ![Bruchlinien auf zwei Eiern](nebel8-schale.jpg) | ![Brumm und Ringelschweif](nebel8-junge.jpg) | ![Einmal hinter den Ohren bitte](nebel8-putzen.jpg) |

Das Ei liest die Art aus dem Erbgut. Vor dem Schlupf wackelt es und reißt auf. `hatched` löst die Schalen. Kleine Tiere watscheln mit kurzen Beinen, im zweiten Lebensabschnitt sind sie schlaksig. Nahe, unbeschäftigte Tiere stimmen Spiel, Raufen und Putzen aufeinander ab. Zwei schlafende Tiere kuscheln sich zusammen. Diese Gesten funktionieren auch bei gemischten Paaren und geben weder ein Ziel noch einen neuen Auftrag vor.

Der [Trog mit Honigkuchen](nebel8-kuchen.jpg) misst rund 3,50 × 1,60 m. In `models/decor` teilen sich `manger.glb`, `manger_fruit.glb`, `manger_honey.glb` und `manger_meat.glb` den Nullpunkt. **Für Claude** bitte Trog und passende Füllung anstelle des Platzhalters setzen. Für Mischkost kann der Aufbau beispielsweise die Obstfüllung verwenden. Bei `feed` fragt die Bühne optional `life.fare(id, c)` ab. Fleisch löst seitliches Nagen aus, sonst sucht die Nase den Trog ab. Kleine Happen werden mit einem Schluckauf verschluckt. Der Speiseplan ist in dieser Basis noch nicht enthalten.

## Herden und Markt

| [6 m neben Brumm](nebel8-nah.jpg) | [28 m](nebel8-fern.jpg) | [Wolle und Hufe](nebel8-schaf.jpg) |
| --- | --- | --- |
| ![Kuh und Schaf bei Brumm](nebel8-nah.jpg) | ![Weide](nebel8-fern.jpg) | ![Schaf](nebel8-schaf.jpg) |

Kuh und Schaf haben zusammenhängende Körper, Gelenke, Hufe, mehrere Größen und Fellzeichnungen. Glocke, Wamme und Euter gehören zur Kuh, Locken und Frühlingslämmer zum Schaf. Auch Hund und Katze wurden neu aufgebaut und die Hühner geglättet. Der Esel aus `art/handel.py` blieb nach der Sichtprüfung erhalten.

[![Marktplatz mit Linde und Brunnen](nebel8-platz.jpg)](nebel8-platz.jpg)

Pflasterbögen, auslaufende Randsteine, Sitzstufe, Überlauf, Blumen, Stände und Rundbank passen sich am Platz dem Gelände an. Die alte quadratische Bodenplatte wird bei fertigen Plätzen optisch abgesenkt. Die Baufläche und die Laufwege bleiben erhalten. Die Linde verfärbt sich im Herbst. Auf der [Tempeltreppe](nebel8-steg.jpg) wiederholt sich der Stein nach Weltmaß. In der Probe gab es 161 Stufen, die längste Treppe hatte 67, die größte Streckung lag bei Faktor 2,172.

| [Gute Gesinnung, 45 m](nebel8-gut.jpg) | [Böse Gesinnung, 45 m](nebel8-boese.jpg) |
| --- | --- |
| ![Gutes Dorf](nebel8-gut.jpg) | ![Böses Dorf](nebel8-boese.jpg) |

Bei voller böser Gesinnung tragen Himmel, Schatten und Glut die Stimmung. Die Beleuchtung auf Haut, Kleidung und Wegen bleibt wesentlich neutraler.

## Grollmar zeigt sich

[Porträt im HUD](nebel8-geweih.jpg) · [Fremde Hand](nebel8-hand.jpg) · [Zerfall](nebel8-fall.jpg) · [Banner nach dem Wechsel](nebel8-bund.jpg)

Grollmar hat eine eigene kleine Bühne mit Augen, Kiefer, Ohren, Geweih und Amulett. Die vorhandenen Rufe laufen über `hud.gd::_shout`. Für die Diplomatie kann die Bühne `speak(text, mood)` mit `mocking`, `angry`, `impressed` oder `beaten` aufrufen. Die Texte bleiben bei Claude.

Die violette Klaue folgt dem Rivalen, zeigt sich bei `rival_hit` und zerfällt bei `rival_beaten` in 92 Splitter. Platz und Heiligtum teilen den Herrscher aus `town.god`. Bei `converted` wechselt das Tuch in etwa 1,37 Sekunden. Mit reduzierter Bewegung erfolgt der Wechsel direkt. Die Shader-Tabelle fasst 64 Orte einschließlich der Heiligtümer.

## Vom ersten Boot bis zum letzten Licht

| [Ausfahrt](nebel8-boot.jpg) | [Eis am Steg](nebel8-eis.jpg) | [Sturm](nebel8-sturm.jpg) |
| --- | --- | --- |
| ![Ruderboot mit Möwe](nebel8-boot.jpg) | ![Eisfischen](nebel8-eis.jpg) | ![Wellen](nebel8-sturm.jpg) |

Der Kahn fährt mit dem Sonnenlauf und trägt Licht am Bug. Möwen kreisen und setzen sich, draußen taucht gelegentlich eine Fluke auf. Im Winter bleibt das Boot am Ufer. Die Eislöcher folgen den Stellen von `works.fishers.spots(id)`. Die Gischt entsteht im Wasser-Shader als Schaum an der Uferkante. Es gibt keine gesonderte Spritzwassersimulation an einzelnen Felsen.

[![Die letzten Fenster am Platz](nebel8-abend.jpg)](nebel8-abend.jpg)

[Eine Laterne auf dem Heimweg](nebel8-licht.jpg) · [Polarlicht im Winter](nebel8-polar.jpg)

Späte Fußgänger mit freier Hand tragen Laternen, Fenster verlöschen zeitversetzt. Die Glühwürmchen am Fluss teilen sich ein MultiMesh. Sternschnuppen und das winterliche Polarlicht kommen aus dem Himmel. Im Hauptmenü grenzt die eigene Maske [riverbank.svg](../../game/modules/shell/riverbank.svg) die Spiegelungen beider Bildhälften gegen Ufer, Inseln, Felsen und Bäume ab. Die Wellen laufen auf die Kamera zu und werden im Vordergrund breiter.

## Prüfungen

Alle Fotos hier stammen aus Godot, ausgenommen die verlinkten Entwürfe. Die Bildproben stellen Wetter, Tageszeit und einzelne Posen gezielt ein. Sie ändern keinen normalen Spielstand.

- `world_review` mit jeweils einem der Schalter `mist=1`, `fair=1`, `rival8=1`, `lanterns=1`, `tide=1` oder `steps=1` zeigt die Orte.
- `bond_review` mit `nursery=1` oder `pasture=1` zeigt Jungtiere oder Weidetiere. Mit `ringel=1 study=1` entsteht die Apfelpose.
- `bond_review ringel=1 acts=1 all=1` startet das Spiel mit Ringelschweif und stellt alle 41 Handlungen einzeln. Geprüft werden die übernommene Haltung und ein gültiger Tragepunkt. Die Probe löst die Handlungen gezielt aus. Sie prüft keine 41 selbstständigen Entscheidungen der KI.
- `bond_review ringel=1` prüft Zeiger, Streicheln, Schlag, Halsband, Leine, Anweisung und Loslassen. Schlussstand der Eingabeprobe war eine gelöste Leine mit genau einem Auftrag. `cargo=1` prüft kleinen und mittleren Stein sowie Eiche, `angles=1` die Zeigertreffer. `choice_review probe=1` zeigt die Blende auf der Klippe.

### Ergebnis der Spieltests

Die Skriptprüfung meldet null Fehler. Über Hauptlauf und Einzelwiederholungen bestehen **29 Gruppen mit 211 Tests und 2069 Prüfungen**. Der alte Dorfstand startet bei Takt 121 mit 296 Bewohnern und 219 Bauten. Nach 60 Sekunden leben 299 Menschen dort. Kein Fund liegt auf einem Haus, die Brücke bleibt begehbar.

Im parallelen Lauf von `sh tools/test.sh` bestanden 27 Gruppen sofort. In `worlds` stürzte Godot einmal mit Signal 11 ohne aufgelöste Funktionsnamen ab. Zwei direkte Wiederholungen von `sh tools/test.sh worlds` bestanden in 34,1 und 33,1 Sekunden. Die Ursache des Absturzes ist ungeklärt. `population` überschritt bei 10.000 Bewohnern zunächst die Grenze von 12 ms mit 12,90 ms pro Schritt. Einzeln gemessen waren es 10,82 ms.

## Messungen auf Hoch

Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, 294 Einwohner. Angefordert waren 1920 × 1080, das Testfenster meldete 1954 × 1080. Gleicher Startwert 7. Die Werte stammen aus `leistung.tscn -- stufen=2` bei voller Renderauflösung. Der zweite Durchlauf ist unten aufgeschlüsselt. Der erste ergab 74 Bilder/s im Nahbereich des Dorfs und 66 bei Brumm. Ein Lauf mit einer weiteren aktiven Godot-Instanz ist wegen der geteilten GPU-Last aus der Tabelle ausgenommen. Dabei fielen die beiden Nahansichten auf 38 und 34 Bilder/s.

| Ort | vorher Bilder/s | jetzt Bilder/s | Mittel ms | 99 % ms | GPU ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Dorf 85 m | – | 81 | 12,3 | 25,2 | 11,4 |
| Dorf 28 m | 66 | 75 | 13,4 | 16,6 | 12,7 |
| Lichtung 70 m | – | 90 | 11,1 | 17,7 | 10,3 |
| Kreatur 16 m | 60 | 66 | 15,0 | 23,8 | 13,4 |
| Sturm 85 m | – | 82 | 12,2 | 18,8 | 10,8 |

Die Analyse mit `teile=2 netze=1` zeigte über vier Millionen Dreiecke allein in den Fundamenten vor der Sichtprüfung. Unter dem Kranz schließt jetzt ein einfacher Sockel den Hang ab. Die Grenzen werden mit dem Original verglichen. Dazu kommen entfernungsabhängige Fellschalen, frühes Verwerfen durchsichtiger Haarbereiche und eine 16-Bit-Schattenkarte bei unverändert 4096 × 4096 auf Hoch. In der Nahansicht der Kreatur sank die Zahl gezeichneter Dreiecke von 6,2 auf 5,1 Millionen.

**Offen bleiben 4 Bilder/s bis zum Ziel bei der Kreatur.** In den fünf Standardansichten liegt der Mittelwert über 60. Einzelne Bilder dauern länger als 16,7 ms.

### Wunder und einzelne Aussetzer

Die Probe `wunder=1 spitzen=1` führt jede Wirkung zweimal in derselben Partie aus. Beim letzten Lauf war zu Beginn noch ein weiterer Godot-Prozess aktiv. Im ersten Durchlauf lagen die Mittelwerte zwischen 14,1 und 25,7 ms, im zweiten zwischen 14,5 und 19,5 ms. Nahrung benötigte 16,3 und 15,1 ms im Mittel, das längste Bild dauerte 40,4 bzw. 25,5 ms. Die größte Spitze war der zweite Feuerball mit 104,8 ms. Auch vor der letzten Schattenoptimierung lag die Spitze beim zweiten Feuerball schon bei 97,7 ms. Die Modulmessung ordnet dabei 73,0 bzw. 71,2 ms dem Modul `miracles` zu. Das ist der erste Ansatzpunkt für Claude bei den Aussetzern. Eine durchgängige Untergrenze von 60 Bildern/s ist damit nicht belegt.

### Detailstufen

Die Neuberechnung über `tools/stufen.tscn` ergab 192 Netze und eine 3176 KiB große Tabelle. Beim Erzeugen warnt Godot 4.8 vor der veralteten Methode `SurfaceTool.generate_lod()` und meldet 53 leere Indexsätze (`index_count == 0`). `framework/lods.gd` überspringt zu kleine Ergebnisse. Der normale Bildlauf mit der fertigen Tabelle zeigt diese Meldungen nicht. Bitte beim nächsten Umbau des gemeinsamen Importers prüfen.

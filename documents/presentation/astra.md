# OH MY GODS! · Familien und ein Himmel voller Ahnen

Runde 11 vom 28. Dezember 2026 auf `feature/ahnen`. Der Ausgangspunkt ist `d893325` aus `origin/entwicklung`. Alle Änderungen liegen im eigenen Arbeitszweig. Die Spiellogik und das Speicherformat sind unverändert.

[Auftrag](auftrag-astra-11.md) · [Runde 10](astra-10.md) · [Bildaufträge](bildauftrag-11.md) · [Herkunft](../../LIZENZEN.md)

[![Vier Generationen im Göttersaal](ahnen11-himmel.jpg)](ahnen11-himmel.jpg)

## 1 · Vom flauschigen Jungen zur grauen Schnauze

Brumm und Ringel haben als Junge größere Augen, kurze Beine, breite Pfoten und helleren Flaum. Bei Brumm ist die Schnauze kürzer. Im Alter runden sich die Schultern, die Brauen hängen tiefer und der Bart wächst mit. Die zusätzlichen Strähnen folgen Kopf und Kiefer und verschwinden auf Entfernung. Die Nasenlöcher und die Lichtkante auf Brumms Nase bleiben auch im Schatten lesbar.

[![Dasselbe Erbgut in drei Lebensabschnitten bei beiden Arten](ahnen11-alter.jpg)](ahnen11-alter.jpg)
[![Brauen und Bart](ahnen11-gesichter.jpg)](ahnen11-gesichter.jpg)

Die rechte Pfote reicht Brot, die linke wischt das Maul ab. Ziel der Bewegung ist die aktuelle Schnauze des Jungen. Ein freies Junges schaut auf, öffnet das Maul, schluckt und blinzelt beim Abwischen. Das Brot ist ein Requisit. Ob und wie viel das Junge frisst, entscheidet weiterhin das Spiel. Der Kontakt reicht nur so weit, wie der Arm lang ist. Wenn das Junge während der Geste wegläuft oder sich wegdreht, kann die Pfote es verfehlen.

[![Brumm und Ringel beim Füttern und Abwischen](ahnen11-fuettern.jpg)](ahnen11-fuettern.jpg)

Beim Unterrichten hebt der Erwachsene langsam eine Pfote, wartet auf eine Reaktion und wiederholt die Bewegung. Das Junge stolpert beim Hinterherlaufen und holt mit zwei unterschiedlich hohen Sprüngen auf. Es bewegt sich dabei entlang seines tatsächlichen Wegs.

[![Vormachen, Stolpern, Aufholen](ahnen11-lernen.jpg)](ahnen11-lernen.jpg)

Das erschöpfte Tier schont den rechten Vorderlauf, hinterlässt mit dieser Pfote keine Spuren und legt sich flach hin. Der Brustkorb hebt sich, ein Ohr zuckt. Bei der Wache rückt das andere Tier mit der Schulter vor und senkt den Kopf zum Gefährten. Ringel beugt dazu die Hüfte stärker. Auf abschüssigem Gelände und bei stark unterschiedlichen Größen kann zwischen den Köpfen etwas Platz bleiben.

[![Humpeln, Ruhen, Wache halten](ahnen11-wachen.jpg)](ahnen11-wachen.jpg)

## 2 · Der Abschied

Nach `creature_died` bleibt eine kurzlebige Darstellung des Tiers am letzten Ort. Sie übernimmt Fell, Größe und Haltung. Das Tier rollt sich ein, zwei bis drei Figuren sitzen bei ihm, und über den Schultern steigen Lichtpunkte auf. Nach 10,8 Sekunden bleibt der junge Baum. Bei reduzierter Bewegung beginnt die Szene eingerollt, dauert rund 5,8 Sekunden und verzichtet auf die Lichtpunkte. Außerhalb der Sichtweite entfallen die Zusatzfiguren und die zweite Tierpuppe.

Die Besucher übernehmen Geschlecht und Tracht aus den verfügbaren Freundschaften mit Dorfbewohnern. Für freie Plätze kommen Figuren in der örtlichen Tracht dazu. Es sind visuelle Stellvertreter. Kein Bewohner verlässt dafür seine Aufgabe.

| Brumm, verkohlter Baum | Ringel, reduzierte Bewegung |
| --- | --- |
| [![Brumms Abschied](ahnen11-wakeG.jpg)](ahnen11-wakeG.jpg) | [![Ringels Abschied](ahnen11-wakeF.jpg)](ahnen11-wakeF.jpg) |

Der Ersatz erfolgt direkt auf den sichtbaren Netzen des gepflanzten Baums. Die Simulation bestimmt Größe, Wachstum, Kollision und Fällen. Wo das Spiel keinen Baum pflanzt, entsteht auch keiner. Am Stamm sitzt die Tatze, am Ast ein blaues Halsband mit Anhänger. Für gute Tiere ab +0,35 gibt es eine helle Blütenkrone, dazwischen eine ausladende goldgrüne Krone, ab −0,35 abwärts einen verkohlten Stamm mit glimmenden Rissen und einer einzelnen Knospe. Die Blätter verwenden den Atlas der Insel. Jede Entfernung hat pro Baum eine Oberfläche.

[![Blüten, Goldlaub und letzte Knospe](ahnen11-baum.jpg)](ahnen11-baum.jpg)
[![Die Tatze und das Halsband](ahnen11-andenken.jpg)](ahnen11-andenken.jpg)

Die Aufnahmen der ausgewachsenen Bäume stammen aus einer eigenen Probe. Sie nimmt den jungen Baum heraus, lädt die Pflanzendaten wieder, setzt ihn auf die gespeicherte Endgröße und fällt ihn anschließend. Im Spiel wächst der Setzling wie bisher über mehrere Tage.

## 3 · Der Stammbaum

Die beiden gemalten Gesichter übernehmen Fellfarbe, Stirnzeichnung und Hornlänge. Die Partner schauen einander an. Eine Krone kennzeichnet das eigene Tier, verstorbene Ahnen erscheinen in Blau. Die Sternschnuppe fliegt zum jüngsten Nachwuchs, auch beim Öffnen kurz nach einer Geburt. Bei reduzierter Bewegung steht das Bild sofort still. Die Anordnung in `_order` und die bestehende Auswahl sind unverändert.

| Ein neues Junges | Ringels Familie |
| --- | --- |
| [![Die Sternschnuppe](ahnen11-ankunft.jpg)](ahnen11-ankunft.jpg) | [![Die Ahnen von Ringel](ahnen11-ringel.jpg)](ahnen11-ringel.jpg) |

**Hinweis für Claude.** Bei verstorbenen Tieren enthält das Stammbuch Art und Fellfarbe. Zeichnung und Hornlänge bleiben bis zum Weltwechsel im Darstellungsspeicher. Für identische Porträts auch nach dem Laden wären `pattern` und `horn` in den Einträgen von `life.book` hilfreich. Derzeit gelten dann die Mittelwerte 0,5 und 1,0.

## 4 · Erinnerungen in Tusche

Die fünf neuen Arten der Chronik finden ihre Bilder automatisch. Das Buch verwendet für jede Art ein vorhandenes passendes Relief. Von den zwölf Helfern halten zehn die Kelle, zwei beobachten den Einsatz von oben.

[![Die Suppenkelle im aufgeschlagenen Buch](ahnen11-chronik.jpg)](ahnen11-chronik.jpg)
[![Alle fünf Zeichnungen und die Porträts](ahnen11-tusche.jpg)](ahnen11-tusche.jpg)

## 5 · Klang

Das Junge winselt leise beim Hinterherlaufen. Ein müdes Ausatmen begleitet das Hinlegen. Das kurze Zupfduett beim Zusammenfinden und das Abschiedsmotiv mit Cello und Klavier laufen über den Musikregler. Die übrige Musik tritt für die Dauer des Motivs zurück. Tierlaute nutzen den Effektregler. Beim Verlassen des Saals bleibt der bisherige Klang erhalten.

**Offen bleibt das Kinderbrummen.** Sound hat die Erstellung dieses Clips blockiert. Die vier anderen Aufnahmen sind als Mono-WAV mit 24 kHz im Spiel.

## Prüfung und Leistung

Die Bildproben sind jeweils 1280 Pixel breit und kleiner als 250 kB. Die Gesten wurden bei 1280 × 720 im Spiel aufgenommen. Die Nahaufnahmen verwenden dieselbe Kamera und dieselben Figuren wie der normale Spielbetrieb, mit vorgegebenen Handlungen und Standorten. Die Bewegungen beim Humpeln und Folgen sind auf einer kurzen vorgegebenen Strecke aufgenommen.

### Grafik

Einzellauf von `sh tools/leistung.sh stufen=2` auf der NVIDIA GeForce RTX 3060 Laptop mit Godot 4.8, 295 Bewohnern und einer gemeldeten Auflösung von 1954 × 1080. Die Messung erfolgte vor der letzten Korrektur des Blickwinkels beim Füttern und dem Ausblenden verdeckter Fellnetze im Buch.

| Szene | Bilder/s | Mittel in ms | 99. Perzentil in ms | Zeichenaufrufe |
| --- | ---: | ---: | ---: | ---: |
| Dorf, 85 m | 90 | 11,1 | 15,0 | 1389 |
| Dorf, 28 m | 79 | 12,6 | 22,5 | 1347 |
| Lichtung, 70 m | 94 | 10,7 | 14,2 | 979 |
| Kreatur, 16 m | 75 | 13,3 | 19,0 | 1370 |
| Sturm, 85 m | 88 | 11,3 | 22,7 | 1468 |

Im Einzellauf von `sh tools/leistung.sh wunder=1` lag das Mittel je Wunder bei 11,6 bis 16,6 ms. Der längste Frame trat mit 38,7 ms beim ersten Blitz auf. Beim zweiten Durchgang lag der höchste Einzelwert bei 31,3 ms im Wald.

Das Sternbild mit acht lebenden Tieren und zwei verstorbenen Großeltern wurde separat bei 1600 × 900 im Spiel gemessen. Der erste Lauf ergab 37 Bilder/s. Die ruhende Kuppel allein brachte mit 36 Bildern/s keinen messbaren Gewinn. Nach dem Ausblenden verdeckter Tiernetze waren es 40 Bilder/s. Die Weltstarts hatten unterschiedliche Startwerte. Der Stammbaum ist damit die langsamste der geprüften Ansichten. Die Berechnung der Griffpunkte für getragene Gegenstände bleibt aktiv.

### Tests

`sh tools/pruefen.sh` meldete null fehlerhafte Skripte. Der erste Gesamtlauf zeigte eine fehlende Einstellung bei der Initialisierung des Stammbaums. Die Korrektur nutzt den Standardwert, wenn das Zugänglichkeitsmodul fehlt. Danach bestanden alle 13 Familientests mit 179 Prüfungen, auch im zweiten Gesamtlauf.

Im letzten vollständigen Lauf von `sh tools/test.sh` liefen 40 Testgruppen mit 309 Tests und 4575 Prüfungen. 39 Gruppen waren grün. **Die Zeitgrenze für 10.000 Bewohner bleibt offen.** Der Test verlangt weniger als 12 ms pro Simulationsschritt. Im ersten Durchlauf waren es 10,08 ms, während des Videoexports 19,56 ms und bei den beiden separaten Wiederholungen 15,13 und 16,56 ms. Eine Ursache ist damit nicht belegt. Der Test läuft ohne Grafik. Änderungen an Bevölkerung, Simulation oder Grenzwert sind in diesem Zweig nicht enthalten.

`sh tools/altstand.sh` lud eine Kopie des alten Teststands bei Takt 121 mit 296 Bewohnern und 219 Bauten. Nach 60 Sekunden waren 301 Bewohner und sieben Funde vorhanden, die Brücke blieb begehbar.

### Nachstellen

- `sh tools/bild.sh ablauf ahnen plan="play,kin:4.4,book:creature,press:book.creature.lineage,wait:3,shot"` zeigt Brumms Stammbaum. Für Ringel lautet der erste Schritt `play:ringel`.
- Mit `set:access/reduced_motion:true` vor dem Spielstart wurde der ruhige Sternenhimmel, die Rückkehr zum Ebenbild und das anschließende Öffnen der Chronik geprüft. Die [Aufnahme](ahnen11-ringel.jpg) zeigt das ruhige Sternbild.
- `res://tools/world_review.tscn -- family11=1` nimmt beide Familien auf. Die Szene verwendet einen eigenen Testordner in `OMG_DATA`. Mit `depart=-1`, `depart=0` oder `depart=1` prüft sie jeweils einen Abschied samt Nachladen, Endgröße und Fällen. `ape=1` wählt für den Abschied Ringel, `still=1` die reduzierte Bewegung. `film=1` verlängert die Lehrgesten und hängt den Abschied an die Familienprobe an.

Der lokale Vorschaufilm zeigt Ausschnitte dieser Godot-Probe. Er liegt außerhalb der Spielressourcen und ist kein Bestandteil des Git-Zweigs.

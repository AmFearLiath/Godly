# OH MY GODS! · Brumm und der erste Winter

Dritte Runde, 27. Dezember 2026. Godot 4.8, Zweig `feature/kreatur-und-jahreszeiten`, Ausgangspunkt `60ead2b`. Die Messwerte und Tests unten beziehen sich auf die dritte Runde vor der Übernahme der neuen Leinenmechanik. [Runde 2](astra-2.md) · [Aktueller Stand](astra.md) · [Herkunft](../../LIZENZEN.md)

[![Die Hand führt Brumm über die Wiese](brummleine.jpg)](brummleine.jpg)

## Die Hand ausprobieren

Mit `titel.cmd dorf` beginnt eine neue Partie im eigenen Testprofil. Die Hinweise erscheinen auch auf Englisch.

| Eingabe | Reaktion |
|---|---|
| Linke Maustaste über Brumm halten und langsam bewegen | Die Finger folgen der Stirn. Brumm lehnt sich an, blinzelt und wedelt. |
| Mit gehaltener linker Taste schnell wischen | Die Hand holt aus. Nach 165 ms reagieren Kopf und Ohren mit dem Schlagton. Auch beim Loslassen im selben Bild zählt der Wisch. |
| K über Brumm oder T und „An die Leine nehmen“ | Die Hand greift die Schnur. Mit K wieder lösen. |
| T über dem Ziel, dann einen Auftrag auswählen | Hand, Blick und Bodenzeichen weisen auf denselben Ort. Umschalt beim Auswählen wiederholt den Auftrag. |
| Umschalt und linke Maustaste | Die Hand greift Brumm hinter dem Nacken. Er blickt nach unten und lässt die Beine baumeln. |

| Streicheln | Klaps |
|---|---|
| ![Kontakt über dem Auge](brummstreicheln.jpg) | ![Kontakt an der Wange](brummklaps.jpg) |
| ![Hochheben an den Schultern](brummgriff.jpg) | ![Leine im Menü](brummmenue.jpg) |
| ![Leine mit Halsband](brummleine.jpg) | ![Zeigegeste am Ziel](brummauftrag.jpg) |

Der erste Entwurf der Leine verwendete den vorhandenen Ruf mit kurzen Wegpunkten. In dieser Fassung endete das Führen beim Auftrag. Der eigene Film `proben/Brumm.mp4` zeigt diesen Zwischenstand in einer dafür aufgestellten Spielszene. Er bleibt lokal. Die sichtbare Hand bewegt sich unabhängig von den Koordinaten zum Greifen und Abwerfen.

## Gesicht und Bewegung

Die 39 Taten aus dem damaligen Katalog verwenden wiederverwendbare Grundhaltungen. Darüber liegen je nach Tat Kaubewegungen, Schlucken, Zungenschlag, Gewichtsverlagerung, Pfotenarbeit, Ohrenspiel und Blick. Verwandte Tätigkeiten teilen Bewegungen. Die Körpergröße beeinflusst Tempo und Kontaktpunkte. Die Stellung von Hörnern und Zähnen, Blick und Haltung ändern sich mit der Gesinnung. Nässe, Ruß und Schnee wirken am Fell. Die Option „Bewegung reduzieren“ dämpft unter anderem Ausschläge, Tanzen, Strampeln und Leinenbewegung.

| Feuer | Wasser |
|---|---|
| ![Glut auf Maul und Pfoten](brummfeuer.jpg) | ![Wasser](brummwasser.jpg) |
| ![Natur](brummnatur.jpg) | ![Sturm](brummsturm.jpg) |

Die vier Bilder zeigen die Ladehaltung bei angehaltener Spielzeit. Das Werkzeug setzt für den Vergleich die jeweilige Tat. Für die Gesten benutzt es die Eingabemethoden und das Auftragsmenü.

## Jahreszeiten

F10 öffnet die Konsole. `season 0`, `season 1`, `season 2` und `season 3` zeigen Frühling bis Winter. `season 2.5` zeigt den Übergang zum Winter. Bei `season 4` schließt sich der Kreis. `season` ohne Zahl kehrt zur Spielregel zurück. Der Kalender und die Ernteberechnung bleiben bei Claude.

| Frühling | Sommer |
|---|---|
| ![Blüte am Waldrand](waldbluete.jpg) | ![Sattes Grün](waldgruen.jpg) |
| ![Laubfärbung und Nadelbäume](waldgold.jpg) | ![Winterzweige und Nadelbäume](waldschnee.jpg) |
| ![Markt im Frühling](fruehlingsplatz.jpg) | ![Glühwürmchen nachts](sommernacht.jpg) |
| ![Platz im Herbst](herbstplatz.jpg) | ![Platz im Winter](winterplatz.jpg) |

[![Wege durch das verschneite Dorf](schneedorf.jpg)](schneedorf.jpg)

Laub wechselt je Baum leicht versetzt. Die Immergrünen teilen sich ein Material. Für die Jahreszeiten braucht kein Baum ein eigenes Netz. Die Bodenfarbe folgt dem Gras. Schnee liegt vor allem auf ebenen Flächen und Dächern, Reif in den kalten Morgenstunden. Die vier Feldstufen folgen der Jahreszeit, sobald der Kalender oder die Vorschau läuft. Im bisherigen Dauersommer bleibt der Tageswechsel der Felder erhalten.

Pollen, Glühwürmchen, Laub und Schneeflocken teilen sich eine Gruppe in Kameranähe. Bei Schneefall wird der Regen leiser. Das gilt für das Wetter, der Regenzauber bleibt erkennbar. Wollkragen und kurze Umhänge nutzen die Figurengeometrie. Nur die nächste Detailstufe bis 19 Meter kann Atem zeigen. Bei reduzierter Bewegung bleiben Atem und Luftschmuck aus, der Schneefall wird ruhiger.

## Licht, Eisen und Stoff

| Dunkles Eisen mit blanken Kanten | Gesichtstücher mit Stichen und Knoten |
|---|---|
| ![Werkzeug](eisenwerk.jpg) | ![Wegelagerer](raubtuch.jpg) |

[![Böse Gesinnung mit kühleren Schatten und lesbaren Wegen](abendrot.jpg)](abendrot.jpg)

## Zeit pro Bild

Vulkan Forward+, RTX 3060 Laptop, Startwert 7, 294 Bewohner, Stufe 2. Das Fenster wurde mit 1920 × 1080 gestartet. Godot meldete 1954 × 1080 logische Bildpunkte. Die Läufe folgten nacheinander. Einzelne Messungen schwanken, gerade beim ersten Laden. Ein Unterschied von 0,5 ms lässt sich so nicht zuverlässig nachweisen. Die Ortsmessungen stammen vom Stand mit Jahreszeiten vor der letzten Änderung am Ton.

| Ort | Basis ms | Sommer ms und Bilder/s | Winter ms und Bilder/s |
|---|---:|---:|---:|
| Dorf 85 m | 18,5 | 16,3 · 61 | 16,7 · 60 |
| Dorf 28 m | 19,1 | 16,3 · 61 | 16,4 · 61 |
| Lichtung 70 m | 14,4 | 12,2 · 82 | 12,5 · 80 |
| Brumm 16 m | 18,7 | 17,8 · 56 | 17,1 · 59 |
| Sturm 85 m | 16,6 | 14,8 · 68 | 14,8 · 67 |

Die beiden Dorfübersichten brauchen jeweils 2724 Zeichenaufrufe. Der Grafikspeicher lag bei 551 bis 552 MB gegenüber 542 MB am Anfang. Die Messung an Brumm zeigt ein ausgewachsenes Tier und keine aktive Leine.

### Wunder und verbleibende Spitzen

Partikel, Materialien, sechs Siegel samt Strahlen, die eigenen Zeichen und die Effektklänge stehen nach dem Laden bereit. Vorher entstanden beim ersten Heilen zwei Renderpipelines. Im Diagnoseablauf mit drei Sekunden Vorlauf entstanden in allen 14 Fenstern zusammen null weitere Zeichenpipelines. Die langsamsten Bilder im regulären Ablauf nach der letzten Tonänderung waren dennoch teilweise über 25 ms.

| Fenster von je 1,8 s | Erstes Mal in ms | Zweites Mal in ms |
|---|---:|---:|
| Ohne neuen Zauber | 19,7 | 32,2 |
| Heilen | 22,0 | 29,7 |
| Regen | 20,5 | 27,7 |
| Nahrung | 39,2 | 61,8 |
| Wald | 22,5 | 37,9 |
| Feuerball | 19,7 | 44,2 |
| Blitz | 35,3 | 31,9 |

**An Claude** · Mit `wunder=1 spitzen=1` fiel die erste Spitze bei Takt 116 in das Nahrungsfenster. Das Bild dauerte 44,1 ms, davon 12,3 ms in `works.sim_tick`. Mit `warm=1` verschob sich das Fenster. Bei Takt 116 lief nun der Wald, das Bild dauerte 38,8 ms mit 11,25 ms in `works`. Das erste Nahrungsfenster blieb bei 21,0 ms. Der Takt trifft die Bauwünsche in `works.gd` bei `beat % 24 == 11`. Für die zweite Spitze liefen in der Diagnose bei Takt 236 rund 9,2 ms in `miracles` und 3,3 ms in `settlement`. Mit kürzerem Vorlauf verschob sich diese Spitze auf Takt 216. Bei beiden Durchläufen folgen in diesem Zeitraum Blitze aus verbundenen Wundern. Das sind Anhaltspunkte für eine getrennte Messung der Bauplatzsuche, Nachwirkungen und Trümmerphysik. Der längste Ausreißer des regulären Laufs lässt sich damit noch nicht vollständig zuordnen.

## Prüfung und Wiederholung

- `sh tools/pruefen.sh` meldete null fehlerhafte Skripte. `sh tools/test.sh` bestand in 18 Gruppen mit 134 Tests und 1369 Prüfungen.
- `sh tools/netztest.sh` bestand mit 4, 14 und 11 Prüfungen auf dem Server und beiden Clients. Eine Kopie des alten Testspielstands lief ab Takt 121 weitere 600 Schritte und ließ sich nach dem Speichern erneut öffnen.
- `res://tools/bond_review.tscn` mit `--fixed-fps 30` und eigenem `OMG_DATA` prüft die vier Gesten. Mit und ohne reduzierte Bewegung folgte Brumm 2,42 m, anschließend war genau ein Wachauftrag eingetragen. `calm=1 hud=1` prüft zusätzlich Menü und Ableinen. `lift=1` hebt an und setzt ab. `acts=1 all=1` prüft die Haltungen.
- `res://tools/world_review.tscn` mit `seasons=1` zeigt Markt, Wald und Wetter. `tones=1` vergleicht neutral und böse. Die Bilder sind Direktaufnahmen aus Godot mit 1280 × 720 Bildpunkten.
- `sh tools/leistung.sh stufen=2`, zusätzlich `season=3`, sowie `sh tools/leistung.sh wunder=1` und die oben genannten Diagnosevarianten verwenden dieselben Messszenen wie die Windows-Läufe.

## Offen

Die Tierarten, die Ausrüstung der Dorfverteidiger, Kopfbilder der Begebenheiten und die Landschaftsarbeiten aus den Abschnitten 3 bis 5 bleiben weitere Arbeitspakete. Zusätzliche Kreaturenarten sind nicht festgelegt. Die Wunderspitzen bleiben über dem Ziel.

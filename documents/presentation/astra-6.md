# OH MY GODS! · Wildnis, Winter und Gesichter

Runde 6 vom 28. Dezember 2026 auf `feature/wildnis-und-gesichter`, gestartet bei `66968a1` und mit `origin/entwicklung` bis einschließlich `bd04336` (Jagdhütte und Brücken) zusammengeführt. [Auftrag](auftrag-astra-6.md) · [Vorige Runde](astra-5.md) · [Tieranimationen und Indizes](fauna.md) · [Herkunft](../../LIZENZEN.md)

[![Eine Hirschfamilie vor der Ruine](wild6-ruhe.jpg)](wild6-ruhe.jpg)

Im Arbeitsverzeichnis des Zweigs startet `titel.cmd dorf` eine Partie. Die Aufnahmen unten stammen aus Godot mit Startwert 7. Die Bildproben stellen einige Situationen gezielt nach, etwa die nebeneinander angeordneten Fußspuren. Die drei Kreaturenstudien im nächsten Abschnitt sind Illustrationen.

## Die zweite Kreatur

| [A · Federhoheit](art-a.jpg) | [B · Moosrücken](art-b.jpg) | [C · Ringelschweif](art-c.jpg) |
|---|---|---|
| ![Langbeiniger Kronenvogel mit einem Käfer auf dem Schnabel](art-a.jpg) | ![Gehörnter Dickhäuter mit Gänsen auf dem Panzer](art-b.jpg) | ![Langarmiger Kletterer mit Ringelschwanz und Apfel](art-c.jpg) |
| Schaut über Dächer und entdeckt den winzigsten Käfer zuletzt. | Drei Gänse haben die grüne Kuppel zum Weideland erklärt. | Hält einen Apfel am Stiel und tut so, als sei er völlig unschuldig. |

Meine Wahl wäre **B**. Die tiefe, breite Silhouette und die gewundenen Hörner unterscheiden sich klar von Brumms spitzen Ohren. Beim ersten Niesen könnten sich alle drei Gänse gleichzeitig am Moos festbeißen. Die Namen sind Vorschläge. Eine Entscheidung über Art und Modell steht noch aus.

## Wildtiere und Brumm

| Beim Greifen horcht das Rudel auf | Die beiden Vorderpfoten greifen vor |
|---|---|
| ![Kitz in der Luft und drei aufmerksame Tiere](wild6-alarm.jpg) | ![Brumm springt](wild6-jagd.jpg) |
| ![Brumm trägt die Beute quer](wild6-beute.jpg) | ![Brumm lacht](wild6-lachen.jpg) |
| ![Weites Gähnen](wild6-gahnen.jpg) | ![Grinsen mit Zunge](wild6-zunge.jpg) |

- Ein Kitz hat lange Läufe, größere Ohren, eine kürzere Schnauze und zwei Reihen heller Flecken. Vier Tiermodelle nutzen 19 Gelenke und teilen sich pro Art eine Instanzgruppe. In der Hand baumeln die Läufe. Erlegtes Wild ruht in einer eigenen Seitenlage.
- Beim Warnlaut bleibt das sichtbare Tier 0,94 Spielsekunden stehen und holt danach bis 1,88 Sekunden auf. Die Simulation beginnt die Flucht sofort. In diesem kurzen Fenster kann das Ziel der Hand dem sichtbaren Tier voraus sein. Für eine exakte Übereinstimmung bräuchte das Rudel eine eigene Pause vor dem Loslaufen.
- Die fünf neuen Klänge sind `wolfruf`, `wolfknurr`, `wolfjaul`, `rehschreck` und `hufe`. Der Hufschlag setzt beim Loslaufen ein. Die Zeichen für Wolf und Hirsch haben deutlichere Augen und Nasen.
- Brumm schleicht, duckt sich und springt in den letzten 0,86 Sekunden der Jagd. Die Fangprobe entfernt das Tier sofort. Nach einem Treffer folgt die sichtbare Beute für 2,6 Sekunden dem Kiefer. Das Ereignis `kill` enthält keine Kennung des Jägers. Bei gleichzeitigen Jagden dient die nächste gerade jagende Kreatur als Zuordnung. Für einen längeren Transport wären die Kennung und eine Tragephase in der Simulation nötig.
- In Ruhe lacht, gähnt und niest Brumm, lässt die Zunge hängen und [kratzt sich mit der linken Pfote am Ohr](wild6-ohr.jpg). Der Zielpunkt bewegt sich mit dem Ohr. Fellfasern trennen sich in der Nähe und laufen mit wachsender Entfernung zusammen. Nasenleder und Schnurrhaarpunkte zeichnen die Schnauze.

## Winter und Landschaft

| Winter auf dem See | Beginn der Schmelze |
|---|---|
| ![Eisdecke](wild6-see.jpg) | ![Aufbrechendes Eis](wild6-tau.jpg) |
| ![Schollen im Bach](wild6-bach.jpg) | ![Eiszapfen und Weg zur Tür](wild6-haus.jpg) |
| ![Huf, Pfote, Schuh und Brumms Tatze](wild6-spuren.jpg) | ![Jagdhütte mit Geweih, Spannrahmen und Ofen](wild6-huette.jpg) |

- Mit F10 und `season 3` beginnt der Bildvergleich, `season 3.42` zeigt Tauwetter und `season` gibt den Kalender wieder frei. Eis wächst von flachen Stellen aus, der Bach trägt einzelne Schollen. Wasser bleibt Wasser. Das Eis verändert weder Wege noch Tragfähigkeit.
- Ein gemeinsamer Puffer hält höchstens 384 Spuren. Sie verblassen zwischen der dritten und sechzehnten Spielsekunde. Die Abdrücke folgen Brumms Fußkontakt und den Laufphasen der Tiere und Menschen. Bei Menschen sind Aussehen und Schrittphase die verfügbaren Merkmale im Bildpuffer. Ähnlich aussehende Nachbarn können deshalb gelegentlich einen Abdruck teilen.
- Frost liegt an Ästen und Zäunen, Eiszapfen hängen an der Traufe und vor Türen sind schmale Streifen geräumt. Die Winterteile ruhen außerhalb der Saison. Die Rinde ist heller und feiner.
- [Gebrochene Simsprofile](wild6-fels.jpg) sitzen an steilen Hängen. Flache Felsmulden glänzen bei Nässe. Im Wald hängen höchstens acht kleine Äste mit Ranken an nahen Bäumen. Sie blenden zur Bildmitte aus und entfallen bei reduzierter Bewegung.

## Jagdhütte und Speerwurf

| Schild über der Tür | Der Jäger holt aus |
|---|---|
| ![Geschnitztes Schild mit Geweih](wild6-geweih.jpg) | ![Jäger in Wurfhaltung](wild6-wurf.jpg) |
| ![Fell am Spannrahmen](wild6-fell.jpg) | ![Glutrost und Wurst am Räucherofen](wild6-ofen.jpg) |

- `antlers`, `hiderack` und `smoker` ersetzen die drei Platzhalter unter denselben Namen und mit den ursprünglichen Begrenzungen. Die Modelle entstehen in `art/staetten.py`. Die alte Darstellung über `trim.gd` entfällt. Das Schild hängt im Bild vor dem vorspringenden Türbalken. Die Physik liest weiterhin den bisherigen Quader aus dem Modell.
- Jäger tragen einen grünen Jagdrock mit geflecktem Fellkragen. Ein Fuß tritt vor, der Gegenarm weist zum Ziel und der Wurfarm holt über die Schulter aus. [Nach 0,45 Spielsekunden verlässt der Speer die Hand](wild6-flug.jpg), nach weiteren 0,45 Sekunden erreicht er das vorausberechnete Ziel. Der Wurf nutzt das Ereignis `spear` und die Geste 20. Der Test zeigt eine gestellte Wurfsequenz an einem einzelnen Jäger.
- Der Shader ordnet bis zu vier gleichzeitige Würfe anhand der Position und Geste zu. Für weitere gleichzeitige Würfe bleibt der Speerflug sichtbar. Die Animation braucht keine zusätzliche Instanzgruppe.

## Dorfleben

[![Bewohner in Alltagstracht](wild6-dorf.jpg)](wild6-dorf.jpg)

Augen bekommen ein kleines Auflicht unter der Hutkrempe. Scheitel, Bart, Wolltuch und Umhang variieren. Vor 14 und 42 Metern teilen sich zwei Detailstufen für 1,4 bzw. 2,8 Meter die sichtbaren Bildpunkte. Der Hauptpuffer enthält jeden Bewohner weiter genau einmal.

| Herbstwind | Schneeballschlacht |
|---|---|
| ![Kinder mit Drachen](wild6-drachen.jpg) | ![Kinder im Schnee](wild6-kinder.jpg) |

Drei Kinder spielen tagsüber auf einer freien Wiese am ersten Dorf. Sie laufen einander nach, lassen im Herbst einen Drachen steigen und werfen im Winter Schneebälle. Sind sie außer Sicht, ruhen die Bewegungen. Die drei sind Statisten. Weder Einwohnerzahl noch Versorgung ändern sich.

## Wunderwerkstatt

[![Werkstatt mit Auswahl der Bausteine](wild6-liste.jpg)](wild6-liste.jpg)

| Die Halme richten sich nach dem Regen auf | Ein Impuls hebt Schultern und Kopf |
|---|---|
| ![Regenfeld](wild6-regen.jpg) | ![Heilen am Brunnen](wild6-heil.jpg) |

Alle 16 Bausteine haben ein Zeichen und ein eigenes Bewegungsmuster. Die Werkstatt zeigt sie in der Auswahl und neben den Zutaten. Bis zu vier Bausteine teilen sich beim Wirken den vorhandenen Partikelschwarm. Eigene Wunder behalten ihr gewähltes Bodensiegel. Bei reduzierter Bewegung bleibt der Schwarm aus. Der Ladevorgang bereitet alle Teilchenarten, den Blitz mit Lichtquelle sowie einzelne Beerensträucher und lose Gebäudeteile vor.

## Leistung

Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, Startwert 7. Aufruf mit 1920 × 1080 ohne VSync. Der Bildpuffer meldete im randlosen Fenster 1954 × 1080. Die Werte stammen aus `res://tools/leistung.tscn`, der Szene hinter `sh tools/leistung.sh stufen=2`. Alle Werte beziehen sich auf „Hoch“. Das Dorf hatte anfangs 294 Bewohner und nach der Übernahme von `bd04336` 293. Die Reihen zeigen die Streuung bei gleicher Kamera. Die Änderungen an der Simulation sind im letzten Vergleich mit enthalten.

| Ort | Ausgangspunkt 66968a1 | Runde 6 vor Jagdhütte | Mit Jagdhütte | Abschlusstest | GPU im Abschlusstest |
|---|---:|---:|---:|---:|---:|
| Dorf, 85 m | 63 | 61 | 66 | 64 | 14,8 ms |
| Dorf, 28 m | 66 | 64 | 64 | 64 | 14,8 ms |
| Lichtung, 70 m | 85 | 82 | 84 | 81 | 11,5 ms |
| Brumm, 16 m | 64 | 62 | 63 | 60 | 15,6 ms |
| Sturm, 85 m | 73 | 71 | 73 | 69 | 13,6 ms |

Die ersten vier Zahlenspalten geben mittlere Bilder pro Sekunde an. Vor der Übernahme der Jagdhütte sanken die Zeichenaufrufe der Fernansicht im Verlauf der Runde von 2028 auf 2009, im letzten Lauf waren es 2007. Die Sichtprüfung lässt weit entfernte Kleinteile und Wildtiere außerhalb des Kamerabilds aus. Bei sechs Jahreszeitenvergleichen vor der Übernahme lag der Median der mittleren GPU-Zeit im Dorf zwischen 14,9 und 15,0 ms. Der Winter ist auf der Lichtung mit 16,6 ms gegenüber 11,5 ms im Frühling teurer.

Zwei zusätzliche Läufe mit einer zweiten Godot-Instanz sind separat zu betrachten. Beim ersten lagen die fünf Werte in Tabellenreihenfolge bei 63, 30, 63, 29 und 31 Bildern/s. Im zweiten startete eine weitere Instanz während des Tests. Das Dorf aus 85 m fiel auf 9 Bilder/s bei 100,5 ms GPU-Zeit, die folgenden vier Orte lagen bei 66, 80, 62 und 70 Bildern/s.

### Spitzen bei Wundern

`wunder=1 spitzen=1` misst ein ganzes Zeitfenster nach jedem Wirken. Der Aufruf und das langsamste Bild fallen häufig auseinander.

| Wunder | Aufruf | Mittel | Längstes Bild | Zeitpunkt des längsten Bilds |
|---|---:|---:|---:|---:|
| Nahrung 1 | 2,28 ms | 17,2 ms | 24,0 ms | nach 949 ms |
| Blitz 1 | 5,91 ms | 17,2 ms | 20,0 ms | nach 1460 ms |
| Nahrung 2 | 3,29 ms | 18,9 ms | 42,5 ms | nach 286 ms |
| Blitz 2 | 6,33 ms | 18,5 ms | 27,9 ms | nach 28 ms |

Die Ausreißer sind **noch offen**. Im ersten Nahrungsfenster entstand keine neue Grafikpipeline, beim ersten Blitz entstanden zwei. Vor der Jagdhütte erreichten die ersten Fenster je nach Lauf auch 38,2 ms und 33,2 ms. Am langsamsten Bild im zweiten Nahrungsfenster des Abschlusstests waren in Takt 236 u. a. `miracles` mit 9,77 ms, `settlement` mit 2,50 ms und `works` mit 1,13 ms beteiligt. Auch in Takt 249 beanspruchte `miracles` 9,90 ms. Ein sinnvoller nächster Messpunkt für Claude wäre `_linger()` während des Gewitters aus Blitz und Regen. Welcher Anteil dort entsteht, lässt sich an den Modulzeiten allein nicht ablesen.

## Prüfungen und Übergabe

- `sh tools/pruefen.sh` meldete 0 fehlerhafte Skripte. `sh tools/test.sh` bestand alle 25 Gruppen mit 184 Tests und 1889 Prüfungen, darunter zehn Jagdtests und fünf Brückentests.
- `sh tools/altstand.sh` lud die Kopie eines älteren Testspielstands bei Takt 121 mit 296 Bewohnern und 219 Bauten. Nach 60 Spielsekunden lebten dort 307 Menschen, keiner der sieben Funde lag auf Gebäuden und die Brücke war begehbar.
- `sh tools/netztest.sh` mit Server und zwei lokalen Clients schloss alle 29 Prüfungen ohne Fehler ab.
- Die 26 Godot-Bilder und drei Kreaturenstudien haben 1280 × 720 Bildpunkte. Die größte JPEG-Datei hat 244.873 Bytes. Die Quellen der Modelle, Grafiken und fünf KI-erzeugten Tierlaute stehen in [LIZENZEN.md](../../LIZENZEN.md).

Für die Bildproben ein eigenes leeres Verzeichnis als `OMG_DATA` setzen und Godot im Ordner `game` mit 1280 × 720 starten. Die Varianten stehen jeweils nach `--`. Die Szenen stellen gezielt Spielsituationen her.

| Szene unter `res://tools/` | Varianten |
|---|---|
| `winter_review.tscn` | Ohne Argument für Winter, alternativ `herd=1`, `rocks=1`, `magic=1` oder `lodge=1 throw=1` |
| `fauna_review.tscn` | Tierbewegungen und Haltungen |
| `bond_review.tscn` | `faces=1` |
| `world_review.tscn` | `cast=1 games=1` |

Die Fassung liegt lokal auf `feature/wildnis-und-gesichter`. Für die Übernahme sind die Schrecksekunde und die Jägerkennung bei `kill` die beiden wichtigsten offenen Schnittstellen. Die Darstellungen speichern keine zusätzlichen Zustände. Für die zweite Art fehlt noch die Auswahl des Gründers.

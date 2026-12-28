# OH MY GODS! · Mondholz, Dornen und Grollmars Thron

Runde 9 vom 28. Dezember 2026 auf `feature/nebel-und-goetter`. Ausgangspunkt war `b90f8f3`. Der Mittagsnachtrag einschließlich HUD, Startsequenz und Aufstieg kam mit `1d19ec2` hinzu.

[Auftrag und Nachtrag](auftrag-astra-9.md) · [Runde 8](astra-8.md) · [Herkunft der Arbeiten](../../LIZENZEN.md)

## 1 · Derselbe Platz in drei Welten

| Göttlich · Mondholz | Neutral · Nebelvolk | Höllisch · Dornen |
| --- | --- | --- |
| [![Silberne Dächer](mond9-licht.jpg)](mond9-licht.jpg) | [![Nebelhäuser](mond9-wald.jpg)](mond9-wald.jpg) | [![Dornenhäuser](mond9-dorn.jpg)](mond9-dorn.jpg) |
| [![Goldene Augen](mond9-silber.jpg)](mond9-silber.jpg) | [![Wolltrachten](mond9-wolle.jpg)](mond9-wolle.jpg) | [![Gehörnte Eule](mond9-beere.jpg)](mond9-beere.jpg) |

Der Aufbau ist identisch. Silberschindeln, helles Holz, Mondstein und blühende Zweige wechseln zu verkohlten Schindeln, Glutlaternen und Ranken. Die Eulen auf Tempel, Platz, Brunnen und Fahnenmast bekommen goldene Augen oder Hörner. Die Webfarben folgen der Gesinnung und die Tracht folgt der Herkunft. Alle 31 Teile pro Variante haben die Maßprobe bestanden. Der Bildvergleich zeigt die Bausätze im selben Bauplan. Die Nahaufnahmen dokumentieren die Trachten vor der späteren Überarbeitung der Gesichter.

**Für Claude**

In `structures.gd` brauchen `pearl` und `thorn` je einen Eintrag in `STYLES` für Halt, Gewicht, Material und Klang. In `alignment.gd` überspringt der Umbau bisher `mist`. Bitte die ursprüngliche Dorfzugehörigkeit beibehalten, alle drei Stile beim Rückweg berücksichtigen und beim Umbau dieser Häuser zwischen `pearl`, `mist` und `thorn` wechseln. Die Eulen wechseln oberhalb 0,60 und kehren unter 0,35 zurück. Bei den Häusern bleibt das automatische Umschalten bis zu dieser Anbindung offen.

## 2 · Nebel und Wetterruf

| Nebel aus 45 m | Ruf über V | Sonnenlicht |
| --- | --- | --- |
| [![Wege im Nebel](mond9-nebel.jpg)](mond9-nebel.jpg) | [![Wetterleiste](mond9-gebet.jpg)](mond9-gebet.jpg) | [![Sonne im Dorf](mond9-klar.jpg)](mond9-klar.jpg) |

Die Schwaden folgen Gelände und Feuchte. Am Wasser liegen sie dichter, über Wegen bleibt mehr Sicht. Die hohen Stufen nutzen das vorhandene volumetrische Lichtgitter. Ohne dieses Gitter bleiben die einfachen Schwaden über dem Wasser und der Entfernungsnebel erhalten. Bei mehreren Meldungen derselben Wettertat im selben Takt gilt das kameranächste eigene Dorf. Die Wolken ziehen auf oder reißen auf, die Sonne bricht durch und vor einem Gewitter grollt es in der Ferne. Die neue Wetterleiste zeigt Preis, laufende Dauer und Aufstiegssperre.

## 3 · Bei Grollmar

| Bitte um Hilfe | Handschlag | Wortbruch |
| --- | --- | --- |
| [![Verlegener Grollmar](mond9-kaiser.jpg)](mond9-kaiser.jpg) | [![Waffenruhe](mond9-frieden.jpg)](mond9-frieden.jpg) | [![Vertrag reißt](mond9-bruch.jpg)](mond9-bruch.jpg) |
| [![Münze zur Wette](mond9-wette.jpg)](mond9-wette.jpg) | [![Zeichen um den Wettort](mond9-zeichen.jpg)](mond9-zeichen.jpg) | [![Weißes Band am Tempel](mond9-band.jpg)](mond9-band.jpg) |

**G** öffnet die Bühne mit Thron, Insel, Kerzen und Blitzen. Grollmar wirkt je nach Gespräch verlegen, gekränkt, gerührt oder außer sich. Die Antworten und Verfügbarkeiten kommen aus `OmgParley`. Das Gespräch lässt sich per Maus oder Esc schließen. Vertragszeichen folgen den Meldungen, Bänder und Wettzeichen dem jeweils gültigen Zustand. So erscheinen sie auch nach erneutem Laden.

## 4 und 7 · Zwei Kreaturen

| Brumm aus 30 m | Ringelschweif aus 30 m |
| --- | --- |
| [![Brumms drei Körperformen](mond9-brumm.jpg)](mond9-brumm.jpg) | [![Ringelschweifs drei Körperformen](mond9-ringel.jpg)](mond9-ringel.jpg) |

Jeweils links schlank, in der Mitte rund, rechts muskulös. Für den Vergleich stehen drei gleich große Tiere derselben Art nebeneinander. Training und Körperfülle verwenden die vorhandenen Werte. Beim Heben folgen Fels und quergelegter Stamm den Handgelenken. Die Pfoten zittern, der Kopf duckt sich und die Last sinkt vor der physischen Freigabe zurück zum Griffpunkt. Die Sichtprüfung verwendet eine kontrollierte Last, die Simulation bestimmt weiterhin den Wurf.

| Kraftprobe | Ast als Zahnstocher | Was von der Kuh blieb |
| --- | --- | --- |
| [![Fels über Brumm](mond9-stein.jpg)](mond9-stein.jpg) | [![Zahnstocher](mond9-pick.jpg)](mond9-pick.jpg) | [![Kuhglocke](mond9-glocke.jpg)](mond9-glocke.jpg) |

[Ringelschweif mit Baum](mond9-baum.jpg) · [Goldene Augen bei Nacht](mond9-nacht.jpg) · [Rote Augen bei Nacht](mond9-glut.jpg)

Beim Baumessen löst sich die Rinde, die Blätter fallen und der letzte Zweig wird zum Zahnstocher. Auf eine erfolgreiche Mahlzeit folgt ein Schnuppern oder die ausgespuckte Glocke. **Für Claude** wäre beim Betteln ein konkreter Geber hilfreich. `ask_meal` bedient sich am Vorrat des Dorfs. `creature_act` meldet die Position der Kreatur. Das Tier schnuppert daher in Blickrichtung. Mit einer optionalen Person oder Geberposition könnte die Nase gezielt jemandem folgen.

Die Fellprobe zeigt oben Sonne und unten den Schatten eines unsichtbaren Schattenspenders. Links steht die Kamera 10 m entfernt, rechts 30 m. Alle sechs Tafeln lassen sich durch Anklicken vergrößern.

| Art | Göttlich | Neutral | Höllisch |
| --- | --- | --- | --- |
| Brumm | [![Brumm hell](mond9-wolfhell.jpg)](mond9-wolfhell.jpg) | [![Brumm neutral](mond9-wolfgrau.jpg)](mond9-wolfgrau.jpg) | [![Brumm dunkel](mond9-wolfdunkel.jpg)](mond9-wolfdunkel.jpg) |
| Ringelschweif | [![Ringelschweif hell](mond9-makakhell.jpg)](mond9-makakhell.jpg) | [![Ringelschweif neutral](mond9-makakgrau.jpg)](mond9-makakgrau.jpg) | [![Ringelschweif dunkel](mond9-makakdunkel.jpg)](mond9-makakdunkel.jpg) |

Das Licht folgt der Strichrichtung. Unterwolle, Strähnen und Augen teilen sich den vorhandenen Körper. Eine Feder verzögert Mähne und Ohren. Regen, Wasser, Bad, Erdarbeiten, Schnee, Feuerzauber und Feuerballtreffer verändern das Fell mit abklingender Wirkung. Die vier Pfoten der nächsten Kreatur drücken das Gelände im Bild ein und legen Gräser um. Die Darstellung blendet zwischen 43 und 64 m aus. Die Bodenhöhe der Simulation bleibt gleich.

## 5 · Wege aus Schritten

| Trampelpfad | Erdweg nach Regen | Pflaster |
| --- | --- | --- |
| [![Trampelpfad](mond9-spur.jpg)](mond9-spur.jpg) | [![Pfützen](mond9-pools.jpg)](mond9-pools.jpg) | [![Pflaster und Randsteine](mond9-weg.jpg)](mond9-weg.jpg) |

Die Trittmitte zeigt flachgedrückte Halme direkt im Bodenmaterial. Randsteine und höhere Grashorste bleiben außerhalb der Spur. Zwei Sammelnetze mit jeweils höchstens 640 Instanzen versorgen den Nahbereich. Pro Bild werden höchstens 32 Wegpunkte geprüft. Der Regen klingt über knapp eine Minute ab. In der Probe mit 35 Wegzellen standen auf Stufe 3 insgesamt 60 Steine und sechs Büschel. Nach dem Rückbau blieben beide Zähler bei null.

## 8 · Gesichter im Dorf

[![Acht Menschen auf der Wiese](mond9-acht.jpg)](mond9-acht.jpg)

Die acht Personen stehen in einer Reihe aus 5 m Entfernung. Die Gesichter und das feinere Haar nutzen die Nahstufe. Kinder, Alte, schmale und kräftige Erwachsene unterscheiden sich in Haltung und Körperform. Mützen und Tücher lassen häufiger die Haare frei. Das Material variiert Wangen, Sommersprossen, Bartschatten, Falten, Nähte und abgenutzte Säume. Die Ärmel folgen dem Skelett, Schürzen und Umhänge schwingen im Schritt.

**Schnittstelle für Claude**

Die vier Mienen sind im Shader und im Bildtest aktiv. Im laufenden Spiel dienen Ereignisse und Bewegung als Ersatz, solange die persönliche Stimmung im Personenpuffer fehlt. In `native/population.cpp` kann `render` bei `v[15]` zusätzlich zu Beruf, vorheriger Bewegung, Alter und Herkunft `float(miene) / 32.0f` addieren. Die bestehenden Viertel und Hälften bleiben erhalten. Bitte das auch für den Fall berücksichtigen, dass ein einzelner Bürger von der Hand gehalten wird.

| Miene | Bedeutung |
| --- | --- |
| 0 | Grundhaltung oder aktuelle Dorfreaktion |
| 1 | Freude |
| 2 | Furcht |
| 3 | Hunger |
| 4 | Staunen |

## 9 · Landschaft und Licht

| Marktplatz aus 26 m | Brunnen | Bei Nacht |
| --- | --- | --- |
| [![Linde am Marktplatz](mond9-markt.jpg)](mond9-markt.jpg) | [![Wasserbögen](mond9-brunnen.jpg)](mond9-brunnen.jpg) | [![Dorf bei Mondlicht](mond9-dorf.jpg)](mond9-dorf.jpg) |

[Wiese aus der Übersicht](mond9-blume.jpg) · [Regen aus 45 m](mond9-schauer.jpg)

Der Rand des unbekannten Landes liest weiterhin `omg_seen`. Die Wolken haben eine bewegliche Oberkante und richten ihre Schattierung zur Sonne aus. An hohen Bergflanken nimmt die Deckung ab. Der Boden des unerforschten Landes bleibt verdeckt. Ab Grasstufe 2 ergänzen Windwellen, Klee, trockene Kuppen und kleine Blumenflecken das Fernbild. Am Platz stehen eine Linde mit einzeln gefalteten Blattgruppen und der überarbeitete Brunnen mit runden Goldkugeln, gebogenen Strahlen und Tropfen. Nachts beleuchten höchstens acht schattenlose Lichter die Umgebung von Fenstern und Laternen, auf niedriger Grasstufe höchstens drei.

## 10 · Vom ersten Gebet zum Aufstieg

| Anbruch | Am Schrein | Die Antwort |
| --- | --- | --- |
| [![Insel in den Wolken](mond9-anbruch.jpg)](mond9-anbruch.jpg) | [![Die Gemeinde kniet](mond9-knie.jpg)](mond9-knie.jpg) | [![Der Gott antwortet](mond9-antwort.jpg)](mond9-antwort.jpg) |
| [![Pip und die Blüten](mond9-gut.jpg)](mond9-gut.jpg) | [![Grimm und die Glut](mond9-boese.jpg)](mond9-boese.jpg) | [![Ziel der Startsequenz](mond9-ziel.jpg)](mond9-ziel.jpg) |

Die Gemeinde senkt die Knie, hebt den Kopf und richtet sich wieder auf. Der Strahl trägt aufsteigenden Goldstaub. Blüten und Regenbogenlicht oder Glut und Asche begleiten den Ausblick. Die Häuser wechseln in der Startsequenz nur ihren Materialeindruck. Beim Überspringen und Schließen setzt die Bühne die Vorschau wieder zurück. Ablauf und Texte kommen aus dem neuen Stand von Claude.

| Wunder schlafen | Rangaufstieg | Dein Weg |
| --- | --- | --- |
| [![Schlafende Wetterzeichen](mond9-schlaf.jpg)](mond9-schlaf.jpg) | [![Donnerstimme](mond9-rang.jpg)](mond9-rang.jpg) | [![Rangwappen und Waage](mond9-pfad.jpg)](mond9-pfad.jpg) |

**P** öffnet die sechs Wappen und die Waage. Sie neigt sich zur jeweils stärkeren Seite. Die Auswirkungen haben eigene Zeichen und behalten die konkreten Werte bei. Das Fenster passt seine Größe an die verfügbare Fläche an. Schlafende Wunder und Wetter tragen einen Halbmond mit der nötigen Zahl Gläubiger. Beim Freischalten öffnet er sich in einem kurzen Strahlenkranz. Das Rangwappen erscheint auch in der Aufstiegsmeldung.

## 11 · Familien unterwegs

| Ankunft | Unter einem gefürchteten Gott | Willkommen |
| --- | --- | --- |
| [![Gepäck am Rücken](mond9-familie.jpg)](mond9-familie.jpg) | [![Geduckt durch das Dorf](mond9-angst.jpg)](mond9-angst.jpg) | [![Gruß am Rand des Dorfes](mond9-gruss.jpg)](mond9-gruss.jpg) |

Die Reisenden bekommen Bündel mit Deckenrollen und bei freien Händen einen Stab. Sie schauen sich bei Furcht um. Der Gruß erscheint, sobald der erste Angehörige den Dorfrand erreicht. In der Probe kamen drei Personen an. Das andere Ereignis gleichen Namens aus dem Heiligtum behält seinen bisherigen Effekt.

**Für Claude**

Beide Module verwenden `pilgrims`. Beim Familienereignis mit `pos` und `count` prüft die Darstellung die jüngsten IDs gegen Ort und Dorf und folgt ihnen über Aussehen und Position. Falls mehrere Familien gleichzeitig entstehen können, wäre die konkrete ID-Liste am Ereignis zuverlässiger. Aktuell verfolgt die Darstellung den letzten Zug mit bis zu vier Personen. Der vorübergehende Reiseschmuck ist nach einem Laden abgelegt.

## Proben wiederholen

Die Bildproben nutzen eigene Testdaten. Für die beiden Prüfszenen muss `OMG_DATA` auf einen leeren Testordner zeigen. Die Aufnahmen von Bausätzen, Körperformen, Wegen und einzelnen Gesten sind gezielt gestellte Vergleiche mit der Spielgrafik.

| Szene | Argumente nach `--` |
| --- | --- |
| `res://tools/world_review.tscn` | `mist=1`, `banks=1`, `meter=1`, `court=1`, `verge=1`, `faces=1 landscape=1`, `ranks=1` oder `family=1` |
| `res://tools/bond_review.tscn` | `supper=1` oder `pelt=1`, für Ringelschweif zusätzlich `ringel=1` |
| `res://tools/ablauf.tscn` | `plan=arrive:seed=7,scene:0:2,shot,scene:1:4.7,shot,scene:2:2,shot,scene:6:3,shot,scene:7:3,shot,scene:9:3,shot` mit `out` als PNG-Pfad |

Die Blender-Quellen liegen in `art/nebel.py` und `art/staetten.py`. Nach dem letzten Brunnenexport hat `sh tools/stufen.sh` 248 Netze und eine Tabelle von 3944 KiB erzeugt. Beim ersten Laden mit der alten Tabelle gab Godot für den geänderten Brunnen leere Indexsätze aus. Mit der neuen Tabelle lief die Bildprobe ohne diese Meldungen.

## 6 · Leistung und Prüfungen

Gemessen mit Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, „Hoch“, 295 Bewohnern und Startwert 7. Die Messszene `tools/leistung.tscn` meldete bei angeforderten 1920 × 1080 tatsächlich 1954 × 1080. Die Werte sind mittlere Bilder je Sekunde mit `stufen=2`.

| Stand | Dorf 85 m | Dorf 28 m | Lichtung 70 m | Kreatur 16 m | Sturm 85 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vor Runde 9 | 81 | 76 | 96 | 71 | 100 |
| Vor den Shadern aus 7 bis 9 | 92 | 82 | 97 | 68 | 95 |
| Mit den Shadern aus 7 bis 9 | 90 | 81 | 100 | 69 | 94 |

Die Nahansicht der Kreatur beansprucht die meiste Zeit. Hier dauerte im letzten dieser drei Läufe ein Bild im Mittel 14,6 ms, das langsamste 29,6 ms. Mit den neuen Shadern blieben alle fünf Mittelwerte über 60. Bei der Kreatur fehlte ein Bild je Sekunde zum Richtwert 70. Die Nebelprobe aus 28 m vergleicht zwölf Messblöcke. Dafür schaltet sie die Schwaden dreimal in der Folge an, aus, aus, an. Nach jeweils 17 Bildern Vorlauf gehen 58 Messwerte in den Median ein. Der erste Lauf ergab −0,29 ms Differenz. Der Effekt lag innerhalb der Messschwankung und unter dem Budget von 1 ms.

### Gegenprobe mit zweiter Spielinstanz

Während der Abschlussmessungen lief bereits eine zweite Spielinstanz im Hauptverzeichnis. Auch ohne einen eigenen Grafiktest zeigte die GPU 98 bis 99 % Auslastung. Das Spiel blieb unangetastet. Die folgenden Werte sind deshalb getrennt aufgeführt.

| Stand mit parallelem Spiel | Dorf 85 m | Dorf 28 m | Lichtung 70 m | Kreatur 16 m | Sturm 85 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Entwicklung `1d19ec2` | 10 | 8 | 13 | 9 | 12 |
| Runde 9 mit Startsequenz, Aufstieg und Familien | 9 | 8 | 10 | 7 | 9 |

Beide Stände verlieren bei Parallelbetrieb den Großteil ihrer Bildrate. Schon beim ersten parallelen Durchgang der Runde 9 waren es in derselben Reihenfolge 11, 10, 15, 7 und 11 Bilder je Sekunde. Die Nebeldifferenz schwankte unter dieser Last von +5,29 bis −2,73 ms. Die abschließende Einzelmessung des Gesamtstands und des Nebelbudgets bleibt offen. Zur Wiederholung mit freier Grafikkarte eignen sich `sh tools/leistung.sh stufen=2`, die Probe `meter=1` und `sh tools/leistung.sh wunder=1 spitzen=1`.

Beim zweiten Feuerball kostete der Aufruf 6,33 ms. Das längste Bild kam erst 1,49 s später bei Takt 290. Von 134,96 ms lagen 103,06 ms zwischen den beiden Zeichensignalen. In diesem Bild fiel kein Simulationsmodul über 1 ms auf. Beim zweiten Feuerball entstanden keine neuen Zeichenpipelines. Auch ohne Wunder gab es unter dieser Last bereits 115,6 ms lange Bilder. Die Ursache der früher gemeldeten 36 bis 64 ms bei freier GPU bleibt offen.

`sh tools/pruefen.sh` meldete null fehlerhafte Dateien. In `sh tools/test.sh` bestanden 33 Gruppen auf Anhieb. Der Test mit 10.000 Bewohnern lag parallel bei 12,07 ms pro Schritt und damit knapp über 12 ms. Einzeln bestand `sh tools/test.sh population` mit 11,20 ms und 0,86 ms für die Bilddaten von 3680 sichtbaren Figuren. Damit bestanden alle 34 Gruppen mit insgesamt 250 Tests und 2647 Prüfungen. `sh tools/altstand.sh` lud eine Kopie des alten Dorfspielstands mit 296 Bewohnern und 219 Bauten bei Takt 121. Eine Spielminute später lebten dort 299 Bewohner. Die Brücke blieb begehbar, keiner der sieben Funde lag auf einem Haus.

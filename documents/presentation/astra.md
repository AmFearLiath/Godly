# OH MY GODS! · Die beiden Seiten des Tals

[Runde 2 · Leben ins Dorf mit Handwerk, Gespannen, Entdeckungen und Stätten](astra-2.md)

Spielbare Vorschau vom 27. Dezember 2026 für Godot 4.8 im Zweig `feature/effekte-animationen`. Grundlage ist `cd2b8ac` aus `origin/entwicklung`. Die Tests laufen mit einem eigenen Profil.

[![Die beiden Berater vor dem Tal](talbuehne.jpg)](talbuehne.jpg)

Mit `titel.cmd` beginnt das Intro. `titel.cmd menu` zeigt sofort die Titelbühne und `titel.cmd dorf` startet eine Partie. In einer laufenden Partie öffnet F10 die Konsole. Mit `alignment -1`, `alignment 0` und `alignment 1` kann man den Übergang selbst beobachten. M öffnet die Inselkarte, L die Landformung und T das Auftragsmenü am Ziel der Hand.

## Figuren und Siegel

| | Vorher | Jetzt |
|---|---|---|
| Pip | ![Pip vorher](pip-vorher.jpg) | ![Pip jetzt](pip.jpg) |
| Grimm | ![Grimm vorher](grimm-vorher.jpg) | ![Grimm jetzt](grimm.jpg) |

Die Porträts stammen aus derselben Godot-Kamera. Die neuen Gesichter haben modellierte Schnauzen, Mundwinkel, Zähne, Brauen und eine eigene Iriszeichnung. Die Berater behalten ihr Skelett, das Sprechen und die vorhandenen Reaktionen. Der [Kontaktbogen zum Schnipser](handprobe.jpg) zeigt die Hand und beide Abflüge.

[Das neue Siegel](saphir.jpg) hat einen gefassten Saphir, zwei gekrümmte Hörner mit Ansatzringen und eine gespannte Flughaut mit gemeinsamem Flügelgelenk. Im Tal bewegen sich Wolken, Gischt, Flusslicht, Lava und Rauch über der bestehenden Illustration. Blütenblätter, Vögel und Figuren werden in 3D gezeichnet. „Bewegung reduzieren“ hält die Strömungen und die Kamerabewegung im Menü an und blendet die Blätter und Vögel aus.

![Hühner und Siedler im Größenvergleich](groessen.jpg)

Für die Größenprobe stehen die echten Spielmodelle zusammen am Brunnen. Im Dorf wählt die Schar freie Stellen auf den Wegen. Die Hühner haben drei Gefiederfarben, kleinere Beine mit Zehen, Kamm, Kehllappen, Schnabel, Flügeldecken und gefächerte Schwänze. Das [Gefieder im Detail](gefieder.jpg) bleibt im selben MultiMesh pro Dorf. In mehr als 84 Metern Entfernung wird es ausgeblendet.

## Der Wandel der Oberfläche

Die fünf Aufnahmen zeigen dieselbe Kameraposition, offene Bauleiste und 140 Prozent Textgröße. Die Gesinnung ist über die bestehende Funktion `alignment.set_look` gesetzt. Im Spiel werden die Anteile geglättet.

| +1 | +0,5 | 0 | −0,5 | −1 |
|---|---|---|---|---|
| [![Elfenbein](licht.jpg)](licht.jpg) | [![Gold](gold.jpg)](gold.jpg) | [![Pergament](pergament.jpg)](pergament.jpg) | [![Eisen](eisen.jpg)](eisen.jpg) | [![Glut](glut.jpg)](glut.jpg) |

Die Farben und Randformen kommen aus `framework/appearance.json`. Spieltafeln, Ziele, Karten, Sprechblasen, Meldungen, Bauleiste, Bodenwerkzeuge, [Aufträge](auftraege.jpg), [Pause](pause.jpg) und die Unterseiten im Menü nutzen eine gemeinsame Palette. Das Machtglas, die Wundersymbole, Wappen und ein Aktionssymbol neben der Hand greifen den Wandel auf. Taten erzeugen Licht oder kurz aufglimmende Risse. Ein Wechsel der dominierenden Gesinnung nutzt vorhandene Klänge. Die Ausblendung gibt Maus und Fokus sofort wieder frei.

Die Prüfung in `world_review.tscn -- align=1` ermittelt den Mindestkontrast mit linearisierten sRGB-Werten aus 101 Mischungen für Seitengrund, Tafel, Feld, normale, gedrückte, überfahrene und gesperrte Schaltflächen. Sie prüft deren Grundfarben. Lichtreflexe, Antialiasing und die tatsächlich gerenderten Buchstaben bleiben Gegenstand der Sichtkontrolle. [Nachtansicht](nachtprobe.jpg).

## Wunder und Ereignisse

[![Entladung am Weg](entladung.jpg)](entladung.jpg)

Der Blitz beleuchtet sein Umfeld und klingt über eine halbe Sekunde ab. Das [Regenwunder](regenschauer.jpg) verwendet eine lokale Wolke mit Tropfen und Spritzringen auf der Höhenkarte. Im normalen Wetter sind die Tropfen kürzer und weich ausgeblendet. In Gebäuden brennt die Flamme dichter am Bauteil. Bei größeren Einstürzen gibt es mehrere bodennahe Staubstöße. Geworfene Gegenstände und [Feuerbälle](feuerflug.jpg) hinterlassen kurz einen Schweif. Die [Heilung](lichtfaeden.jpg) erhält Lichtfäden, der Wald wirbelndes Laub und das Nahrungswunder goldene Funken.

Die Darstellung reagiert auf `land_shaped`, `work_used`, `feast`, `pilgrims` und `converted`. Sie nutzt keine Zufallsfolge der Simulation, definiert keine neuen Spielregeln und schreibt keine Effekte in den Spielstand.

### Für die gemeinsame Integration

Der Ausgangsstand meldet noch kein `combo`. Im Spielzweig von Claude ist das Signal mit `kind`, `pos` und `radius` vorhanden. Die Darstellung hört bereits darauf. Nur die Bildprobe registriert ein fehlendes Schema und sendet Testereignisse. Sie prüft die sieben Darstellungen einzeln. Eine echte Kette aus zwei gewirkten Wundern muss nach dem Zusammenführen erneut geprüft werden.

| Kombination | Darstellung |
|---|---|
| storm | Blaue Lichtstreifen über dem Wirkort. Die eigentlichen Folgeblitze kommen aus Claudes Wunderlogik. |
| firestorm | Rotglühender Funkenregen |
| steam | [Aufsteigender Dampf](dampf.jpg) |
| jungle | Ein Wirbel aus Blättern |
| harvest | Goldener Segensregen |
| banquet | Eine umlaufende Girlande über dem Festplatz |
| grove | [Grüne Lichtfäden im Heilhain](heilhain.jpg) |

In `miracles.gd` betreffen die Änderungen nur die Grafik in `_bolt`, `_cloud` und `_ball`. Claudes Kombinationen, die Kartenaufdeckung, die zusätzlichen Hinweise und Aufträge beim Zusammenführen erhalten. Im Zweig wurde keine Simulation zusammengeführt.

## Prüfung und Leistung

Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, Qualitätsstufe 2, Startwert 7, 294 Bewohner. Das Fenster wurde mit 1920 × 1080 angefordert. Das Messskript meldete bei beiden Ständen eine logische Ansichtsgröße von 1954 × 1080. Die Ausgangsfassung war `495ba94`. Die Änderungen bis `cd2b8ac` betrafen Dokumente und das Ablaufwerkzeug. Jede Spalte zeigt einen Messlauf. Wiederholungen können je nach Auslastung abweichen.

| Ansicht | Ausgangsfassung, FPS | Vorschau, FPS | Vorschau, ms je Bild |
|---|---:|---:|---:|
| Dorf 85 m | 61 | 64 | 15,6 |
| Dorf 28 m | 64 | 65 | 15,5 |
| Lichtung 70 m | 89 | 87 | 11,6 |
| Kreatur 16 m | 62 | 61 | 16,5 |
| Sturm 85 m | 71 | 70 | 14,2 |

Im Dorf aus 85 m stieg der gemessene Grafikspeicher von 536 auf 538 MiB. Die Zahl der Zeichenaufrufe stieg dort von 2608 auf 2710. Die Meldungen zum Farbwechsel benötigten in drei Einzelmessungen zuvor 11,8 bis 15,4 ms und mit gemeinsamen Rahmen 0,48 bis 0,77 ms. Dieser Teilwert erfasst nur die unmittelbaren Aufrufe am Signal. Die neue Wetterdarstellung bereitet Shader und Emitter beim Laden vor. Der erste Entwicklungstest mit kalten Shadern zeigte noch einzelne Spitzen von 165 und 191 ms.

### Spitzen nach dem Wirken

Die Tabelle zeigt das längste Einzelbild im jeweiligen 1,8-Sekunden-Messfenster in Millisekunden. Jeder Durchlauf wirkt jedes Wunder zweimal. Auch die Zeile ohne Wunder läuft mit aktiver Simulation.

| Messfenster | Lauf A, erstes Mal | Lauf A, zweites Mal | Wiederholung, erstes Mal | Wiederholung, zweites Mal |
|---|---:|---:|---:|---:|
| Ohne Wunder | 19,4 | 34,2 | 15,4 | 17,3 |
| Heilung | 21,0 | 27,5 | 16,4 | 16,8 |
| Regen | 20,9 | 24,4 | 17,3 | 16,4 |
| Nahrung | 53,3 | 22,8 | 17,2 | 16,3 |
| Wald | 22,1 | 23,9 | 17,3 | 16,5 |
| Feuerball | 25,2 | 25,0 | 16,6 | 16,7 |
| Blitz | 39,9 | 28,0 | 18,6 | 17,9 |

Der letzte Durchlauf blieb unter 33 ms. Lauf A zeigt, dass das Ziel unter wechselnder Last noch nicht durchgehend gesichert ist. Die Messung erfasst die gesamte Bildzeit und erlaubt keine eindeutige Zuordnung dieser Einzelbilder zu einem bestimmten Effekt. Der Feuerballtest misst nur den Einschlag. Der abschließende Schliff an der Kugel und ihrem Schweif wurde separat im Flug geprüft.

### Funktionsprüfungen

- Die Skriptprüfung meldete 0 Fehler. Alle 99 Tests in 13 Gruppen mit 1028 Prüfungen liefen durch. Nach dem Wechsel des Feuerballmaterials wurden die Skriptprüfung und alle neun Wundertests wiederholt.
- Die Prüfung des Menüs erreichte die Rendergrößen 1920 × 1080, 2560 × 1440, 3840 × 2160 und 3440 × 1440. Auch die Sprachumschaltung, Unterseiten, reduzierte Bewegung und das Überspringen des Intros liefen durch.
- Beim Kontakt der Hand bei 32,92 und 34,28 Sekunden betrug die gemessene Entfernung der Fingerspitze zum vorgegebenen Kontaktpunkt jeweils 0. Der Test kontrolliert zusätzlich den Zeitpunkt beider Abflüge.
- Die Bauleiste blieb bei allen fünf Werten 708 × 127 logische Einheiten groß. Der niedrigste gemessene Kontrast betrug 5,31 zu 1. In zwölf Kamerahöhen wechselten 294 Bewohner ohne Lücke oder Doppelung ihre Detailstufe.
- Ein dreiseitiger Textvergleich auf Basis von `cd2b8ac` mit Claudes `spiel` bei `98a42e8` fand in den fünf gemeinsam berührten Skripten keine Konflikte. Er ersetzt keinen gemeinsamen Spieltest.

## Was aus dem Auftrag offen bleibt

1. **Oberfläche** · Weitere Detailarbeit an Schwellenanimationen, individuellen Geräuschen und der Liste aller möglichen Schriftzustände. Die Inselvorschau nutzt weiterhin den bestehenden Generator.
2. **Effekte** · Spritzringe folgen der Geländehöhe. Echte Dachtreffer, Nässe auf Wegen, spezielle Brandspuren, eine gedeckte Tafel, fallende Körbe, das sichtbare Heranwachsen der Bäume und eigene Handgesten stehen noch aus.
3. **Bewohner** · Berufsbewegungen mit Werkzeugen und Lasten, Begegnungen, Kampf und Übergänge.
4. **Kreatur** · Zusätzliche Ausdrücke, Aktivitäten, Fellzustände und neue Arten. Die neuen Gesichter hier betreffen Pip und Grimm.
5. **Gebäude** · Die 36 Rohmodelle, Bau- und Schadensstufen, die Sonderfassungen der Stätten, Details am Gebäude und Feldphasen.
6. **Landschaft** · Die Änderungen an Wasser und Lava gehören zur Titelbühne. Ufer, Wasserfälle der Insel, Jahreszeiten, weitere Tierarten und Ferndetails sind eigene Arbeitspakete.

## Bildproben wiederholen

Die Werkzeuge erwarten einen separaten Ordner über `OMG_DATA`. Die Argumente folgen bei Godot nach `--`. `res://tools/astra_review.tscn` nimmt Titel und Porträts auf. Für ein Video `--write-movie` und `--fixed-fps 25` vor der Szene und `movie=1` danach setzen. `res://tools/flick_review.tscn` prüft die Hand. `res://tools/world_review.tscn` versteht `align=1 more=1 cast=1` für die Spielwelt, `weather=1` für den Blitz mit anschließendem Regen oder `omens=1` für die Ereignisprobe. Die beiden Leistungsläufe verwenden `res://tools/leistung.tscn` mit `stufen=2` sowie `wunder=1`. Das bestehende Messskript löst beim Feuerball den Einschlag direkt aus. Der Flug wird in der Ereignisprobe separat gezeigt.

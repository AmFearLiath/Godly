# Bewohner und Fachwerk in Morgenthal

**27. Dezember 2026** · Godot 4.8 · `feature/presentation-framework` · Spielstand der Präsentationsentwicklung bis `e8364ae`

Im Arbeitsbaum `proben/presentation` startet `titel.cmd dorf` direkt eine Partie. Die Vorschau verwendet ein eigenes Datenverzeichnis. Der vollständige Einstieg einschließlich Logo und Intro bleibt über `titel.cmd` erreichbar.

![Sechs Bewohner am Dorfplatz](ensemble.jpg)

[Frühere Figurenprobe](bewohner.jpg) · [Zopf und Profil](zopf.jpg) · [Bart und Sonnenfibel](sonnenfibel.jpg)

## Charaktere

Die Figurenstudie aus der Reihe `2_*.png` gibt die Proportionen und die Materialauswahl vor. Die neuen Gesichter haben modellierte Kinnpartien, Wangen, Nasen, Augenlider und Mundwinkel. Scheitel, Zopf, Kinnbart und die beiden Hälften des Schnurrbarts folgen jeweils eigenen Kurven. Die Bewohner blinzeln zeitversetzt. Hüte, Brillen, Schulterumhänge und die Farben von Wams und Schürze richten sich unter anderem nach Alter und Beruf. Leder, Leinen, Metall und gewebte Borten reagieren verschieden auf Licht.

Für die Figurenprobe und die beiden Porträts stehen sechs Figuren gezielt vor der Kamera. Sie verwenden die Netze und Animationen des Spiels. Auf dem [Dorfplatz](gasse.jpg) setzt die Simulation die Figuren. Der größte Unterschied zur gezeichneten Vorlage bleibt die Vielfalt der Silhouetten. Das Spiel variiert drei Grundkörper und nutzt ein gemeinsames Skelett. Die Haare bestehen aus modellierten Strähnen. Bei extremen Posen können sich Stoff, Haare und Arme überschneiden.

## Häuser und Dorfplatz

![Dorfplatz mit Bauleiste im laufenden Spiel](dorfleben.jpg)

[Frühere Ansicht](dorf.jpg) · [Fachwerk aus der Nähe](fachwerk.jpg) · [Obststand](obststand.jpg) · [Wetterhahnbrunnen](wetterhahn.jpg) · [Abendlicht](abendlicht.jpg) · [Unangemeldeter Besuch am Haus](besuch.jpg)

Die Fachwerkhäuser haben hervortretende Balken, Kalkputz mit dunkleren Rändern, unterschiedlich gebrannte Dachziegel, Segmentbögen und zurückgesetzte Scheiben. Kastanienbraune Läden, Blumenkästen mit Rankpflanzen und die geöffneten Türflügel gliedern die Fassaden. Die Fenster wechseln mit der Tageszeit vom dunklen Rand zum warmen Leuchten. Ein Wetterhahn mit übergroßem Kamm bewacht den Brunnen. Auf dem Markt hängen Knoblauchzöpfe neben den Obstkörben.

Die Grundrisse, Abstände und Wege erzeugt weiter das Spiel. Dadurch bleibt die Bebauung lockerer und regelmäßiger als im dicht bebauten Marktbild. Der reichste Fassadenschmuck sitzt an den Wohnhäusern aus Holz und Fachwerk. Stein- und Marmorbauten behalten ihre eigenen Formen. Die Bergketten ganz hinten gehören zum Himmel. Der Berg mit Wasserfall auf der Insel ist Teil der Spielwelt.

## Übergabe an Claude

- `modules/settlement/portraits.gd` erzeugt neun wiederverwendete Netze für drei Grundkörper in drei Detailstufen. `crowd.gdshader` verwendet das bestehende Skelett, die Animationstextur und höchstens zwei Gewichte pro Punkt. Beim Wechsel des Skeletts die Knochenbelegung und die Regionsnummern im Shader mitprüfen. Die Figur in der Hand bezieht ihr Modell ebenfalls über `OmgCrowd`.
- Die native Auswahl in `people.render` misst die Entfernung in der Ebene. `crowd.gd` berechnet die horizontalen Grenzen der beiden Nahbereiche aus 19 und 54 Metern und der Kamerahöhe über Grund. Eine gemeinsame Grenze je Stufenpaar verhindert Lücken beim Herauszoomen. Die Fernstufe reicht wie bisher horizontal bis 900 Meter.
- `modules/structures/joinery.gd` ordnet den importierten Oberflächen die Materialien aus `shaders/village.gdshader` zu. Die Reihenfolge von `Surface` und den Schichten im Shader ist gekoppelt. Die [Quellbilder und Prompts](materialien.md) sind separat verzeichnet. `OmgTrim` hängt die dekorativen Teile an das zugehörige Bauteil. Bei dessen Entfernung verschwinden auch Zierrat, Obstkörbe und Wasserbögen. Die Ergänzungen haben keine eigene Kollision.
- Es gibt keine Änderungen an Simulation, gespeicherten Gebäuden, Netzprotokoll oder Textschlüsseln. Bei der späteren Zusammenführung mit dem Zweig `spiel` die Änderungen in `structures.gd`, `crowd.gd` und im Gelände-Shader zusammen mit den dortigen Erweiterungen prüfen. Die Aufnahmen zeigen die Präsentationsfassung auf Basis von `26c1ee7`. Claudes Terraforming ist darin noch nicht enthalten.

## Leistung und Kontrolle

Godot 4.8 unter Windows mit Vulkan Forward+, RTX 3060 Laptop, Startwert 7 und 294 Bewohnern. Die Leistungsszene meldete einen logischen Viewport von 1954 × 1080. Die Fensteraufnahmen sind 1920 × 1061 Pixel groß. Der Vergleich nutzt die gleichen Kamerapositionen und Einstellungen. Pro Ort misst das Werkzeug nach dem Einschwingen rund 1,7 Sekunden ohne VSync. Die kurzen Einzelmessungen schwanken und erlauben keine Aussage über andere GPUs oder längere Partien.

| Kamera | Stufe 2 vorher, FPS | Stufe 2 jetzt, FPS | Stufe 2 p99, ms | Stufe 0 jetzt, FPS |
|---|---:|---:|---:|---:|
| Dorf, 85 m | 79 | 76 | 14,3 | 125 |
| Dorf, 28 m | 72 | 72 | 15,2 | 122 |
| Lichtung, 70 m | 96 | 97 | 11,1 | 170 |
| Kreatur, 16 m | 66 | 68 | 15,3 | 122 |
| Sturm, 85 m | 88 | 87 | 12,8 | 130 |

Der Vergleichsstand ist `4ca2ec6`. Der von Godot gemeldete Grafikspeicher stieg auf Stufe 2 von 518 auf 527 MiB. In der Dorfnähe sank die Zahl gezeichneter Dreiecke von 9,4 auf 8,3 Millionen pro Bild. Die Aufrufe stiegen dort von 1608 auf 1632. In der Dorfübersicht und im Sturm lag die gemessene Bildrate etwas niedriger.

Für die Wiederholung im Präsentationsarbeitsbaum `OMG_DATA` auf einen eigenen absoluten Testordner setzen. Jede Szene mit `--path game` aufrufen.

| Szene | Argumente | Ergebnis |
|---|---|---|
| `res://tools/pruefen.tscn` | `--headless` vor der Szene | 0 Skriptfehler |
| `res://tests/runner.tscn` | `--headless` vor der Szene | 10 Testsuiten, 76 Tests und 673 Prüfungen bestanden |
| `res://tools/world_review.tscn` | `-- lang=de more=1 cast=1 houses=1` | 294 Bewohner bei zwölf Kamerahöhen ohne Auslassungen oder Doppelungen, Aufnahmen bei Tag, Dämmerung, Nacht und Sturm |
| `res://tools/leistung.tscn` | `-- lang=de stufen=2,0` | Messwerte in der Tabelle |

Der Sichtweitentest vergleicht vor dem ersten Kamerasprung die sichtbaren Instanzdaten aller drei Stufen mit genau einer Abfrage für den gesamten Bereich. Er berücksichtigt die Anzahl gleicher Posen und prüft beide Seiten der Stufengrenzen. Die JPEG-Dateien sind Spielaufnahmen aus dieser Prüfung.

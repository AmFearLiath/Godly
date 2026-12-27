# Morgenthal und das erste Wunder

Die folgenden Aufnahmen dokumentieren die erste Fassung. [Hier sind die neuen Figuren, Häuser und Messwerte](markt.md).

Die spielbare Fassung liegt im Arbeitsbaum `proben/presentation` auf `feature/presentation-framework`. Sie nutzt Godot 4.8 und die Spielmechanik des gemeinsamen Basisstands `26c1ee7`. Über `titel.cmd dorf` startet eine neue Partie im eigenen Profil unter `proben/dorf`. `titel.cmd` zeigt den Vorspann.

![Morgenthal im laufenden Spiel mit geöffneter Bauleiste](dorf.jpg)

[Vorher](vorher.jpg) · [Gleiche Kamera nach dem Umbau](morgenthal.jpg) · [Marktplatz](marktplatz.jpg) · [Wunder](wunder.jpg) · [Inselkarte](inselkarte.jpg) · [Höllische Nacht](nacht.jpg)

## Gestaltung und Bedienung

Die fünf Vorlagen der Reihe `2_*.png` geben die Richtung für Formen, Farbgebung und Humor vor. In der Spielansicht sollen zuerst Dachformen, Fahnen und Markisen lesbar sein. Beim Heranzoomen kommen die Blumen am Sockel, Laternen, die Borten der Kleidung und der Gesichtsausdruck dazu. Die Silhouetten sind für die bewegliche Spielkamera vereinfacht. Der vorhandene Aufbau der Dörfer und die Gebäudegrundrisse bleiben erhalten.

![Figurenprobe mit sechs aufgestellten Bewohnern im Dorf](bewohner.jpg)

Die Aufnahme zeigt sechs für die Kontrolle aufgestellte Figuren mit denselben Netzen und Animationen wie in der Partie. Bei der Marktansicht stammen die Positionen der Bewohner aus der Simulation. Die [aufgeschreckten Hühner](huehner.jpg) sind Kulisse. Bei der Nahaufnahme löst das Prüfwerkzeug ihre Reaktion gezielt aus. Im Spiel geschieht das über ein Wunder in ihrer Nähe.

- **Wappen und M** öffnen die aus den Gelände- und Wasserdaten erzeugte Inselkarte. Ein Klick setzt das Kameraziel. Die Raute zeigt die Siedlung an, ein blauer Punkt die Kreatur. Der weiße Ring markiert den Kamerafokus.
- **Das Machtglas** zeigt die Glaubenskraft als Zahl und Füllstand. Der äußere Ring zeigt die Gesinnung. Die farbigen Wunder tragen Kurztaste und Kosten. Der Hammer öffnet die Bauleiste.
- **Wundersiegel** lesen Position, Radius und Farbe aus dem Spiel. Die Welle läuft nach außen. Auf reduzierter Bewegung bleibt der Kreis ruhig und schwächer. Die Hühner bleiben dann am Boden.
- **Der [Kontaktbogen](schnipser.jpg)** zeigt das Ausholen und die Abflüge. Zu 32,92 und 34,28 Sekunden erreicht die animierte Kuppe den jeweiligen Kontaktpunkt an der Flanke. Der Test misst an beiden Stellen 0,0 Abstand zum gesetzten Ziel. Das ist eine für die beiden Darsteller inszenierte Bewegung mit einem sichtbaren Kontaktbild, keine physikalische Fellkollision.

## Integration mit Claude

- Alle neuen Dekorationen gehören zu `OmgTrim`. Die vorhandene Instanzverwaltung entfernt sie beim Verlust des zugehörigen Bauteils. Der Terrainshader pflastert nur Wege. Grassichtgrenzen beruhen auf den Höhenstützpunkten der aktiven Kacheln und werden über `terrain.changed` erneuert.
- `settlement/portraits.gd` ergänzt die neun geteilten Bewohnernetze beim ersten Gebrauch. Die Köpfe nutzen den Kopfknochen 6 und die vorhandene Textur `bones.res`. Wenn sich Rig oder Arrayformat ändern, Knochenindizes, Regionen und drei Detailstufen abgleichen. Kopfbedeckungen unterscheiden sich unter anderem für Landwirtschaft und Bau. Die Bewohner und die Figur in der Hand benutzen denselben Netzpfad.
- `fx` hört auf das vorhandene Ereignis `miracle`. Maximal vier Siegel teilen sich ein Gitter. Bis zu sechs Hühner je Siedlung teilen einen MultiMesh-Aufruf. Die Hühner orientieren sich an der Wegmaske beim Laden. Bei nachträglich überbauten Wegen kann ihre Position ungünstig liegen. Es gibt keine zusätzlichen Spielobjekte für die Simulation, Speicherfelder oder Netznachrichten.
- Die Oberfläche nutzt die vorhandenen Schaltflächen, Module, Lokalisierungsschlüssel und das Beratersystem. Die Kartentexte stehen in den beiden HUD-Sprachdateien. Der separate Stand `spiel` von Claude ergänzt bei `0dad2f6` unter anderem das Modul `land`. Dessen Eintrag am Ende von `hud._build_plans` bei der späteren Integration erhalten. Terraforming ist in dieser Vorschau noch nicht enthalten. Den zusätzlichen Knopf und die Bauleiste nach der Integration gemeinsam bei maximaler Schriftgröße prüfen.
- Der Vorspann verwendet weiter das Handmodell des Spiels. Nach Änderungen an `art/hand.py` die Kuppengeometrie in `intro.gd` und die Bilder aus `flick_review` abgleichen. Keine neuen Sprachprofile oder externen Bildassets.

## Kontrolle am 27. Dezember 2026

Die Godot-Skriptprüfung meldete null fehlerhafte Skripte. Alle zehn Testsuiten bestanden mit 76 Tests und 673 Prüfungen, einschließlich der Wiederholbarkeit, der Welt und beider Sprachdateien mit je 625 Texten. Der Sichttest lief unter Vulkan auf der NVIDIA GeForce RTX 3060 Laptop GPU. Deutsch wurde bei 1920 × 1061 nutzbaren Fensterpixeln und Englisch bei 1280 × 720 geprüft, jeweils auch mit 140 Prozent Oberflächengröße. Die deutsche Prüfung öffnete die Karte mit einem simulierten M-Tastendruck und bewegte die Kamera per Klick um rund 162 Welteinheiten.

### Leistung

Gleiches Werkzeug `res://tools/leistung.tscn`, Seed 7, keine vertikale Synchronisation, 294 Bewohner bei Messbeginn. Die angeforderte Fenstergröße war 1920 × 1080. Das Werkzeug meldete in beiden Läufen 1954 × 1080 logische Einheiten. Je Ort erfasst es 1,7 Sekunden nach dem Kamerasprung. Vergleich von `be98898` mit dem überarbeiteten Spiel bei Stufe Hoch.

| Ansicht | FPS vorher | FPS jetzt | 99. Perzentil vorher / jetzt in ms | GPU jetzt in ms | Zeichenaufrufe vorher / jetzt |
|---|---:|---:|---:|---:|---:|
| Dorf, Distanz 85 | 62 | 79 | 17,2 / 14,6 | 11,9 | 2054 / 1903 |
| Dorf, Distanz 28 | 61 | 72 | 17,2 / 15,4 | 13,3 | 1630 / 1608 |
| Lichtung | 77 | 96 | 13,6 / 13,1 | 9,7 | 1284 / 1152 |
| Kreatur aus der Nähe | 59 | 66 | 17,7 / 16,0 | 14,5 | 1351 / 1349 |
| Gewitter im Dorf | 73 | 88 | 15,0 / 17,7 | 10,5 | 2002 / 1849 |

Der gemeldete Grafikspeicher sank von 631 auf 518 MiB. Hoch nutzt jetzt ausschließlich FXAA, die höchste Stufe ausschließlich 4× MSAA. Dünne Kanten können auf Hoch stärker flimmern. In der Nähe der Kreatur stieg die Dreieckszahl von 9,2 auf 10,3 Millionen. Beim Gewitter stieg das 99. Perzentil trotz des höheren Mittels. Beim direkten Wechsel von Hoch auf Niedrig brauchte ein Bild 78,1 ms. In einem separaten Lauf auf Niedrig mit fünf Sekunden Vorlauf und 296 Bewohnern lagen die Mittel bei 100 bis 138 FPS und das längste Bild bei 17,1 ms. Das sind kurze Stichproben auf einem Gerät.

### Wiederholen

Mit einem separaten, beschreibbaren `OMG_DATA` und Godots `--path game` laufen die folgenden Szenen. Die Bildprüfungen benötigen einen Grafiktreiber. Sie schreiben PNGs in den Testordner.

| Szene | Argumente hinter `--` | Ergebnis |
|---|---|---|
| `res://tools/flick_review.tscn` | `lang=de` | Neun Bilder mit Kontaktprüfung |
| `res://tools/world_review.tscn` | `lang=de more=1 cast=1` | Dorf, Karte, Wunder, Wetter, Tier- und Figurenprobe |
| `res://tools/leistung.tscn` | `stufen=2,0` | Fünf Messorte je Stufe |
| `res://tools/pruefen.tscn` | | Skriptprüfung mit `--headless` |
| `res://tests/runner.tscn` | | Alle Tests mit `--headless` |

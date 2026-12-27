# OH MY GODS! · Hand und Tier als Team

Vierte Runde, 27. Dezember 2026. Godot 4.8, Zweig `feature/kreatur-und-jahreszeiten`. Der Stand enthält `origin/entwicklung` bis `a35db14` einschließlich der sofort reagierenden Leine. [Auftrag](auftrag-astra-4.md) · [Jahreszeiten und dritte Runde](astra-3.md) · [Dorfleben](astra-2.md) · [Talbühne](astra-1.md) · [Herkunft](../../LIZENZEN.md)

**Abschnitte 0 und 1** · Gesicht und Fell korrigiert, Herbstbüsche variiert, Pflock, Halsband, Zug und sichtbare Mitspielerhand umgesetzt.

**Abschnitte 2 und 3** · Auftragsgesten, Antworten und Jagd animiert, Ortssiegel, Randpfeil, Lichtsäule und Kartenpuls gestaltet. Die verbleibenden Arbeiten stehen unten.

[![Die Finger liegen auf der Stirn, Brumm schließt die Augen](kopfkontakt.jpg)](kopfkontakt.jpg)

## Ausprobieren

`titel.cmd dorf` startet aus diesem Arbeitsverzeichnis eine Partie mit eigenem Profil. Der kurze Film `proben/Brumm-am-Pflock.mp4` bleibt lokal. Er zeigt die Gesten in einer eigens aufgestellten Godot-Szene mit echtem Spielton. Die Probe positioniert Brumm, führt die Kamera und löst die Eingaben und Menüaktionen aus.

| Eingabe | Im Spiel |
|---|---|
| Linke Maustaste über Brumm halten und langsam bewegen | Die Finger gleiten über die Stirn. Brumm schließt die Augen, entspannt das Maul und lehnt sich an. |
| Mit gehaltener linker Taste schnell seitwärts wischen | Die Hand holt aus, trifft die Wange und schwingt in einem kurzen Bogen aus. Ohren und Kopf reagieren im Takt des Klapsgeräuschs. |
| K über Brumm oder T und „An die Leine nehmen“ | Die Hand schließt sich um die Leine. Beim Folgen hängt sie durch. Unter Zug stemmt sich Brumm dagegen. Noch einmal K löst die Leine. |
| Umschalt + K über einem erreichbaren, trockenen Ort oder T und „Hier anbinden“ | Die Hand setzt einen Pflock. Die Leine hängt im Ring. Brumm darf sich im Umkreis bewegen. |
| K über dem angebundenen Brumm oder T und „Ableinen“ | K nimmt die Leine wieder in die Hand. „Ableinen“ gibt Brumm ganz frei. Der Pflock springt aus dem Boden. |
| T über dem Ziel, dann einen Auftrag auswählen | Hand, Blick und Zeichen am Boden weisen zum selben Ort. Der Auftrag löst die Leine aus der Hand. Ein Pflock bleibt bestehen. Wer beim Auswählen Umschalt gedrückt hält, wiederholt den Auftrag. |

| Nach dem Klaps | An der Hand |
|---|---|
| ![Die Hand schwingt über den Hörnern aus](handbogen.jpg) | ![Die Leine hängt locker unter der Schnauze](brustleine.jpg) |
| ![Pflock mit Ring und Stein](pflock.jpg) | ![Mitspielerhand und Blumenhalsband](fremdehand.jpg) |
| ![Geste am Ziel](wegzeigen.jpg) | ![Offene Hand nach dem Wachauftrag](wachen.jpg) |

## Was Brumm zeigt

Die Zeigegeste weicht bei nahen Zielen dem Kopf aus. Bei einem hilfreichen Auftrag öffnet sich die Hand, bei einem bösen Auftrag zeigt sie kurz und hart und schließt sich zur Faust. Brumm spitzt die Ohren und neigt den Kopf. Nach Erfolg nickt er. Bei Ablehnung schüttelt er den Kopf. Schwere Lider, ein Lecken über die Schnauze oder ein abgewandter Blick hängen vom gemeldeten Grund ab.

Bei der Jagd auf Wegelagerer sträubt sich das Fell. Brumm nimmt Anlauf, bellt sichtbar und schüttelt sich danach. Die Leuchtflecken sind bei Sonne gedämpft. Nach Gesinnung trägt er Blüten und Gold, Leder oder Dornen mit Kette. Für Zug von unten gibt es einen Ring vor der Brust. Bei Mitspielern folgt die Leine der geglätteten Hand auf dem Bildschirm.

| Dornen und Kette | Jagdhaltung |
|---|---|
| ![Dunkles Halsband](halsdornen.jpg) | ![Nackenfell bei der Jagd](brummjagd.jpg) |

## Hinweise im Tal

**N** springt zur nächsten Meldung. Mit **M** lässt sich der Ort auf der Karte verfolgen. Der äußere Rahmen nimmt die Gesinnung auf, die innere Farbe bleibt beim Anlass. Aus der Ferne sieht man eine Lichtsäule. Innerhalb von 45 Metern verschwindet sie. Der Randpfeil weicht den Beratern, der Karte und der Aufgabenspalte aus. Bei reduzierter Bewegung stehen die Leuchteffekte still.

Die ersten drei Bilder zeigen gestellte Meldungen über dem echten Dorf. Die Jahreszeiten lassen sich über F10 mit `season 2` für Herbst oder `season 3` für Winter prüfen. `season` ohne Zahl beendet die Vorschau. Die Büsche zwischen den Häusern wechseln versetzt die Farbe und verlieren teils schon im Herbst die Blätter.

| Tageslicht | Nacht und Regen |
|---|---|
| ![Brand und Hinweis auf Wegelagerer](alarmsiegel.jpg) | ![Fernansicht mit Lichtsäule und Kartenpuls](hinweispfeil.jpg) |
| ![Stillstehende Warnung im Schnee](frostmarke.jpg) | ![Herbst am Dorfbrunnen](marktlaub.jpg) |

## Messungen

Godot 4.8 mit Vulkan Forward+, RTX 3060 Laptop, Stufe 2 „hoch“, Startwert 7 und 294 Bewohner. Das Fenster wurde mit 1920 × 1080 gestartet, Godot meldete 1954 × 1080 logische Bildpunkte. Die Szenen liefen einzeln. Der Kreaturentest zeigt ein ausgewachsenes Tier ohne aktive Leine.

| Ort | Bilder/s | Mittel in ms | Langsamstes Bild in ms | Zeichenaufrufe |
|---|---:|---:|---:|---:|
| Dorf aus 85 m | 61 | 16,5 | 18,6 | 2697 |
| Dorf aus 28 m | 61 | 16,4 | 18,7 | 2223 |
| Lichtung aus 70 m | 82 | 12,2 | 14,2 | 1357 |
| Brumm aus 16 m | 61 | 16,5 | 19,0 | 1899 |
| Sturm aus 85 m | 69 | 14,5 | 16,9 | 2633 |

Grafikspeicher 551 bis 552 MB. Zwei getrennte Durchläufe von `wunder=1` ergaben in 26 von 28 Messfenstern längste Bildzeiten unter 25 ms. Der erste Lauf blieb durchgehend darunter. Im zweiten Lauf gab es Ausreißer beim ersten Blitz und im zweiten Nahrungsfenster. Der Zeitpunkt allein belegt keine Ursache. Die [Diagnose aus Runde 3](astra-3.md) beschreibt den Zusammenhang mit den Simulationstakten.

| Längstes Bild je Fenster in ms | Lauf A, erste und zweite Folge | Lauf B, erste und zweite Folge |
|---|---:|---:|
| Ohne neues Wunder | 18,2 · 20,3 | 18,2 · 20,3 |
| Heilen | 17,9 · 19,5 | 18,3 · 21,4 |
| Regen | 19,5 · 20,4 | 19,5 · 19,9 |
| Nahrung | 19,6 · 22,0 | 20,4 · **43,9** |
| Wald | 19,6 · 21,4 | 19,5 · 21,6 |
| Feuerball | 18,4 · 22,2 | 18,2 · 20,2 |
| Blitz | 19,8 · 21,0 | **35,2** · 21,1 |

## Prüfung

- `sh tools/pruefen.sh` meldete null fehlerhafte Skripte. `sh tools/test.sh` bestand in 21 Gruppen mit 152 Tests und 1704 Prüfungen. Die Kopie eines älteren Spielstands lief von Takt 121 eine weitere Spielminute und ließ sich erneut öffnen.
- **An Claude zum Netztest** · Bei `sh tools/netztest.sh` bestanden der Server und der erste Client alle 4 bzw. 14 Prüfungen. Der zweite Client bestand 10 von 11. In drei Läufen kam im letzten Vergleich eine vierte Korrektur zu den drei absichtlich ausgelösten hinzu. `ARGS=netdebug=1 sh tools/netztest.sh` zeigte im Arbeitszweig und separat auf dem unveränderten `entwicklung` bei `a35db14` jeweils die Folge `flora.gone`, `settlement.people`, `miracles.power`, erneut `flora.gone`. Beide Flora-Vergleiche meldeten jeweils 344 gegen 343 Einträge. Ob zweimal dieselbe Pflanze betroffen war, ist damit offen. Für die Eingrenzung wären die abweichenden Pflanzennummern vor und nach `flora.load_state` hilfreich. Die Netz- und Simulationsmodule blieben unverändert.

- `res://tools/bond_review.tscn` mit `--fixed-fps 30`, eigenem `OMG_DATA` und `post=1` prüft die vier Gesten samt Setzen und Lösen des Pflocks. Mit und ohne `calm=1 hud=1` folgte Brumm 4,25 Meter. Am Ende war die Leine frei und genau ein Wachauftrag lag vor.
- `remote=1 tone=1` stellt zwei aufeinanderfolgende Positionen einer zweiten Hand im lokalen Spiel. Der Griff blieb bei der dargestellten Hand, als das neue Paket 1,64 Meter vor ihr lag. Das ist eine eigene Bildprobe, der Netztest läuft separat ohne Bild.
- `acts=1 all=1` durchläuft die 40 Taten und prüft Haltung und Maulposition. Verwandte Taten teilen Grundbewegungen. `res://tools/world_review.tscn` mit `marks=1` zeigt drei Varianten der Warnungen, `seasons=1` zeigt den Jahreslauf. Die JPEG-Proben sind 1280 × 720 groß und jeweils unter 250 KB.

## Offen für die nächste Runde

- Bei Holz und Stein folgt die Last weiterhin dem bestehenden Maulpunkt. Ein größenabhängiger Wechsel unter den Arm würde auch die Position des physischen Objekts ändern. Das braucht eine Abstimmung mit Claude. Für das Bellen gibt es bisher die Bewegung, keine neue Tonaufnahme.
- Für den Dorfalarm fehlen die sichtbare Person an der Glocke, zeigende Bewohner, aufflammende Fackeln und zufallende Türen. Der bestehende Glockenton bleibt erhalten.
- Der Kalender liegt bei Claude. Weitere Aufgaben sind Dorf- und Wildtiere, Ausrüstung der Verteidiger und Humpeln, die zwölf Kopfbilder, Landschaftstiefe, Laub, Wasser, übrige Gebäudemodelle und der Auftritt beim Gesinnungswechsel.

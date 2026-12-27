# OH MY GODS! · Leben ins Dorf

Spielbare Fassung vom 27. Dezember 2026 für Godot 4.8. Arbeitszweig `feature/leben-im-dorf`, geprüft auf `965f1b9` aus `origin/entwicklung`. [Auftrag](auftrag-astra-2.md) · [Runde eins](astra-1.md)

[![Zwei Händler mit ihrem Esel und einer Obstladung auf dem Weg aus dem Dorf](dorfgespann.jpg)](dorfgespann.jpg)

Mit `titel.cmd dorf` beginnt eine Partie im eigenen Profil. Der Dorfplatz, die Felder und die Wege aus dem Dorf lohnen sich aus der Nähe. Die Bildproben unten stammen aus Godot. Die Gruppen vor dem Brunnen sind für den Vergleich aufgestellt. Die Reisebilder folgen echten Händlern und einem ausgesandten Kundschafter.

| [Dorfplatz mit Oberfläche](dorfansicht.jpg) | [Bewohner im Größenvergleich](dorfbewohner.jpg) |
|---|---|
| ![Dorfansicht aus der Spielkamera](dorfansicht.jpg) | ![Kinder und Erwachsene am Brunnen](dorfbewohner.jpg) |

## 0 · Beim Spieltest aufgefallen

| Vorher | Jetzt |
|---|---|
| [![Pip mit dunklen Augenringen](pip.jpg)](pip.jpg) | [![Pip mit weißem Flaum](pipweiss.jpg)](pipweiss.jpg) |
| [![Alter Abend](abend_alt.jpg)](abend_alt.jpg) | [![Abendlicht bei gleicher Uhrzeit](abend_neu.jpg)](abend_neu.jpg) |

Pip behält die neue Gesichtsform, seine Augen liegen in hellerem Flaum. Der Stern auf der Aufgabentafel folgt der kontrastgeprüften Schriftfarbe. Die Abendsonne bleibt warm, die Schatten bleiben lesbar. Das kleine Feuer bewegt die Flammen direkt über den Kohlen. Zwei [Feuerschalen](feuerschale.jpg) am Tempel folgen der Höhe der Stufen. Die großen Partikelbrände bleiben für brennende Häuser und Bäume reserviert. Der Brunnen hat Kalkadern, eine dunklere Wasserlinie und laufende Wellen.

| [Lagerfeuer](lagerfeuer.jpg) | [Platzbrunnen am Vormittag](wasserlauf.jpg) |
|---|---|
| ![Lagerfeuer](lagerfeuer.jpg) | ![Brunnen](wasserlauf.jpg) |

## 1 · Bewohner

| [Feld, Steinbruch und Werkbank](handgriffe.jpg) | [Korb, Balken und Bruchstein](traeger.jpg) |
|---|---|
| ![Die Hiebe der drei Berufe](handgriffe.jpg) | ![Drei Lasten](traeger.jpg) |
| [Predigt, Speer und Schöpfeimer](berufe.jpg) | [Kampf, Flucht und Hochheben](flucht.jpg) |
| ![Die drei Haltungen](berufe.jpg) | ![Die drei Reaktionen](flucht.jpg) |

Die elf gewünschten Bewegungen belegen die Plätze 16 bis 26. Dazu kommen Strampeln, Axtschwung, Bauhammer und zwei Haltungen für den Kundschafter. Damit sind **alle 32 Plätze** der Bewegungstextur belegt. Der Sprung spielender Kinder bleibt auf Platz 13. Für festgehaltene Einzelpersonen gibt es einen getrennten Ablauf. Der Bauer hackt, mäht und wirft Saat aus. Schrittweite, Tragephase, Beruf und Ware stammen aus dem Spiel. Die Arme folgen dem Griff der Werkzeuge. Kinder und Alte haben eigene Haltungen, beim Anhalten wird zwischen den Bewegungen überblendet.

Die Werkzeuge und Lasten teilen sich das Netz und den Zeichenaufruf der Figur. Es bleiben drei Körperformen mit je drei Detailstufen. Der dritte Kanal von `CUSTOM0` wählt das Gerät, Gelenk 23 den Griff. Die Bewegungstextur hat 1.384 Zeilen und 24 Gelenke. Die ersten 16 Bewegungen lassen sich mit der vorhandenen Pipeline neu einlesen. Nur die Erweiterungen neu zu backen geht mit `sh tools/godot.sh --headless -s res://tools/crowd_bake.gd -- extend`.

## 2 · Reisen und Entdeckungen

| [Aufbruch](tagwandern.jpg) | [Nachtlicht](nachtwandern.jpg) |
|---|---|
| ![Rucksack und Decke](tagwandern.jpg) | ![Laterne am Stab](nachtwandern.jpg) |
| [Holzladung](holzfuhre.jpg) | [Steinladung](steinfuhre.jpg) |
| ![Karren mit Stämmen](holzfuhre.jpg) | ![Karren mit Quadern](steinfuhre.jpg) |

Räder und Esel nutzen die gefahrenen Meter. Beim Warentausch ändert sich die Ladung. An den Schnittstellen in `journeys.gd`, `discovery.gd` und `gang.gd` ist ausschließlich die Darstellung ergänzt. Handel, Wegwahl, Entdeckungsregeln, Netz und Spielstände blieben unverändert.

[![Die Siedler kommen mit dem Segler auf die Insel](siedlerboot.jpg)](siedlerboot.jpg)

| [Passagiere am Bug](schiffsdeck.jpg) | [Bugwelle und Kielwasser](bugwelle.jpg) |
|---|---|
| ![Zwei Erwachsene an Bord](schiffsdeck.jpg) | ![Schiffer und Schaumspur](bugwelle.jpg) |
| [Wegelagerer mit Kapuzen und Knüppeln](kapuzen.jpg) | [Rückweg mit der Beute](beute.jpg) |
| ![Hinweg](kapuzen.jpg) | ![Heimweg](beute.jpg) |
| [Eigenes Wunder mit rosa Sonne](sonnensiegel.jpg) | [Eigenes Wunder mit blauer Pfote](pfotensiegel.jpg) |
| ![Sonne auf dem Platz](sonnensiegel.jpg) | ![Pfote auf dem Platz](pfotensiegel.jpg) |

Der Schiffer bleibt an Bord. Die beiden Erwachsenen am Bug verschwinden beim Anlegen, wenn das Spiel die Familie im Dorf aufnimmt. Die Kinderzahl wird erst dann ausgewürfelt. Die Schaumspur folgt der Fahrt und läuft beim Anlegen aus. Bei reduzierter Bewegung schaukelt der Rumpf nicht und das Schaummuster bleibt fest.

Wegelagerer tragen ein eigenes Gewand mit Kapuze, Flicken und Gesichtstuch. Sobald sie die Beute in beide Hände nehmen, wird der Knüppel ausgeblendet. Die drei Figuren vor dem Brunnen sind für den Vergleich aufgestellt. Im Spiel waren die Gruppen auch beim Überfall und auf dem Rückweg zu sehen.

Eigene Wunder übernehmen die Farbe der Werkstatt für Siegel und Licht. Beim ersten eigenen Wunder zeichnet Godot die 16 Zeichen der Werkstatt einmal auf eine geteilte Textur. Das gewählte Zeichen erscheint auf dem Boden innerhalb des Rings. Für die Beispiele stand die Kamera an derselben Stelle.

[![Boot, Wrack, Standbild, Heiligtum, Gerippe, Lager und beide Truhen](fundorte.jpg)](fundorte.jpg)

Die sieben Fundmodelle behalten die Außenmaße ihrer Vorlagen, da die Zielauswahl diese Maße liest. Das Boot trägt einen höheren Wimpel und ein Ruder am Heck. Die Wolkendecke nutzt am Horizont weiterhin bis zu 18 Suchschritte, nahe am Boden weniger. Beim Aufdecken zeichnet sich eine helle Kante ab. Mit böser Gesinnung wechselt sie ins Rötliche.

| [Heiligtum auf der Insel](inselheiligtum.jpg) | [Lager im Wald](raeuberlager.jpg) |
|---|---|
| ![Heiligtum](inselheiligtum.jpg) | ![Lager](raeuberlager.jpg) |

## 3 · Stätten und Felder

| [Marmor und Gold](tempelgold.jpg) | [Basalt und Glut](tempelglut.jpg) |
|---|---|
| ![Helle Kultstätten](tempelgold.jpg) | ![Dunkle Kultstätten](tempelglut.jpg) |

Der Übergang folgt der örtlichen Gesinnung. Die ersten acht Modelle sind Platzbrunnen, Schöpfbrunnen, Marktstand, Backofen, Schmiede, Mühlenflügel, Altar und Monument. Die Außenmaße aller acht stimmen mit dem bisherigen Stand überein. Für die Mühle bleibt die vorhandene Drehung aus `works.gd` zuständig.

| [Bau bei 72 Prozent](geruest.jpg) | [Fertiges Haus](fertighaus.jpg) |
|---|---|
| ![Gerüst und Balkenstapel](geruest.jpg) | ![Nach dem Aufbau](fertighaus.jpg) |
| [Junge Saat](saat.jpg) | [Reife Ähren](weizen.jpg) |
| ![Saat](saat.jpg) | ![Weizen](weizen.jpg) |

Gerüst und Balkenvorrat hängen am Bauauftrag. Die [Wäsche](waesche.jpg) bewegt sich am Fenster, höchstens acht Schornsteine in Kameranähe rauchen. Die Bewegungsoption beruhigt Wäsche, Ähren und kleine Flammen und schaltet den Schornsteinrauch ab. Feldnummer und Tageszeit wählen vier sichtbare Stufen. Die Vergleichsbilder zeigen dafür dasselbe Feld bei gleichem Licht. Die Ernteberechnung bleibt beim Spiel.

Risse folgen der verbliebenen Festigkeit, Ruß dem Brand. Abgedeckte Stellen im Dach werden als freiliegendes Holz im Material angedeutet. Einzelne Schindeln lösen sich noch nicht aus dem Netz. Die vorhandene Zerstörung ganzer Bauteile bleibt bestehen.

## Prüfung und Leistung

Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, Stufe 2, Startwert 7, 294 Bewohner, VSync aus. Godot meldete für das 1920 × 1080 angeforderte Fenster eine logische Auflösung von 1954 × 1080. Vergleich mit dem aktuellen Ausgangsstand `965f1b9` auf demselben Rechner. Keine weiteren Prüfungen während der Messungen.

| Szene | Basis ms | Jetzt ms | Bilder/s | GPU ms | 99 % ms |
|---|---:|---:|---:|---:|---:|
| Dorf 85 m | 15,2 | 15,9 | 63 | 15,3 | 18,3 |
| Dorf 28 m | 15,8 | 15,6 | 64 | 15,0 | 17,8 |
| Lichtung 70 m | 11,9 | 12,1 | 83 | 11,4 | 15,2 |
| Kreatur 16 m | 16,3 | 16,0 | 62 | 15,3 | 18,9 |
| Sturm 85 m | 14,3 | 14,1 | 71 | 13,2 | 18,5 |

Der gemessene Mehraufwand von 0,7 ms im Dorf und die Änderung von −0,3 ms bei der Kreatur liegen innerhalb des vereinbarten Budgets von 1 ms. Die Werte schwanken zwischen Läufen. Der Grafikspeicher stieg von rund 539 auf 541 bis 542 MB.

Der Wunderlauf zeigt weiterhin einzelne lange Bilder. Jeweils Mittelwert und längstes Bild in Millisekunden bei zwei Durchläufen mit `wunder=1` am Dorf aus 60 m. Beim Feuerball prüft dieses Werkzeug den Einschlag direkt.

| Wunder | 1. Mittel | 1. Spitze | 2. Mittel | 2. Spitze |
|---|---:|---:|---:|---:|
| Ohne Wunder | 15,9 | 18,3 | 17,9 | 35,2 |
| Heilung | 16,0 | 26,5 | 17,8 | 27,5 |
| Regen | 16,8 | 18,7 | 18,8 | 42,7 |
| Nahrung | 16,9 | 37,7 | 19,5 | 49,7 |
| Wald | 17,5 | 19,5 | 18,7 | 33,6 |
| Feuerball | 15,5 | 26,6 | 18,2 | 37,8 |
| Blitz | 18,1 | 38,7 | 18,7 | 36,8 |

Das frühere Maximum von 19 ms ließ sich heute nicht bestätigen. Beim Vergleichslauf mit unverändertem `965f1b9` kam der erste Blitz auf 43,1 ms und das zweite Nahrungswunder auf 37,9 ms. Auf diesem Zweig war das zweite Nahrungswunder mit 49,7 ms das langsamste Bild. Auch der zweite Regen lag mit 42,7 ms über den 29,8 ms der Basis. In einem ersten Lauf vor den letzten Änderungen an den Reisenden war der zweite Blitz mit 41,6 ms die höchste Spitze. Die Ursache der Schwankungen ist offen.

Die Projektprüfung mit `sh tools/pruefen.sh` meldete null fehlerhafte Skripte. `sh tools/test.sh` mit getrennten Prozessen bestand in **18 Gruppen mit 134 Tests und 1.368 Prüfungen**. Die neue Wunderwerkstatt und die Wegelagerer sind dabei. Bei einem zusätzlichen Versuch, alle damaligen 17 Gruppen im selben Prozess auszuführen, meldete Godot fünfmal `slot >= slot_max` beim Aufruf von `events.gd:44` im Altartest. Im getrennten Projektlauf trat das nicht auf. Die Ursache ist offen.

Eine Kopie des Teststands aus der ersten Runde lud mit 296 Bewohnern und 219 Bauten. Nach 600 Takten gab es 305 Bewohner und sieben Funde, davon keinen auf einem Gebäude. Auch erneutes Speichern und Laden funktionierte. Die Sichtweitenprobe verglich alle 294 Bewohner an zwölf Kamerahöhen. Die Bauprobe prüfte das Verschwinden der Gerüste nach Fertigstellung und die Bewegungsoption für Bewohner und Rauch. Ein lokaler Mehrspielertest mit einem Server und zwei Clients bestand mit insgesamt 29 Prüfungen ohne Fehler.

## Bildproben wiederholen

Die Werkzeuge erwarten ein separates `OMG_DATA`. Die folgenden Argumente kommen bei `res://tools/world_review.tscn` hinter `--`.

| Argumente | Aufnahme |
|---|---|
| `village=1` | Derselbe Platz um 9, 19 und 21 Uhr, Brunnen und kleine Feuer |
| `village=1 work=1` | Fünf Gruppen bei der Arbeit und unterwegs |
| `village=1 work=1 movie=1` | Bewegungsprobe mit festem Zeitschritt, vor dem Szenennamen `--write-movie Handwerk.avi --fixed-fps 25` setzen |
| `village=1 trip=1` | Kundschafter am Tag und bei Nacht, drei Ladungen |
| `village=1 trip=1 crew=1` | Wegelagerer, zwei eigene Wunder, Segler und Prüfung nach dem Anlegen |
| `village=1 trip=1 island=1` | Alle Funde in einer aufgedeckten Testwelt |
| `village=1 trip=1 farm=1` | Wachstumsstufen, Bauprobe und Schadensbild |
| `cast=1` | Sichtweiten und Dorfansichten mit HUD und Wunder |

Für die Fahrt eignet sich `sh tools/bild.sh ablauf reise plan="play,zug:1.55,wait:2,look:zug:17:0.65:0.42,shot,sail:0.63,look:boot:23:0.36:-0.8,shot"`. Blender baut das Gespann über `art/handel.py`, die Funde und Stätten über `art/staetten.py`. Ziel ist jeweils `game/assets/models/decor`. Die Herkunft steht in [LIZENZEN.md](../../LIZENZEN.md).

## Offen für die nächste Runde

- **An Claude** · Beim Tempel in der Startwelt mit Startwert 7 beten manche Bewohner auf Geländehöhe innerhalb der Stufen. Die Schalen sind optisch aufgesetzt, die physischen Ziele blieben am bisherigen Ort. Die Wege und die Standhöhe der Bewohner müssten die Tempelstufen berücksichtigen. Vereinzelt laufen Bewohner auch durch den Rand des Platzbrunnens.
- **Stätten** · Die übrigen Rohmodelle und echte Lücken zwischen einzelnen Schindeln stehen noch aus. Die Effekte für Arbeit verwenden gemeinsame Griffhöhen. Ein Werkzeug trifft daher nicht bei jeder Gelände- und Werkbankhöhe exakt die Oberfläche.
- **Kreatur** · Das Absetzen einer Pfote nach dem letzten Laufschritt wurde korrigiert. Die neuen Gesichtsausdrücke, Elementzauber, Aktionsbewegungen und Fellzustände aus Abschnitt 4 bleiben offen.
- **Landschaft** · Abschnitt 5 mit Ufer und Wasserfall, Regenoberflächen, Wald- und Nahrungswundern, weiteren Tieren, Jahreszeiten, Ferndetails sowie Auftritten und Klängen beim Gesinnungswechsel folgt noch.

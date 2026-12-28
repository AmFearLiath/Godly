# OH MY GODS! · Leben im Tal

Fünfte Runde vom 27. Dezember 2026 auf `feature/tiere-und-tal`. Der Zweig enthält `origin/entwicklung` bis `3bde9ec` mit Kalender und korrigiertem Netztest. [Auftrag](auftrag-astra-5.md) · [Bericht der vierten Runde](astra-4.md) · [Wildtiere einbinden](fauna.md) · [Herkunft der Modelle, Illustrationen und Klänge](../../LIZENZEN.md)

[![Blick vom Markt hinauf zur Terrassenburg und zum Wasserfall](tal5-berg.jpg)](tal5-berg.jpg)

## Im Spiel ausprobieren

Im Arbeitsverzeichnis des Zweigs startet `titel.cmd dorf` eine Partie mit eigenem Datenordner. Auf der Testkarte mit Startwert 7 sieht man vom Platz aus Richtung Berg die Burg links vom Wasserfall. Die Kamera dafür flach halten. Bei hoher Vogelperspektive verdeckt der Nebel unerforschte Gebiete.

| Eingabe über F10 | Im Spiel |
|---|---|
| `tale goat` | Die Ziege auf dem Altar. Über die Meldung öffnet sich die Entscheidung mit dem neuen Kopfbild. |
| `season 2` | Flecken von Restgrün und niedergetretenes Gras im Herbst. |
| `season 3` | Vereiste Ufer, leere Blumenkästen, bereifte Stauden und das Winterzeichen bei der Uhr. |
| `alignment 1` und `alignment -1` | Beim Überschreiten der Schwelle erscheint das passende Siegel mit einem eigenen Klang. |

## Was aus Runde 4 noch offen war

Brumm bellt bei der Jagd. Die Last sitzt je nach Größe im Maul oder am Vorderlauf. Der Pflock hat eine matte Holzoberfläche. Das Dorf reagiert auf einen Angriff. Die Tiere, die zwölf Kopfbilder, die Landschaft und der Auftritt beim Gesinnungswechsel sind unten dokumentiert.

| Kleiner Stein | Größerer Stein | Baum |
|---|---|---|
| ![Stein an der Schnauze](tal5-klein.jpg) | ![Fels unter dem Vorderlauf](tal5-stein.jpg) | ![Baum an Brumms Seite](tal5-ast.jpg) |

Die Oberflächen der weiteren Werkstätten, Geräte, Ställe und Marktstände aus dem Stättensatz verwenden die Materialien der Dorfhäuser. Die Blumen im Fass sind neu aufgebaut. Bei gedeckten Ziegeldächern verschwindet mit zunehmendem Schaden jeweils eine ganze Schindel. Die Zuordnung entsteht einmal aus den zusammenhängenden Flächen des importierten Bauteils. Der Zustand verändert weder Bauplan noch Kollision. Die Probe legt den sichtbaren Schaden gezielt auf zehn Dachflächen.

| Vorher | Mit Schäden |
|---|---|
| ![Geschlossene Ziegelreihen](tal5-dach.jpg) | ![Einzeln fehlende Schindeln](tal5-schaden.jpg) |

## Tiere und Geschichten

Die Wildtiere liegen seit `a484f1d` für die Simulation bereit. [Dateipfade, Clips, Bewegungszeiten und Beispielcode](fauna.md) sind separat beschrieben. Das Gruppenbild stellt die drei Tiere zur Kontrolle auf dem Platz auf. Wo sie in einer Partie leben, wie sie sich verhalten und wie die Welt darauf reagiert, gehört zu Claudes Simulation.

| Hirsch, Reh und heulender Wolf | Dorfweide |
|---|---|
| ![Wildtiere in der Größenprobe](tal5-wild.jpg) | ![Kühe und Schafe am Dorfrand](tal5-weide.jpg) |

Pro Dorf sucht die Kulisse freie Flächen für zwei Kühe und vier Schafe sowie Wege für zwei Hunde und zwei Katzen. [Eine Katze auf dem Pflaster](tal5-katze.jpg). Ein Wunder in der Nähe scheucht den Schwarm auf. Möwen erscheinen am Wasser. Die Dorfkulisse hat keinen Bestand im Spielstand.

Die [zwölf Illustrationen](../../game/assets/ui/tales) liegen in 1024 × 384 vor. Das bestehende Entscheidungsfenster lädt sie über die Kennung der Geschichte. Die Bilder enthalten keine Schrift und funktionieren in beiden Sprachen.

[![Die Ziege auf dem Altar im Entscheidungsfenster](tal5-ziege.jpg)](tal5-ziege.jpg)

## Alarm und Dorfnot

Bei Gefahr zieht ein Bewohner am Glockenseil, Nachbarn zeigen zum Gefahrenort, an bis zu sechs Eingängen brennen Fackeln und Türflügel drehen um ihre Scharniere. Die vorhandene Schlagbewegung führt Mistgabel, Dreschflegel oder Fackel und einen Topfdeckel als Schild. Zum Staub kommen Funken. Beim Sieg jubeln die Leute am Kampfplatz.

| Glocke am Marktrand | Ausrüstung in der Nahprobe |
|---|---|
| ![Glöckner am Seil](tal5-glocke.jpg) | ![Drei Verteidiger mit Topfdeckeln](tal5-wehr.jpg) |

Die Simulation meldet Niederlagen des Trupps. Für den [Rückweg](tal5-flucht.jpg) schont deshalb die erste sichtbare Figur des geschlagenen Trupps ein Bein. Die Darstellung kennt keinen individuellen Treffer. In der Probe mit fünf Verteidigern wurden nach einem verkürzten Kampf der Jubel und genau ein humpelnder Räuber gemessen. Eine Flucht vor Brumm allein löste kein Humpeln aus.

Bei Holzmangel bleiben die Schornsteine kalt. Die Leute ziehen die Schultern hoch und reiben sich die Hände. Bei Hunger beugen sie sich vor und halten den Bauch. Die Darstellung priorisiert einen nahen Alarm vor Not und bei gleichzeitiger Not Kälte vor Hunger. Sie zeigt die Gesten jeweils für den nächstgelegenen betroffenen Ort im Kamerabereich.

| Ohne Brennholz | Ohne Vorräte |
|---|---|
| ![Frieren](tal5-not.jpg) | ![Hunger](tal5-hunger.jpg) |

## Blick ins Tal

Burg, Terrassen, [Ruine](tal5-ruine.jpg) und Brücke folgen beim Laden dem Höhenfeld um das Startdorf. Wo die Senke oder die Auflager fehlen, entfällt die Brücke. Jedes Ensemble besteht aus einem Netz ohne Kollisionskörper. Die Kulisse blendet zwischen 89 und 54 Metern aus. Die Bauten sind keine Reiseziele und die Brücke ist kein Weg. Ufer und Wasserfall folgen den vorhandenen Gewässern. Die zusätzlichen kleinen Blattgruppen in den Kronen erscheinen nur innerhalb von 32 Metern.

| Steinbögen | Wasserfall mit Gischt |
|---|---|
| ![Brücke über dem Bach](tal5-bogen.jpg) | ![Gischt an der Felswand](tal5-fall.jpg) |
| ![Uferschaum im Sommer](tal5-sommer.jpg) | ![Derselbe Strand mit Eissaum](tal5-eis.jpg) |

[Regen auf dem Marktplatz](tal5-regen.jpg). Beim Gesinnungswechsel bleiben mit reduzierter Bewegung nur ein sanftes Ein- und Ausblenden und der Ton. Der Kalender wechselt sein Zeichen mit dem Wort für die Jahreszeit.

| Licht | Glut |
|---|---|
| ![Goldflügel und Heiligenschein](tal5-hoch.jpg) | ![Glühende Flügel](tal5-tief.jpg) |

## Leistung

Godot 4.8, Vulkan Forward+, RTX 3060 Laptop, Stufe 2 „Hoch“, 294 Einwohner, Startwert 7. Das Fenster wurde mit 1920 × 1080 gestartet, Godot meldete 1954 × 1080 logische Bildpunkte. Die beiden Fassungen liefen unmittelbar nacheinander mit `stufen=2` und eigenen Datenordnern. Auf dem Rechner war auch bei geschlossenem Spiel GPU-Aktivität messbar.

| Kameraposition | Entwicklung 3bde9ec in Bildern/s | Runde 5 in Bildern/s | Mittel in ms | Längstes Bild in ms | Zeichenaufrufe vorher → nachher |
|---|---:|---:|---:|---:|---:|
| Dorf aus 85 m | 49 | 51 | 19,6 | 24,1 | 2697 → 2013 |
| Dorf aus 28 m | 48 | 51 | 19,6 | 23,6 | 2219 → 1664 |
| Lichtung aus 70 m | 65 | 69 | 14,6 | 16,8 | 1358 → 1127 |
| Brumm aus 16 m | 50 | 54 | 18,5 | 22,5 | 1900 → 1475 |
| Sturm aus 85 m | 57 | 60 | 16,7 | 24,1 | 2634 → 1994 |

Der Vergleich wurde mit `258c130` aufgenommen. Im Dorf aus 85 m fallen rund 25 Prozent der Zeichenaufrufe weg. Die Szene belegt 554 MB Grafikspeicher. Ein früherer Durchlauf vor den einzelnen Dachziegeln ergab im Dorf und bei Brumm je 60 Bilder/s. Die Ergebnisse schwanken. Das Ziel von durchgängig 60 Bildern/s auf „Hoch“ ist offen.

Kleine Dekorationen haben kürzere Sichtweiten und weniger Schattenwürfe. Der Wechsel der Figurenmodelle liegt jetzt bei 14 und 42 Metern. Die Fellschalen sind nach Körperlänge gestaffelt. Auf „Hoch“ teilen sich zwei Schattenbereiche die 4096er Textur. „Sehr hoch“ behält vier Bereiche und die Überblendung. Die Renderauflösung blieb gleich. Nach dem Vergleich wurden Glocke und Fackeln für den Alarm beim Spielstart vorbereitet. Die bis zu sechs Fackeln teilen sich vier Zeichenaufrufe. Der abschließende Lauf mit `d9e345c` ergab in derselben Reihenfolge 51, 51, 68, 54 und 61 Bilder/s.

**Wildtiere** · In der getrennten Messszene lagen die GPU-Mediane ohne und mit 50 animierten Tieren bei 0,771 und 0,869 ms. Der zusätzliche Aufwand von **0,098 ms** liegt unter der Vorgabe von 0,3 ms. Gemessen wurden 400 Bilder pro Zustand und drei zusätzliche Zeichenaufrufe, einer je Art. Wegfindung und Verhalten sind dabei ausgeklammert.

**Jahreslauf** · Der Test `jahr=1` mit `d9e345c` lieferte folgende GPU-Zeiten als Median aus sechs Runden.

| Ansicht | Frühling | Sommer | Herbst | Winter |
|---|---:|---:|---:|---:|
| Dorf aus 85 m | 17,5 ms | 17,4 ms | 17,5 ms | 17,5 ms |
| Lichtung aus 70 m | 13,5 ms | 13,5 ms | 13,6 ms | 13,6 ms |

**Wunder** · Mit `wunder=1 spitzen=1` auf `d9e345c` kamen beim ersten Blitz 136 Szenenknoten hinzu. Vor dem Vorbereiten der Alarmobjekte waren es 176. Im letzten Lauf brauchte das längste Bild beim ersten Blitz 39,5 ms bei Takt 164, in einem früheren Lauf 89,9 ms. Aus diesen Einzelwerten lässt sich keine gesicherte Zeitersparnis ableiten.

| Längstes Bild im Messfenster | Folge 1 | Folge 2 |
|---|---:|---:|
| Ohne neues Wunder | 21,6 ms | 30,9 ms |
| Heilen | 22,0 ms | 26,3 ms |
| Regen | 22,5 ms | 32,1 ms |
| Nahrung | 48,3 ms | 42,9 ms |
| Wald | 23,7 ms | 35,4 ms |
| Feuerball | 26,1 ms | 29,6 ms |
| Blitz | 39,5 ms | 32,7 ms |

Für Claude sind zwei Zeitpunkte interessant. Im Nahrungsfenster verzeichnete die Diagnose bei Takt 116 im Modul `works` 15,87 ms. Bei Takt 236 lagen `miracles` bei 11,43 ms und `settlement` bei 4,41 ms. Das sind Anhaltspunkte für die weitere Messung. An der Berechnung dieser Module wurde nichts geändert.

## Nachstellen und prüfen

Die Werkzeuge verwenden eigene Datenordner über `OMG_DATA`. Die Prüfaufbauten dürfen die Kamera versetzen, Tiere aufstellen und Ereignisse auslösen. Sie laufen ausschließlich in ihren eigenen Szenen. Die Abbildungen zeigen eine Mischung aus regulären Spielansichten und diesen gestellten Proben.

| Szene | Argument hinter `--` | Was geprüft wurde |
|---|---|---|
| `res://tools/fauna_review.tscn` | `bench=1` | 50 Wildtiere und die leere Vergleichsbühne im Wechsel |
| `res://tools/bond_review.tscn` | `cargo=1` | Zwei Steingrößen und ein Baum, Haltepunkt am Maul oder Arm |
| `res://tools/world_review.tscn` | `yard=1` | Vier Hoftierarten, Vogelschwarm und Ziegenfenster |
| dieselbe Szene | `alarm=1` | Drei aufgestellte Verteidiger, Glocke, Tür, Jubel, Kälte und Hunger |
| dieselbe Szene | `band=1` | Echte Route und Dorfverteidigung. Brumm steht abseits, der Kampf endet nach dem ersten Schlag früher. |
| dieselbe Szene | `turn=1` | Beide Gesinnungsschwellen und vier Kalenderzeichen mit und ohne reduzierte Bewegung |
| dieselbe Szene | `view=1` | Landschaft, Größenvergleich, Gras, Regen, Ufer und Wasserfall |
| dieselbe Szene | `roof=1` | Zehn Dachflächen ohne und mit 83 Prozent sichtbarem Schaden, zuletzt im Regen |

Alle sieben GLB-Dateien enthalten je 17 Gelenke, die geforderten fünf Bewegungen und beim Wolf zusätzlich Heulen und Zuschnappen. Die drei neuen Klangdateien liegen als Stereo-PCM mit 48 kHz vor. Alle zwölf Kopfbilder sind 1024 × 384 groß. Die 23 JPEG-Proben sind 1280 × 720 groß und jeweils unter 250 KB.

Die Skriptprüfung `sh tools/pruefen.sh` meldete null fehlerhafte Skripte. `sh tools/test.sh` bestand in allen 22 Gruppen mit 159 Tests und 1753 Prüfungen. Die Kopie des alten Testspielstands lud bei Takt 121 mit 296 Bewohnern und 219 Bauten. Nach 600 weiteren Takten hatte sie 307 Bewohner und sieben Funde, davon keinen auf einem Haus. Erneutes Speichern und Laden gelang. `sh tools/netztest.sh` bestand lokal mit 4 Prüfungen auf dem Server und 14 bzw. 11 auf den beiden Clients ohne ungewollte Abweichung. Nach dem Wechsel auf vorbereitete Fackeln liefen zusätzlich die Skriptprüfung und die beiden grafischen Alarm- und Kampfproben erneut.

## Übergabe

- Für die Wildtiersimulation steht die [Schnittstelle der Tiergruppen](fauna.md) bereit. Modelle und Bewegungen liegen im separaten Commit `a484f1d`.
- Die Dorfwache nutzt die vorhandenen Ereignisse, Warnungen und Meldungen zu Frost und Hunger. Für den einzelnen verwundeten Räuber gibt es keine Personenkennung. Eine genauere Zuordnung wäre mit einer Kennung im Kampfergebnis möglich.
- Die Landschaftsbauten haben eine reine Fernwirkung. Die weiteren Rohmodelle wurden über Materialien und einzelne neue Geometrien überarbeitet. Es gibt keinen kompletten Neubau aller Einzelobjekte aus `art/staetten.py`.
- Die Daten für Geräusche und Bilder liegen lokal im Zweig. Für diese Runde wurden keine Stimmen angelegt. Der Zweig ist für die Übernahme durch Claude vorbereitet.

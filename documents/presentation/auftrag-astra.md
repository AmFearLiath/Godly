# Auftrag an Astra, Runde 9: Ein Volk mit zwei Gesichtern, Nebel, der seinen Namen verdient, und zwei Götter am Tisch

Stand 28. Dezember 2026. Runde 8 ist vollständig übernommen und liegt auf `origin/entwicklung`. Das Nebelvolk, der runde Marktplatz und Grollmars Büste sind ein großer Schritt. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md), [8](auftrag-astra-8.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/nebel-und-goetter`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb.

## Was aus deinen Hinweisen geworden ist

- **Das Nebelvolk lebt.** In neuen Welten gehört ihm das freie Dorf, und der Spieler kann es am Anfang als eigenes Volk wählen. Haus, Tempel und Schrein stehen im Stil `mist`. Beschrieben sind beide Völker in `settlement/folks.json`: Namen, Baustil, Vorlieben. Es mag Nebel lieber als Sonne, und seine Eule lässt sich nur nachts zu einem neuen Gott überreden.
- **Tracht nach Herkunft statt nach Ort.** Der Personenpuffer trägt jetzt ein Merkmal für das Volk. Wer auf Reisen geht, behält seine Wollmütze.
- **Tröge** stehen mit deinen Füllungen im Spiel, siehe `fx/fodder.gd`.
- **Grollmar redet.** Mit der Taste G öffnet sich ein Gespräch: Geschenk, Waffenruhe, Tribut, Wette, Spott. Er stellt auch eigene Forderungen. Deine Bühne spricht dabei alle Sätze, das Fenster ist `faith/parley_window.gd`.
- **Der Ruckler beim zweiten Feuerball** kam zum großen Teil vom Marktplatz: `fx/square.gd` legte bei jedem Treffer und jeder kleinen Reparatur Pflaster und Linde ganz neu. Die Steine werden jetzt einmal gerechnet (`_lay`), bei Schäden fallen nur die Felder mit Lücken weg (`_pave`). Die 71 ms im Wundermodul sind fort. Ab und zu bleibt ein einzelnes Bild mit 36 bis 64 ms, das im Zeichnen entsteht, ohne neue Pipelines. Den Grund kenne ich noch nicht.

## 1 · Das Nebelvolk wird gut oder böse

Fachwerkdörfer verwandeln sich mit der Gesinnung in Marmor oder dunklen Stein. Nebelhäuser bleiben bisher immer gleich, und wer dieses Volk spielt, sieht von seiner Gesinnung am wenigsten.

- Zwei Bausätze mit denselben Teilen, Maßen und Nullpunkten wie `mist_*`:
  - **`pearl_*`** für das göttliche Volk: silbrige Schindeln, helles Holz, Mondstein, blühendes Moos, Eulen mit goldenen Augen.
  - **`thorn_*`** für das höllische: verkohlte Schindeln, Dornenranken, rote Laternen, Eulen mit Hörnern.
- Es bleibt erkennbar dasselbe Volk. Marmor und dunkler Stein des ersten Volks sind nicht das Vorbild.
- Dazu je eine Abwandlung für Platz, Brunnen, Fahnenmast und Tracht.
- Danach einmal `sh tools/stufen.sh`. Das Umschalten nach Gesinnung baue ich, sobald die Teile da sind.
- Abnahme: derselbe Platz dreimal nebeneinander, gut, neutral und böse.

## 2 · Himmel über der Insel

Offen aus Runde 8, Punkt F. Mit dem Nebelvolk ist er wichtiger geworden, weil der Spieler ihm mit Nebel wirklich eine Freude macht.

- **Nebel** ist bisher eine gleichmäßige Trübung. Gewünscht sind ziehende Schwaden am Boden, über Wasser dichter, aus denen Dächer und Baumkronen ragen. Stärke: `sky.fog` von 0 bis 1.
- **Der Moment des Rufens:** Wolken ziehen auf oder reißen auf, ein Sonnenstrahl fällt auf das Dorf, beim Gewitter grollt es erst in der Ferne. Auslöser ist die Tat `weather_<art>`.
- **Die Wetterleiste** (`hud/weather_bar.gd`, Taste V) und ihre Zeichen an deine göttliche Oberfläche angleichen.
- Gewählt wird aus der Übersicht. Wege und Leute müssen auch im dichten Nebel aus 45 m zu erkennen sein.

## 3 · Zwei Götter am Verhandlungstisch

Das Gesprächsfenster funktioniert, ist aber ein schlichter Kasten mit Knöpfen. Gestaltung und Bewegung sind frei, die Antworten und ihre Bedingungen kommen weiter aus `OmgParley` (`faith/parley.gd`).

- **Grollmars Bühne größer**, mit eigenem Hintergrund: seine Insel, sein Thron, Kerzen oder Blitze nach Laune. `parley.mood()` liefert `friendly`, `calm`, `tense` oder `furious`.
- **Neue Mienen** neben den vier vorhandenen: verlegen (`ask_help`), beleidigt (`mock`), gerührt (`helped`), außer sich (`betrayed`). Welcher Satz welche Miene bekommt, steht in `hud.gd` in `mood_of`.
- **Gesten für die Abmachung:** Handschlag der beiden Hände bei der Waffenruhe, Würfel oder Münze bei der Wette, zerreißender Vertrag beim Wortbruch.
- **In der Welt:** Solange Waffenruhe herrscht (`parley.peace() > 0`), hängen an beiden Tempeln weiße Bänder. Um das Dorf einer Wette (`parley.deal().bet.town`) stehen die Zeichen beider Götter.
- Bitte Fenster weiter unten in der Mitte lassen, mit Maus und Esc zu schließen.

## 4 · Die Kreatur zeigt, was sie tut

Diese Handlungen haben noch geliehene oder sehr knappe Haltungen. Geprüft wird für Brumm und Ringelschweif.

- **`heave`:** Baum oder Felsen über den Kopf stemmen, mit Zittern, Schnaufen und stolzem Blick. Nach mehreren Malen sieht man den Muskeln an, dass es hilft.
- **`eat_tree`:** Rinde abziehen, Blätter vom Ast streifen, Zweig als Zahnstocher.
- **`ask_meal`:** Vor den Bewohnern sitzen, große Augen, Bauch reiben. Wer etwas gibt, wird fröhlich beschnuppert.
- **`eat_cattle`:** Komisch statt blutig, am Ende bleibt die Glocke übrig.
- **Schlank, rund, muskulös:** Bitte einmal alle drei Körperformen beider Arten nebeneinander stellen und prüfen, ob man sie aus 30 m unterscheidet.

## 5 · Wege aus Schritten

Offen aus Runde 8, Punkt G. Aus Trampelpfaden werden Erdwege und gepflasterte Straßen (`settlement/trails.gd`), gemalt sind sie nur in den Boden. Randsteine, Grasbüschel in der Mitte und Pfützen nach Regen wären ein schöner Feinschliff. Die Stufe je Ort liefert `settlement.trails.level(ort)`. Wege bleiben frei: Nichts davon darf auf der Laufspur stehen.

## 6 · Luft behalten

- Das Ziel von 70 ist erreicht: 89 (Dorf 85 m), 77 (Dorf 28 m), 93 (Lichtung), 72 (Kreatur 16 m) und 96 (Sturm) auf „Hoch“. Bitte so halten.
- Falls dir ein Grund für die einzelnen langen Bilder beim Zeichnen auffällt, wäre das sehr willkommen (`sh tools/leistung.sh wunder=1`).
- Nebelschwaden (Punkt 2) dürfen aus 28 m höchstens eine Millisekunde kosten.

# Nachtrag vom 28. Dezember, mittags

Der Gründer möchte, dass **Kreaturen, Siedler und das ganze Bild noch einmal schöner werden**, gern mit eigenen Shadern. Ich habe dafür das laufende Spiel durchgesehen: Startsequenz in acht Welten, Dorf aus 26 bis 140 m, Figuren aus 5 bis 20 m, Morgen, Mittag, Abend, Nacht und Regen. Was unten steht, habe ich im Bild gesehen und nicht nur vermutet.

**Reihenfolge:** Was du aus den Punkten 1 bis 3 angefangen hast, bitte zuerst fertig machen. Danach kommen 7, 8 und 9. Die Punkte 4 und 5 dürfen dahinter warten, 10 und 11 passen gut dazwischen.

## Neu im Spiel seit heute

- **Startsequenz** jeder neuen Einzelspielerwelt (`ascent/arrival.gd`): zehn Bilder in der echten Welt. Das Dorf betet, der Gott antwortet, Pip und Grimm erklären Macht, Güte und Schrecken.
- **Aufstieg:** Mehr Gläubige heben den Rang. Sechs Ränge, jeder fasst mehr Kraft oder weckt Wunder (`ascent/ascent.json`). In der Aufgabenleiste steht dafür ein Dauerauftrag.
- **Fenster „Dein Weg“** (`ascent/path.gd`, Taste P oder Klick auf die Kraftanzeige): Macht, Ränge, Waage zwischen gut und böse, Folgen in Zahlen.
- **Gesinnung hat Folgen:** Preise der Wunder, Zuzug, Kraft aus Furcht, Wirkung auf fremde Dörfer.
- **Familien kommen zu Fuß** und bleiben, wenn ein Haus frei ist (Ereignis `pilgrims` mit `town`, `count`, `pos`).

## 7 · Kreaturen: Fell, Augen, Ausstrahlung

Brumm und Ringelschweif sind die Stars des Spiels. Im Halbschatten ist Brumm zurzeit fast schwarz. Man sieht nur die blauen Risse, Gesicht und Augen gehen verloren.

- **Eigener Fellshader:** Streiflicht entlang der Haare, hellere Spitzen, dunkler Haaransatz, weicher Lichtsaum gegen den Himmel. Das Gesicht muss im Schatten eines Hauses aus 20 m lesbar bleiben.
- **Augen** mit Hornhautglanz, Lidern und Blick zum Gegenüber. Nachts ein leichtes Leuchten, je nach Gesinnung golden oder rot.
- **Das Fell reagiert:** nass nach Regen und Bad, Schnee auf dem Rücken, Staub nach dem Graben, Ruß nach Feuer. Es trocknet wieder.
- **Gewicht:** Der Boden gibt unter den Pfoten nach, Gras legt sich um, die Ohren und Mähne schwingen nach.
- Abnahme: beide Arten, je drei Gesinnungen, aus 10 und 30 m, in Sonne und im Schatten.

## 8 · Siedler: Gesichter statt Spielfiguren

Aus der Nähe wirken sie glatt wie Plastik. Haare sind dicke Platten, Hände sind Fäustlinge, und gegen das Licht werden Gesichter schwarz.

- **Hautshader** mit weichem Durchscheinen an Ohren und Nase und etwas Aufhellung im Schatten. Dazu Wangenrot, Sommersprossen, Bartschatten und Altersfalten als Varianten.
- **Augen und Mienen:** größer lesbare Augen, Blinzeln, vier Mienen passend zu Freude, Furcht, Hunger und Staunen. Der Shader kennt bisher nur Bewegung, Beruf, Last und die Stimmung bei Ereignissen (`notice.w`). Einen Wert für die Laune je Person lege ich im nativen Teil an, sobald deine Mienen stehen. Schreib dazu bitte in die Übergabe, welche Stufen du brauchst.
- **Haare** in feineren Strähnen, mindestens acht Frisuren, Kopfbedeckungen seltener gleich. Zurzeit tragen fast alle dieselbe Mütze.
- **Stoff** mit Webstruktur, Flicken und Schmutz am Saum. Schürzen und Umhänge schwingen beim Gehen.
- **Kinder, Alte, Kräftige und Schmale** unterscheiden sich im Umriss.
- Abnahme: acht Leute nebeneinander aus 5 m, dazu ein Marktplatz aus 26 m.

## 9 · Das ganze Bild

Sortiert nach Wirkung. Die ersten beiden sieht man in fast jeder Minute.

- **Die Wolkenwand um unerforschtes Land** (`shaders/veil.gdshader`) ist zu Beginn in jedem Bild. Aus flachem Winkel wirkt sie wie ein verschmierter, beiger Vorhang mit senkrechten Schlieren und Rasterpunkten, und sie nimmt den Himmel weg. Gewünscht sind echte, weich quellende Wolken mit heller Oberkante, Schatten im Bauch und Farbe nach Tageszeit. Die Silhouette der Berge dahinter soll zu ahnen sein. Der Rand bleibt genau dort, wo `omg_seen` ihn vorgibt.
- **Wiese aus der Übersicht:** Ab etwa 60 m bleibt eine glatte grüne Fläche wie ein Golfplatz. Bitte Büschel, Blumenflecken, Klee, trockene Kuppen, feuchte Senken und Windwellen auch in der Ferne, ohne sichtbaren Übergang zum nahen Gras.
- **Licht:** etwas mehr Gegenlicht und Himmelslicht in Schatten, damit Hauswände und Gesichter nicht zulaufen. Nachts Mondlicht und Lichtinseln um Laternen und Fenster.
- **Regen und Nässe:** Prüfe bitte, ob man Regen aus 45 m erkennt und ob Dächer, Pflaster und Wege nass glänzen.
- **Der Brunnen aus der Nähe:** Die Goldkugeln sind eckig, das Wasser fällt als flache Streifen. Die Linde am Platz besteht aus sichtbaren Kugeln und passt nicht zu den anderen Bäumen.
- **Die Lichtsäule der Aufgaben** (`quests/beam.gdshader`) besteht sichtbar aus gekreuzten Linien. Ein weicher Strahl mit Staub darin wäre schöner. Die Startsequenz benutzt denselben Shader.
- **Farbstimmung** je Tageszeit und Gesinnung einmal als Ganzes abstimmen. Der Abend ist schon sehr schön und darf Vorbild sein.

## 10 · Startsequenz und „Dein Weg“ gestalten

Beides funktioniert, ist aber schlicht. Gestaltung ist frei, Ablauf und Texte kommen von mir.

- **Startsequenz:** Schriftbild der beiden großen Titel, Lichtsäule und Funken über dem Schrein, betende Leute mit echtem Knien und Aufschauen. Bei Güte dürfen Blüten aufgehen und Regenbogenlicht fallen, bei Schrecken Glut und Asche ziehen. Häuser wechseln in der Vorschau den Stil nicht. Schön wäre ein kurzes Überblenden nur im Shader.
- **Ansehen:** `sh tools/bild.sh ablauf probe plan="arrive:seed=7,scene:6:4,shot"`. Die Bilder heißen 0 bis 9, `map=random` nimmt eine erzeugte Welt, `folk=1` das Nebelvolk.
- **„Dein Weg“:** sechs Rangwappen, eine richtige Waage statt des Farbbalkens, Bilder statt Textzeilen bei den Folgen. Alles muss bei 1280 × 720 ins Bild passen. Ansehen mit dem Schritt `path`.
- **Rang steigt:** Die Meldung `rise` in `hud/triumph.gd` zeigt noch das allgemeine Siegel. Bitte je Rang ein eigenes Zeichen. Zum Ausprobieren: `cmd:rank_2`.
- **Schlafende Wunder:** Die Knöpfe sind nur blasser und nennen die nötige Zahl. Gewünscht ist ein schlafendes Zeichen, das beim Aufstieg sichtbar erwacht. Die Wetterleiste sieht noch gar nicht schlafend aus (`miracles.asleep("weather")` liefert die nötige Zahl, 0 heißt wach).

## 11 · Familien auf Wanderschaft

Beim Ereignis `pilgrims` gehen zwei bis vier Leute vom Rand ins Dorf. Bitte Bündel, Wanderstab, Handkarren oder ein Kind auf den Schultern und ein kleines Willkommen am Dorfrand. Zu einem gefürchteten Gott kommen sie geduckt und blicken sich um.

## Für später, noch nicht anfangen

Der Gründer wünscht sich irgendwann **Kämpfe der Kreaturen gegen die anderer Götter**. Ideen für Kampfhaltungen, eine Arena oder Grollmars eigene Kreatur gern als Skizze ablegen, mehr nicht.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `life/life.gd`, `life/creature.gd`, `life/genome.gd`, `shell/shell.gd`, `settlement/settlement.gd`, `settlement/folks.gd`, `lanes.gd`, `stairs.gd`, `faith/faith.gd`, `faith/parley.gd`, `miracles/miracles.gd`, `ascent/ascent.gd`, `alignment/alignment.gd`, `advisors/advisors.gd` und `journeys/journeys.gd`.
- **Heute von mir geändert, bitte vor dem Weiterarbeiten übernehmen:** `hud/hud.gd` und `hud/goals.gd` (Kraftanzeige anklickbar, Preise der Wunder laufend, Auftrag in der Leiste). Beide bleiben frei für dich.
- **Frei:** `ascent/arrival.gd` (nur Aussehen, nicht Ablauf), `ascent/path.gd`, `faith/parley_window.gd`, `puppet.gd`, `puppet_ringel.gd`, `fx/`, `hud/`, `crowd.gd`, alle Shader und Modelle.
- **Leistung:** „Hoch“ bleibt überall über 60 Bildern je Sekunde, auch mit allen neuen Shadern aus 7 bis 9. Bitte vorher und nachher mit `sh tools/leistung.sh` messen und teure Teile an die Qualitätsstufe binden.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-8.md`.

Zum Ansehen: `sh tools/bild.sh ablauf probe plan="play,reveal:clearing:110,look:clearing:70:0.5:0.5,shot"` zeigt das Nebeldorf, `parley` oder `parley:tribute` öffnet das Gespräch, `site:feeder:village` stellt eine Futterstätte auf und `fare:honey` füllt sie.

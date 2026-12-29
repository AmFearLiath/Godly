# 17 · Tests und Leistung

## Tests

| Aufruf | Prüft | Letztes Ergebnis (28.12.2026) |
|---|---|---|
| `sh tools/pruefen.sh` | alle Skripte übersetzen | 0 Fehler |
| `sh tools/test.sh` | 42 Reihen, je eigener Prozess; eine Reihe ohne Ergebnis (Zeit abgelaufen, Absturz) zählt als Fehler | alle bestanden, Zahlen unten |
| `sh tools/atelier_test.sh` | Studio: Anschluss, gleiche Welt zweimal im selben Prozess, Rechenkern der Glaskugel, Gegenprobe zur Inhaltsprüfung | 3 Reihen, 186 Prüfungen, 0 Fehler |
| `sh tools/netztest.sh` | Server und zwei Clients als echte Prozesse, `LAG=80` verzögert Pakete, `ARGS="drag=9000"` stellt langsame Rechner nach | 30 Prüfungen, 0 Fehler |
| `sh tools/bild.sh ablauf <name> plan=…` | echter Spielablauf mit echter Mauseingabe, Bild nach `proben/` | von Hand angesehen |
| `sh tools/bild.sh studio <name> body=teile kinds=…` | Übersicht einzelner Modelle und Gebäude | von Hand angesehen |
| `sh tools/leistung.sh` | Bildzeiten je Qualitätsstufe | Tabelle unten |

| Reihe | Inhalt | Tests | Prüfungen |
|---|---|---|---|
| core | Kern, Ereignisse, Einstellungen, Zufall, Spielstände | 12 | 66 |
| content | Inhaltsschicht: alle Kataloge gegen ihre Beschreibung, Fehlerarten, Entwürfe, Format | 9 | 560 |
| texts | Sprachen vollständig, Platzhalter gleich, keine festen Texte, Beraterzeilen | 3 | 614 |
| population | Alltag, Familien, Legenden, 30 Tage Überleben, Wunder ohne Stillstand, Last, alte Spielstände, weiche Bewegungsübergänge | 10 | 38 |
| world | Gelände, Pflanzen, Verteilung der Bewohner, Stand auf Stufen, Zerstörung, Reparatur, Kosten, Felsen rund ums Dorf | 16 | 96 |
| life | Genetik, Lernen, Aufträge, Leben in der Welt, ausgewachsene Kreatur, Umweg um Häuser, Körper nach Haltung, Aufgeben unerreichbarer Ziele | 18 | 129 |
| species | Neigungen beider Arten, gewählte Art in der Welt, Paarung nur unter sich, Ei der Ahnen, Speichern, Entscheidungen unabhängig vom Zittern der Physik | 5 | 42 |
| divine | Glaube, Wunder, Verbindungen, Zauberkunst der Kreatur, Gesinnung | 13 | 42 |
| shared | Rechte, Plausibilität, zwei Hände, Streicheln und Schlagen | 4 | 66 |
| repeat | Weiterspielen, Berichtigen und Laden ergeben dieselbe Welt, auch mitten in Überfall und Begebenheit, mit angebundenem Tier, beiden Kreaturenarten, Wölfen auf dem Weg ins Dorf und einer Schlange, die ein Zeichen bekommt | 1 | 96 |
| faith | Glaube je Dorf, gegnerischer Gott, Überfall | 5 | 15 |
| quests | Aufgaben, Entscheidungen, Bauplätze, Eier | 11 | 61 |
| land | Landformung, Kosten, Rückgängig, Wege und Bauten | 5 | 33 |
| worlds | erzeugte Inseln, Regeln, Austauschcode, kleiner Start, Prüfsumme je Fassung | 6 | 63 |
| works | jede Stätte steht stabil, Bedarf, Zuschläge, Nutzungen, Kreaturenstätten, Speichern | 12 | 258 |
| journeys | Umzüge zu Fuß, Boot mit Anfahrt und Abfahrt, Händlerkarren, Verlust durch Blitz, Speichern | 5 | 24 |
| discovery | Verdeckte Karte, Wunder nur bei Sicht, Kundschafter hin und zurück, Wachturm, Regel, Speichern | 8 | 24 |
| finds | Lage der Funde, Folgen jeder Wahl, Raubzug, Gegenwehr mit Sieg und Niederlage, Beute zurückholen, Hinterhalt, Vertreiben, Jäger bei Nacht, Speichern, ältere Stände | 10 | 62 |
| lift | Kreatur heben, tragen, absetzen, werfen, Losstrampeln, Wink an einer Stätte | 5 | 22 |
| forge | Bausteine, eigene Wunder, Preise, Austauschcode, unsinnige Angaben, Werkstatt | 5 | 54 |
| tales | Daten und Texte vollständig, jede Antwort gespielt, Folgen später, Frist, zu wenig Vorräte, Reise und Rückkehr, Speichern, Regel | 6 | 231 |
| leash | führen, anbinden, loslassen, Auftrag außer Reichweite, Wegelagerer jagen, Wachhund am Pflock, Speichern | 5 | 28 |
| alerts | Hinweise auf Wegelagerer, Kampf, Beute, Brand, Begebenheit, Auftrag und Überfall, Ende jeder Meldung, Laden | 3 | 27 |
| year | Kalender, Ernte, Heizen, Frieren ohne Tote, Hunger, Dank für Hilfe, Vorsorge, Welt ohne Jahreszeiten | 7 | 34 |
| wild | ein Jahr ohne Spieler, Flucht, Überfall der Wölfe bei Tag und bei Nacht, jagende Kreatur, Tier in der Hand, Blitz, Regeln, Speichern, ältere Stände, Rudel meiden den Fluss | 10 | 42 |
| hunt | Jagdhütte: Beute heimbringen, Schonung, Winter mit und ohne Hütte, Felle, Wecken bei Wölfen, liegende Tiere holen, Speichern, ältere Stände | 10 | 37 |
| bridge | über die Brücke statt durchs Wasser auf drei Inseln, Karren, Wild, beschädigte Brücke, Laden, niemand bleibt an Steilstellen stecken, Wege schließen an beiden Enden an | 6 | 36 |
| lanes | höchstens vier Arme je Kreuzung, nichts steht oder wächst auf Wegen, Wege schlängeln sich, alle Häuser erreichbar, Dorf wächst mit neuen Gassen, Treppen nur am Steilhang, Füße auf den Stufen, Trampelpfade werden zu Straßen und wachsen wieder zu, Speichern, ältere Stände | 8 | 62 |
| farm | Wachstum und Ernte, Regen, Feuer, Nahrungswunder, Fraß, alte Felder, ausgewogener Ertrag | 5 | 18 |
| diet | Kost nach Gesinnung, Menschen nur für böse Tiere, Vieh und Nachwuchs, Futterstätte, Pflegeplan für drei Körper, Training, Speichern | 7 | 52 |
| weather | gerufenes Wetter: Preis, Dauer, Felder, Stimmung, Gewitter, Nebel gegen Überfälle, Speichern, ältere Stände | 6 | 40 |
| folk | zwei Völker: Zuordnung, Baustil, Namen, Vorlieben, Eule bei Tag und Nacht, eigenes Volk wählen, Speichern | 5 | 294 |
| parley | Verhandeln: Geschenk, Waffenruhe, Preis, Tribut, Wette, eigene Forderungen, Wortbruch, Speichern, ältere Stände | 8 | 62 |
| ascent | Ränge und erwachende Wunder, Fassungsvermögen, Preise je Gesinnung, Kraft aus dem Volk, Zuzug zu Fuß, Vorschau ohne Folgen, Aufgaben erst nach der Startsequenz, Welten ohne Aufstieg, Speichern | 12 | 69 |
| fish | Plätze am Hafen, Beruf, Weg über die Planken, Fang im Winter, Ende mit dem Hafen, Speichern, Beiwerk für ältere Häfen | 5 | 19 |
| campaign | Fortschritt der Kampagne, Erbe von Kapitel zu Kapitel, Texte und Kamerafahrten vollständig, Weiterspielen | 7 | 129 |
| chapters | jedes der sechs Kapitel wird gespielt: Insel, Startbedingungen, alle Aufgaben lösbar, Enden | 8 | 173 |
| soul | Wesen der Kreatur: Unterschiede zweier Tiere, Ängste, Schätze, Freunde, Schmollen, Streiche, Erinnerungen, Speichern, ältere Stände | 8 | 63 |
| stages | acht Kreaturengebäude in drei Stufen: Bestellung, Bau, Schaden je Stufe, Flicken, Gestalt nach Gesinnung, Wirkung auf das Tier, Wettkämpfe, Speichern, ältere Stände | 9 | 133 |
| kin | Lebensalter, Unsterblich, Erschöpfung und Heim, Abschied, Nachfolge, letztes Ei, Fürsorge, Partnerwahl, drei Generationen, Chronik, Stammbaum, Speichern, ältere Stände, Weltregel, lange Stammbäume | 13 | 179 |
| chronicle | Weltchronik: Regeln und Texte vollständig, Rettung wird drei Jahre lang gefeiert, Denkmäler, Gedenktage, Lebensläufe, Speichern, ältere Stände | 10 | 1286 |
| customs | Küche, Zeichen, Feste mit Wunsch, eigener Bau, übernommene Sitten, Weltregel, Speichern | 11 | 59 |
| mishaps | kleine Vorfälle: jeder Baustein verwendbar, Zuschauer kommen, stehen Schlange oder laufen im Kreis, Zeichen, weggenommenes Ding, Aufklärung, Folgen, Beiname, Chronik, Weltregel, Speichern | 11 | 165 |
| mishaps_hour | 36000 echte Takte: rund neun Vorfälle, keine Tat, kein Irrtum und kein Ding zweimal | 1 | 29 |
| mending | Trümmer fliegen zurück, Preis nach Wesen und Schuld, Kraft geht aus, Teil in der Hand rastet ein, gelegter Brand, kein Gewinn durch Zerstören, Speichern mitten im Flug, alte Stände | 9 | 51 |

**Netztest:** falsches Passwort, zwölf Arten ungültiger Wünsche und Dauerfeuer werden abgelehnt. Wunder, auch selbst gebaute, Greifen, Werfen und ein Feuerball wirken auf allen Rechnern gleich, ein laufender Vorfall kommt mit der Welt an und bleibt überall derselbe. In rund 150 bis 200 Takten gab es keine ungewollte Abweichung, drei absichtlich eingebaute wurden gefunden und berichtigt. Empfang 10 bis 18 kB/s je Spieler, eigene Handlung nach 0,21 bis 0,31 s, mit 80 ms Verzögerung nach rund 0,36 s. Welt beitreten: 1,4 MB.

**Nie geprüft:** Internetverbindung, mehr als zwei Mitspieler, Linux, andere Grafikkarten, stundenlanger Betrieb, Ton, Spieler mit Einschränkungen, Spielspaß.

## Leistung

RTX 3060 Laptop (6 GB), i7-12700H, 32 GB, Godot 4.8, 1080p, ohne Bildsynchronisation, drei Dörfer mit 294 Bewohnern. Angaben in Bildern je Sekunde.

| Ansicht | niedrig | mittel | hoch (Standard) | sehr hoch |
|---|---|---|---|---|
| Dorf aus 85 m | 94 | 77 | 64 | 52 |
| Dorf aus 28 m | 94 | 78 | 62 | 52 |
| Lichtung aus 70 m | 126 | 110 | 83 | 66 |
| Ausgewachsene Kreatur aus 16 m | 88 | 79 | 63 | 51 |
| Gewitter über dem Dorf | 105 | 80 | 72 | 51 |
| Grafikspeicher | 448 MB | 493 MB | 536 MB | 996 MB |

Gemessen mit Wolken über unbekanntem Land, also im ungünstigsten Fall; ohne sie sind es 5 bis 25 % mehr. Das Ziel (60 Bilder auf „hoch“, mindestens 30 auf der höchsten Stufe) ist an allen fünf Orten erfüllt, mit 64 bis 67 Bildern an drei der fünf Orte knapp. „Hoch“ glättet Kanten jetzt nur noch mit FXAA; dünne Kanten können dort flimmern.

`sh tools/leistung.sh wunder=1` misst das längste Bild nach jedem Wunder: 17 bis 22 ms bei einem Mittel von 17 bis 19 ms, einmalig 45 ms beim ersten Regen.

**Neuester Stand, 28. Dezember 2026, auf „hoch“**, mit Astras Runde 8, Nebelvolk und Verhandlungen, ein Lauf ohne andere Programme: Dorf aus 85 m 89, Dorf aus 28 m 77, Lichtung 93, ausgewachsene Kreatur aus 16 m 72, Gewitter 96 Bilder je Sekunde, 549 MB Grafikspeicher. Das langsamste Bild lag zwischen 14 und 26 ms.

Mit Generationen und Astras Runde 10 am 28. Dezember auf „hoch“, ein Lauf ohne andere Programme: Dorf aus 85 m 91, Dorf aus 28 m 79, Lichtung 98, ausgewachsene Kreatur aus 16 m 75, Gewitter 90 Bilder je Sekunde, 555 bis 559 MB Grafikspeicher. Der volle Testlauf umfasste 40 Reihen mit 308 Tests und 4566 Prüfungen.

Mit Völkerkultur am 28. Dezember: 42 Reihen, 332 Tests, 5430 Prüfungen, 0 Fehler. `hunt` und `diet` brauchen auf einem ausgelasteten Rechner mehr als die üblichen 180 s und wurden deshalb einzeln mit `T=400` wiederholt. Das Modul `customs` kostet bei 200 Bewohnern rund 16 µs je Takt. Bildraten wurden nicht neu gemessen, weil nebenher andere Rechenläufe liefen.

Mit kleinen Vorfällen am 28. Dezember: 44 Reihen, 344 Tests, 5690 Prüfungen, 0 Fehler. Das Modul `mishaps` kostet im Mittel 7 µs je Takt. Der Takt, in dem ein Vorfall entsteht, dauert auf einem nebenher belasteten Rechner bis zu 10 ms, das ist alle fünf bis acht Minuten einmal. Vorher waren es bis zu 35 ms, weil Modelle erst dann geladen und alle Plätze der Schlange einzeln geprüft wurden. Bildraten wurden nicht neu gemessen, weil nebenher andere Rechenläufe liefen.

**Verbindungsabbruch beim Beitreten, behoben:** Stockte ein Mitspieler beim Aufbau der Welt länger als die Geduld von ENet, trennte der Server ihn wortlos, und er spielte allein weiter. Die Frist beträgt jetzt mindestens 20 Sekunden (`PATIENCE` in `net.gd`). Gegenprobe mit neun Sekunden Stocken: vorher beide Teilnehmer verloren, jetzt 30 Prüfungen ohne Fehler. `netztest.sh` meldet Fehler nun auch als Endcode.

Mit Wiederaufbau am 29. Dezember: 45 Reihen, 354 Tests, 5817 Prüfungen, 0 Fehler, dazu der Netztest mit und ohne Verzögerung. Bildraten wurden nicht neu gemessen, weil nebenher andere Rechenläufe liefen.

**Leerer Spielstand bei voller Festplatte, behoben:** Fehlte der Platz, überschrieb das Speichern Stand und Sicherung mit leeren Dateien. Jetzt wird die neue Datei erst geprüft und dann getauscht; schlägt das fehl, bleibt der alte Stand und eine Meldung erscheint. Leere Stände stehen nicht mehr im Menü. Test `core`.

Mit Göttersaal, Kampagne, Wesen, Gebäudestufen und Chronik am 28. Dezember auf „hoch“, ein Lauf ohne andere Programme: Dorf aus 85 m 83, Dorf aus 28 m 75, Lichtung 99, ausgewachsene Kreatur aus 16 m 75, Gewitter 86 Bilder je Sekunde, 547 bis 551 MB Grafikspeicher. Das Buch der Erinnerung lief mit 136 Bildern je Sekunde, gemessen in einem kleinen Fenster (1100 × 700).

Nach Wundern: Der Marktplatz pflasterte sich bei jedem Treffer neu, das kostete beim zweiten Feuerball rund 100 ms. Seit die Steine nur einmal gerechnet werden, liegen die meisten Wunder bei 13 bis 17 ms im längsten Bild. In zwei Läufen gab es zusammen vier einzelne Bilder mit 36 bis 64 ms; sie entstehen beim Zeichnen, die Ursache ist offen.

Messung am 28. Dezember 2026 auf „hoch“ nach Felsgruppen, Trampelpfaden, Vieh und Wetter: Dorf aus 85 m 80, Dorf aus 28 m 69, ausgewachsene Kreatur aus 16 m 63 Bilder je Sekunde, 574 MB Grafikspeicher.

Einmalige Suchen: Umweg einer Kreatur 6 ms, Weg eines Händlers zum Nachbardorf 3 ms, Aufbruch eines Kundschafters 3 ms.

Letzter ungestörter Lauf am 27. Dezember 2026 auf „hoch“, nach Funden, Boot, Wegelagerern und neuer Wolkenberechnung: 67, 67, 86, 62 und 70 Bilder je Sekunde, also bis auf 1 bis 4 Bilder wie in der Tabelle. Im Gewitter dauerte ein einzelnes Bild 63 ms. Nach Wundern lag das längste Bild meist bei 17 bis 23 ms, beim jeweils ersten Wald und ersten Blitz bei 37 ms.

Nach Astras Dorfleben, Gegenwehr und Begebenheiten auf „hoch“: 61, 63, 82, 60 und 69 Bilder je Sekunde, also 3 bis 5 Bilder weniger als am selben Tag direkt nach der Übernahme (66, 64, 86, 63, 73). Der Rechenschritt der Welt blieb gleich (rund 0,87 ms). Ob die Differenz vom Aufwärmen des Rechners oder vom neuen Stand kommt, ist offen; es war ein einzelner Lauf.

Nach Astras Kreaturengesten, Leine und Hinweisen in der Welt auf „hoch“: 62, 62, 81, 60 und 70 Bilder je Sekunde, also unverändert. Damit bestätigt ein zweiter Lauf die Werte darüber; die 3 bis 5 Bilder fehlen wirklich. Ein Rechenschritt der Welt kostet 0,92 ms.

Mit laufendem Kalender auf „hoch“ im Frühling: 60, 61, 79, 59 und 68 Bilder je Sekunde. Den Preis der Jahreszeiten misst `sh tools/leistung.sh jahr=1` reihum in einem Lauf: im Dorf 15,5, 15,4, 15,5 und 15,4 ms GPU-Zeit für Frühling, Sommer, Herbst und Winter, auf der Lichtung 12,1, 12,2, 12,1 und 12,6 ms. Einzelne Winter- und Herbstläufe lagen bei 54 bis 61 Bildern; dabei rechnete zeitweise ein zweites Programm mit.

Astras Meldung zum Netztest ist geklärt: Der zweite Teilnehmer verfälschte absichtlich auch den Holzvorrat. War der noch nicht berichtigt, fiel im Dorf deshalb ein weiterer Baum, was als vierte Abweichung zählte. Die Gegenprobe zeigte 345 statt 344 fehlende Pflanzen. Der Test verfälscht nun den Warenvorrat; zwei Läufe hintereinander blieben ohne Fehler.

Nach Astras Runde 5 (Horizont, Nutztiere, Dorfalarm, weniger Zeichenaufrufe) am 28. Dezember auf „hoch“: 66, 67, 86, 65 und 74 Bilder je Sekunde, die Zeichenaufrufe im Dorf sanken von 2.697 auf 2.013. Mit Wildtieren in der Simulation: 65, 66, 85, 65 und 73, im Winter 65, 67, 86, 66 und 74. Die Rudel kosten im Mittel 0,02 ms je Takt, ein einzelner Takt mit Wegsuche bis zu 8 ms. Grafikspeicher 555 MB.

Mit wählbarem Ringelschweif auf „hoch“: Dorf aus 85 m 71, aus 28 m 64, Kreatur aus 16 m 62 Bilder je Sekunde. Der Test `wild` misst seinen Aufwand jetzt gegen eine feste Rechenaufgabe, weil die Zeit allein auf einem beschäftigten Rechner um die Hälfte schwankt.

Mit Astras Runde 7 (Marmortafeln, Früchte, Fischer, Mühle, Hühner, gemeinsame Hausoberflächen) auf „hoch“: Dorf aus 85 m 77, aus 28 m 66, Lichtung 86, Kreatur aus 16 m 62, Gewitter 88 Bilder je Sekunde. Die Zeichenaufrufe im Dorf sanken von rund 1.970 auf 1.345, der Grafikspeicher liegt bei 572 MB. Die Bauplatzsuche eines Dorfs braucht statt 25 nur noch rund 3 ms, das Anlegen neuer Gassen weiter 10 bis 38 ms.

Mit eigenen Zwischenstufen für ferne Bauteile (`framework/lods.gd`) auf „hoch“: Dorf aus 85 m 73 statt 61 Bilder je Sekunde, Dorf aus 28 m 64. Die Szene aus 85 m zeichnet noch 4,2 Millionen Dreiecke, die Zeichenaufrufe blieben bei rund 1.970. `sh tools/leistung.sh teile=1` misst, was jeder Spielteil auf der Grafikkarte kostet (`teile=2 nur=<modul>` genauer, `netze=1` Dreiecke je Netz).

Mit verschachtelten Dörfern, freien Wegen und Treppen auf „hoch“: 61, 63, 83, 63 und 68 Bilder je Sekunde. Das Dorf aus 85 m verliert damit 3 und das Gewitter 4 Bilder gegenüber der Tabelle, die Reserve über 60 ist dort aufgebraucht. Grafikspeicher 568 MB. Das Anlegen aller Treppen kostet zusammen 16 bis 32 ms, verteilt auf einen Weg je Bild (höchstens 4 ms).

Mit Jagdhütte und neuer Wegsuche am 28. Dezember auf „hoch“: 65, 64, 83, 62 und 71 Bilder je Sekunde, ein zweiter Lauf 59, 63, 82, 62 und 71. Der vorherige Stand kam im selben Durchgang an den drei hinteren Orten auf 81, 63 und 71; seine beiden Dorfwerte (27 und 30) fielen in den Anlauf der Grafikkarte und zählen nicht.

`sh tools/test.sh` wertet seit dem 27. Dezember 2026 auch Skriptfehler als Fehlschlag; vorher konnte ein abgebrochener Test als bestanden gelten. `sh tools/altstand.sh <datei.omg>` prüft mit einer Kopie, ob ein älterer Spielstand noch lädt.

Die Reihe `wild` prüft auch die Rechenzeit der Rudel (Grenze 200 µs je Takt). Am 28. Dezember 2026 lag sie bei einem durch andere Programme belasteten Rechner mit 205 bis 236 µs darüber und schlug an; der Stand davor kam unter gleicher Last ebenfalls auf 234 µs. Ihre 41 übrigen Prüfungen bestehen.

Ein Lauf zählt nur, wenn kein zweites Godot rechnet: Nebenlast hat Werte schon auf die Hälfte gedrückt.

| Simulation | Zeit je Schritt (zehn Schritte je Sekunde) |
|---|---|
| ganze Welt mit 189 Bewohnern | 0,2 bis 0,35 ms |
| 2.000 Bewohner | 0,9 ms |
| 10.000 Bewohner | 3,1 ms ruhig, bis 11 ms bei ausgelastetem Rechner |
| 20.000 Bewohner | 9 bis 12 ms |

Engpass ist die Grafikkarte (GPU-Zeit fast gleich Bildzeit), vor allem 1.300 bis 1.800 Zeichenaufrufe und bis zu 10 Millionen Dreiecke in Dorfnähe, bei der Kreatur die Fellschalen und Strähnen.

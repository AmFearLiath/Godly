# 17 · Tests und Leistung

## Tests

| Aufruf | Prüft | Letztes Ergebnis (27.12.2026) |
|---|---|---|
| `sh tools/pruefen.sh` | alle Skripte übersetzen | 0 Fehler |
| `sh tools/test.sh` | 15 Reihen, je eigener Prozess | alle bestanden, Zahlen unten |
| `sh tools/netztest.sh` | Server und zwei Clients als echte Prozesse, `LAG=80` verzögert Pakete; braucht einen freien Rechner | 23 Prüfungen, 0 Fehler |
| `sh tools/bild.sh ablauf <name> plan=…` | echter Spielablauf mit echter Mauseingabe, Bild nach `proben/` | von Hand angesehen |
| `sh tools/bild.sh studio <name> body=teile kinds=…` | Übersicht einzelner Modelle und Gebäude | von Hand angesehen |
| `sh tools/leistung.sh` | Bildzeiten je Qualitätsstufe | Tabelle unten |

| Reihe | Inhalt | Tests | Prüfungen |
|---|---|---|---|
| core | Kern, Ereignisse, Einstellungen, Zufall, Spielstände | 11 | 60 |
| texts | Sprachen vollständig, Platzhalter gleich, keine festen Texte, Beraterzeilen | 3 | 336 |
| population | Alltag, Familien, Legenden, 30 Tage Überleben, Wunder ohne Stillstand, Last, alte Spielstände | 9 | 34 |
| world | Gelände, Pflanzen, Verteilung der Bewohner, Zerstörung, Reparatur, Kosten | 14 | 85 |
| life | Genetik, Lernen, Aufträge, Leben in der Welt, ausgewachsene Kreatur, Umweg um Häuser | 16 | 108 |
| divine | Glaube, Wunder, Verbindungen, Zauberkunst der Kreatur, Gesinnung | 13 | 42 |
| shared | Rechte, Plausibilität, zwei Hände, Streicheln und Schlagen | 4 | 48 |
| repeat | Weiterspielen, Berichtigen und Laden ergeben dieselbe Welt | 1 | 60 |
| faith | Glaube je Dorf, gegnerischer Gott, Überfall | 5 | 15 |
| quests | Aufgaben, Entscheidungen, Bauplätze, Eier | 7 | 41 |
| land | Landformung, Kosten, Rückgängig, Wege und Bauten | 5 | 33 |
| worlds | erzeugte Inseln, Regeln, Austauschcode, kleiner Start | 6 | 60 |
| works | jede Stätte steht stabil, Bedarf, Zuschläge, Nutzungen, Kreaturenstätten, Speichern | 12 | 233 |
| journeys | Umzüge zu Fuß, Boot mit Anfahrt und Abfahrt, Händlerkarren, Verlust durch Blitz, Speichern | 5 | 24 |
| discovery | Verdeckte Karte, Wunder nur bei Sicht, Kundschafter hin und zurück, Wachturm, Regel, Speichern | 7 | 22 |
| finds | Lage der Funde, Folgen jeder Wahl, Diebstahl, Hinterhalt, Vertreiben, Speichern, ältere Stände | 5 | 36 |
| lift | Kreatur heben, tragen, absetzen, werfen, Losstrampeln, Wink an einer Stätte | 5 | 22 |

**Netztest:** falsches Passwort, sechs Arten ungültiger Wünsche und Dauerfeuer werden abgelehnt. Wunder, Greifen, Werfen und ein Feuerball wirken auf allen Rechnern gleich. In rund 150 bis 200 Takten gab es keine ungewollte Abweichung, drei absichtlich eingebaute wurden gefunden und berichtigt. Empfang 10 bis 16 kB/s je Spieler, eigene Handlung nach 0,21 bis 0,31 s, mit 80 ms Verzögerung nach rund 0,36 s. Welt beitreten: 1,2 MB.

**Nie geprüft:** Internetverbindung, mehr als zwei Mitspieler, Linux, andere Grafikkarten, stundenlanger Betrieb, Ton, Spieler mit Einschränkungen, Spielspaß.

## Leistung

RTX 3060 Laptop (6 GB), i7-12700H, 32 GB, Godot 4.8, 1080p, ohne Bildsynchronisation, drei Dörfer mit 294 Bewohnern. Angaben in Bildern je Sekunde.

| Ansicht | niedrig | mittel | hoch (Standard) | sehr hoch |
|---|---|---|---|---|
| Dorf aus 85 m | 94 | 77 | 67 | 52 |
| Dorf aus 28 m | 94 | 78 | 67 | 52 |
| Lichtung aus 70 m | 126 | 110 | 88 | 66 |
| Ausgewachsene Kreatur aus 16 m | 88 | 79 | 64 | 51 |
| Gewitter über dem Dorf | 105 | 80 | 74 | 51 |
| Grafikspeicher | 448 MB | 493 MB | 536 MB | 996 MB |

Gemessen mit Wolken über unbekanntem Land, also im ungünstigsten Fall; ohne sie sind es 5 bis 25 % mehr. Das Ziel (60 Bilder auf „hoch“, mindestens 30 auf der höchsten Stufe) ist an allen fünf Orten erfüllt, mit 64 bis 67 Bildern an drei der fünf Orte knapp. „Hoch“ glättet Kanten jetzt nur noch mit FXAA; dünne Kanten können dort flimmern.

`sh tools/leistung.sh wunder=1` misst das längste Bild nach jedem Wunder: 17 bis 22 ms bei einem Mittel von 17 bis 19 ms, einmalig 45 ms beim ersten Regen.

Einmalige Suchen: Umweg einer Kreatur 6 ms, Weg eines Händlers zum Nachbardorf 3 ms, Aufbruch eines Kundschafters 3 ms.

Nach dem Einbau von Funden, Boot und neuer Wolkenberechnung lief nebenher ein zweites Godot. Unter dieser Last ergaben zwei Läufe auf „hoch“ 56/54/73/54/63 und 55/66/84/62/72 Bilder, die alte Wolkenfassung dazwischen 51/53/70/50/58. Langsamer ist die neue also nicht, ein ungestörter Lauf steht aus. Die Tabelle oben ist deshalb noch die vom Stand davor.

`sh tools/test.sh` wertet seit dem 27. Dezember 2026 auch Skriptfehler als Fehlschlag; vorher konnte ein abgebrochener Test als bestanden gelten. `sh tools/altstand.sh <datei.omg>` prüft mit einer Kopie, ob ein älterer Spielstand noch lädt.

Ein Lauf zählt nur, wenn kein zweites Godot rechnet: Nebenlast hat Werte schon auf die Hälfte gedrückt.

| Simulation | Zeit je Schritt (zehn Schritte je Sekunde) |
|---|---|
| ganze Welt mit 189 Bewohnern | 0,2 bis 0,35 ms |
| 2.000 Bewohner | 0,9 ms |
| 10.000 Bewohner | 3,1 ms ruhig, bis 11 ms bei ausgelastetem Rechner |
| 20.000 Bewohner | 9 bis 12 ms |

Engpass ist die Grafikkarte (GPU-Zeit fast gleich Bildzeit), vor allem 1.300 bis 1.800 Zeichenaufrufe und bis zu 10 Millionen Dreiecke in Dorfnähe, bei der Kreatur die Fellschalen und Strähnen.

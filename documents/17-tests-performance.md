# 17 · Tests und Leistung

## Tests

| Aufruf | Prüft | Letztes Ergebnis (27.12.2026) |
|---|---|---|
| `sh tools/pruefen.sh` | alle Skripte übersetzen | 0 Fehler |
| `sh tools/test.sh` | acht Reihen, je eigener Prozess | alle bestanden, Zahlen unten |
| `sh tools/netztest.sh` | Server und zwei Clients als echte Prozesse, `LAG=80` verzögert Pakete | 23 Prüfungen, 0 Fehler |
| `sh tools/bild.sh ablauf <name> plan=…` | echter Spielablauf mit echter Mauseingabe, Bild nach `proben/` | von Hand angesehen |
| `sh tools/leistung.sh` | Bildzeiten je Qualitätsstufe | Tabelle unten |

| Reihe | Inhalt | Tests | Prüfungen |
|---|---|---|---|
| core | Kern, Ereignisse, Einstellungen, Zufall, Spielstände | 10 | 57 |
| texts | Sprachen vollständig, Platzhalter gleich, keine festen Texte, Beraterzeilen | 3 | 229 |
| population | Alltag, Familien, Legenden, 30 Tage Überleben, Last | 7 | 26 |
| world | Gelände, Pflanzen, Wurzelballen, Hauszierrat, Zerstörung, Reparatur, Kosten | 12 | 70 |
| life | Genetik, Lernen, Leben in der Welt, ausgewachsene Kreatur | 10 | 22 |
| divine | Glaube, Wunder, Gesinnung | 9 | 19 |
| shared | Rechte, Plausibilität, zwei Hände, Streicheln und Schlagen | 4 | 39 |
| repeat | Weiterspielen, Berichtigen und Laden ergeben dieselbe Welt | 1 | 36 |

**Netztest:** falsches Passwort, sechs Arten ungültiger Wünsche und Dauerfeuer werden abgelehnt. Wunder, Greifen, Werfen und ein Feuerball wirken auf allen Rechnern gleich. In rund 150 bis 200 Takten gab es keine ungewollte Abweichung, drei absichtlich eingebaute wurden gefunden und berichtigt. Empfang 10 bis 16 kB/s je Spieler, eigene Handlung nach 0,21 bis 0,31 s, mit 80 ms Verzögerung nach rund 0,36 s. Welt beitreten: 1,2 MB.

**Nie geprüft:** Internetverbindung, mehr als zwei Mitspieler, Linux, andere Grafikkarten, stundenlanger Betrieb, Ton, Spieler mit Einschränkungen, Spielspaß.

## Leistung

RTX 3060 Laptop (6 GB), i7-12700H, 32 GB, Godot 4.8, 1080p, ohne Bildsynchronisation, 189 Bewohner. Angaben in Bildern je Sekunde.

| Ansicht | niedrig | mittel | hoch (Standard) | sehr hoch |
|---|---|---|---|---|
| Dorf aus 85 m | 121 | 86 | 76 | 58 |
| Dorf aus 28 m | 111 | 76 | 72 | 51 |
| Lichtung aus 70 m | 168 | 129 | 110 | 84 |
| Ausgewachsene Kreatur aus 16 m | 98 | 69 | 62 | 47 |
| Gewitter über dem Dorf | 116 | 91 | 76 | 59 |
| Grafikspeicher | 424 MB | 468 MB | 621 MB | 971 MB |

Das Ziel (60 Bilder auf „hoch“, mindestens 30 auf der höchsten Stufe) ist erfüllt, bei formatfüllender Kreatur nur knapp. „Sehr hoch“ entstand, während eine andere Sitzung auf demselben Rechner Tests ausführte, und ist deshalb eine Untergrenze. Moos, Geröll, Strähnen und Zierrat haben gegenüber dem ersten Stand auf „hoch“ 0 bis 5, auf „niedrig“ rund 10 Bilder je Sekunde gekostet und 63 MB Grafikspeicher belegt. Mit 738 Bewohnern im Bild erreichte „hoch“ vor diesem Umbau 56, seither nicht neu gemessen.

Ein Lauf zählt nur, wenn kein zweites Godot rechnet: Nebenlast hat Werte schon auf die Hälfte gedrückt.

| Simulation | Zeit je Schritt (zehn Schritte je Sekunde) |
|---|---|
| ganze Welt mit 189 Bewohnern | 0,2 bis 0,35 ms |
| 2.000 Bewohner | 0,9 ms |
| 10.000 Bewohner | 3,1 ms ruhig, bis 11 ms bei ausgelastetem Rechner |
| 20.000 Bewohner | 9 bis 12 ms |

Engpass ist die Grafikkarte (GPU-Zeit fast gleich Bildzeit), vor allem 1.300 bis 1.800 Zeichenaufrufe und bis zu 10 Millionen Dreiecke in Dorfnähe, bei der Kreatur die Fellschalen und Strähnen.

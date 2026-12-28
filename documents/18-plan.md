# 18 · Entwicklungsplan

Reihenfolge nach Nutzen für das Spielgefühl. Ein Punkt gilt als fertig, wenn Framework, Werkzeug, Texte, Doku und Test dazu stehen.

## Als Nächstes

| Rang | Aufgabe | Fertig, wenn |
|---|---|---|
| 1 | Spieltest mit Menschen und Ton, dabei besonders Startsequenz, die sechs Kapitel der Kampagne, Tempo der sechs Ränge und Preise je Gesinnung | Beobachtungen in Kapitel 14 eingetragen, Balance angepasst |
| 2 | Bildqualität an die Vorlagen heranführen: fünf offene Punkte in [Kapitel 19](19-art-bible.md), beginnend mit Brücken und Terrassen; Bauten am Horizont, Nutztiere, Kreatur, Felsen, Wurzelballen und Häuser sind da | Vergleichsbild neben jeder Vorlage, Bildrate bleibt über 60 |
| 3 | Kreatur vertiefen nach [Kapitel 20](20-living-world.md), als Nächstes Wettbewerbe in der Arena; Wesen, acht Gebäude mit Stufen, Chronik, Generationen mit Stammbaum, Völkerkultur und kleine Vorfälle sind da; später eigene Fähigkeiten je Art, Spiel und Streit zwischen Kreaturen, später Kämpfe gegen Kreaturen anderer Götter (Idee des Projektgründers); Kinderstube und Eier je Art, Kost nach Gesinnung, Pflegeplan, Training, zwei Arten mit Auswahl, Erbgut, Spielstand und Netz, Körper nach Haltung, Hochheben, Leine und Pflock, Wegsuche, Zauberkunst, Schule und Genomheiligtum sind da | man erkennt am Verhalten, welche Art man vor sich hat |
| 4 | Völker und Götter: Nebelvolk in guter und böser Baukunst (Astra, Runde 9), Verhandlungen im Spieltest abstimmen; Nebelvolk, eigene Küche, Zeichen, Feste und Bauten je Volk, Verhandeln mit Grollmar, Felder und Fischer sind da | jedes Volk spielt sich anders, nicht nur im Bild |
| 5 | Wunder ausbauen: eigene Bilder und Klänge je Baustein, Wunder im Netz auch für Mitspieler anlegen; Wunderwerkstatt, 16 Bausteine und Austauschcode sind da | ein eigenes Wunder ist ohne Text erkennbar |
| 6 | Begebenheiten ausbauen: mehr Geschichten, eigene Bilder, Geschichten zwischen den Dörfern; Gegenwehr, zwölf Begebenheiten mit Folgen, Überlebende mit eigener Geschichte, Funde, Boot, verdeckte Karte und Handel sind da | jede Erkundung erzählt etwas |
| 7 | Netz: Serverliste, Suche im lokalen Netz, sofortige Vorschau eigener Griffe, Rollen und Bannliste | Test mit vier Spielern über das Internet |
| 8 | Linux-Server wirklich ausführen, gleiche Inseln auf beiden Systemen nachweisen, Exportvorlagen, automatische Tests bei jedem Push | Server läuft einen Tag durch |
| 9 | Studio „Der achte Tag“ und Labor „Die Glaskugel“ nach [Kapitel 21](21-atelier.md), gebaut von Gemini, läuft neben den übrigen Punkten; der Anschluss im Framework ist da, Stand auf der [Tafel](atelier/tafel.md) | ein Kapitel lässt sich ohne Texteditor bauen und vor dem Spielen durchrechnen |
| 10 | Wild ausbauen: Jagd und Fischfang im Spieltest abstimmen, begehbares Eis; Fischer am Hafen, Jagdhütte mit Fallen, Pirsch, Fellen und Schutz vor Wölfen ist da | Jagd und Fischfang tragen ein Dorf auf verschiedene Weise |
| 11 | Erzeugte Inseln: weitere Brücken, Flussbetten; eine Brücke nahe dem eigenen Dorf, verzweigte und geschwungene Wege, verschachtelte Dörfer und Treppen sind da | |
| 12 | Gamepad, Farbmodi, Steuerungsprofile | |

## Entscheidungen des Projektgründers

- Woher sollen gute Sprecher für die Berater kommen?
- Lizenz des Spiels und Prüfung von Name und Marke.
- Zahl der Arten über zwei hinaus, Länge der Kampagne (G-034 bis G-036). Die Sterblichkeit der Kreatur ist entschieden, siehe E-74.

## Risiken

| Risiko | Gegenmittel |
|---|---|
| Umfang wächst schneller als die Qualität | Rangfolge oben einhalten, Lücken in Kapitel 14 führen |
| Unterschiedliche Rechenergebnisse auf Windows und Linux | Berichtigung fängt sie ab; Häufigkeit muss gemessen werden |
| Zeichenaufrufe bei Städten | Bauteile ferner Häuser zusammenfassen |
| Wenig freier Speicherplatz auf dem Entwicklungsrechner | keine großen Rohdaten im Repository, Bilder nach Prüfung löschen |
| Projektpfad enthält ein Ausrufezeichen | in Skripten Pfade immer in Anführungszeichen, keine verzögerte Variablenauflösung |

## Rechner und Werkzeuge

Windows 11, i7-12700H, RTX 3060 Laptop, 32 GB. Godot 4.8, Blender 4.2, Visual Studio 2022, Python 3.10, Zig 0.17.1 für Linux. Nativer Teil: `native/bauen.cmd` (Windows), `native/bauen.sh` (Linux).

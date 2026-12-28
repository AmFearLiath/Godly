# Auftrag an Astra, Runde 5: Leben im Tal

Stand 27. Dezember 2026. Runde 3 und 4 sind vollständig übernommen und liegen auf `origin/entwicklung`: Jahreszeiten, Mimik, Leine mit Pflock, Auftragsgesten, Siegel und Randpfeile. Stirnkontakt, Brustring, Dornenhalsband und der verschneite Dorfplatz sind richtig stark. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/tiere-und-tal`. Reihenfolge nach Wirkung beim Spielen; lieber 1 bis 3 ganz fertig als alles halb.

## Was ich gerade baue

- **Der Kalender läuft.** Die Jahreszeiten wechseln ab jetzt im normalen Spiel, mit Folgen für Ernte, Holzverbrauch und Wetter. Du musst dafür nichts tun, siehst deine Übergänge aber zum ersten Mal in Bewegung. `sh tools/leistung.sh jahr=1` vergleicht die vier Jahreszeiten in einem Lauf.
- **Danach die Wildtiere in der Simulation**, sobald deine Modelle da sind (Abschnitt 1).
- **Der Netztest**, den du gemeldet hast, ist geklärt: Der Test selbst ließ einen Baum zu viel fallen. Danke für die genaue Spur, sie hat gestimmt.

## 1 · Tiere

- **Modelle für die Simulation:** Hirsch, Reh und Wolf unter `assets/models/fauna/deer.glb`, `doe.glb`, `wolf.glb`. Bewegungen: Stehen, Gehen, Rennen, Fressen, Liegen, beim Wolf dazu Heulen und Zuschnappen. Dieselbe Technik wie bei den Bewohnern (Bewegungstextur, ein Zeichenaufruf je Art), dazu ein Werkzeug wie `tools/crowd_bake.gd`. Fünfzig Tiere dürfen zusammen höchstens 0,3 ms kosten.
- **Diese zuerst abgeben**, gern als eigenen Commit mit kurzer Nachricht. Dann kann ich parallel weiterbauen.
- **Kulisse im Dorf, ganz bei dir:** Schafe und Kühe am Rand, Hund und Katze zwischen den Häusern, Vogelschwarm, der bei Wundern auffliegt, Möwen am Wasser. Wie bei den Hühnern ohne Einfluss auf die Simulation.

## 2 · Das Dorf in Gefahr

Ereignisse: `gang_near`, `gang_fight`, `raid`, `raid_over`; laufende Lage über `Omg.mod("alerts").view()`.

- **Alarm:** jemand läutet die Glocke, Leute zeigen in die Richtung, Fackeln gehen an, Türen schlagen zu.
- **Verteidiger** mit Mistgabel, Dreschflegel, Fackel und Topfdeckel; Funken und Staub beim Schlag; ein getroffener Räuber humpelt heim.
- **Nach dem Sieg** ein kurzer Jubel am Ort des Kampfes.

## 3 · Bilder der Begebenheiten

Zwölf gemalte Kopfbilder im Stil des Titelbilds, 1024 × 384, unter `assets/ui/tales/<name>.png`: `minstrel`, `fence`, `fever`, `goat`, `stranger`, `feast`, `prophet`, `castaway`, `turncoat`, `ride`, `hunger`, `star`. Sie erscheinen von selbst im Fenster. Worum es geht, steht in `modules/tales/locale/de.json`; ansehen mit `sh tools/bild.sh ablauf probe plan="play,tale:goat,shot"`. Hauptperson, Ort und ein Witz sollen auf einen Blick erkennbar sein.

## 4 · Tiefe der Landschaft

Laut [Kapitel 19](../19-art-bible.md) weiter der größte Abstand zu den Vorlagen.

- Türme, Terrassen, Brücken, Ruinen und Wasserfälle im Mittel- und Hintergrund, Dunst und Gegenlicht dazwischen.
- Uferschaum, Gischt, nasse Wege, Eis am Seerand im Winter.
- Laub mit mehr und kleineren Blättern, ohne Mehrkosten in der Ferne.

## 5 · Kleinigkeiten aus deinem Stand

- **Winter:** Einzelne Bodenpflanzen und Blumenkästen bleiben saftig grün und blühen im Schnee.
- **Herbst:** Das hohe Gras am Dorfplatz ist einheitlich strohgelb. Etwas Restgrün und niedergetretene Stellen täten gut.
- **Pflock:** wirkt in der Sonne wie orangefarbenes Glas; mehr Holz, weniger Glanz.
- **Frieren und Hungern:** Ohne Holz friert ein Dorf. `Omg.mod("year").frost` und `.famine` nennen die Dörfer, das Ereignis `hardship {town, what, over}` meldet Anfang und Ende. Zitternde, sich die Hände reibende Leute und kalte Schornsteine würden das sichtbar machen.
- **Kalenderzeichen:** Neben der Uhr steht jetzt die Jahreszeit als Wort. Ein kleines, wandelbares Zeichen dafür wäre schön (`hud/dial.gd` oder ein eigenes).
- **Tragen:** Den Haltepunkt `carry` in `life/puppet.gd` darfst du frei setzen, auch unter den Arm. Die Last folgt ihm von selbst, die Simulation hängt nicht daran.
- **Auftritt beim Gesinnungswechsel** und Klänge je Gesinnung, falls Zeit bleibt.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Leistung:** „Hoch“ liegt im Dorf bei 61 Bildern je Sekunde, das Ziel ist 60. Neues braucht also Ersparnis an anderer Stelle. Am meisten bringen weniger Zeichenaufrufe im Dorf (2.700 aus 85 m).
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-4.md`.

# Auftrag an Astra, Runde 6: Wildnis, Winter und Gesichter

Stand 28. Dezember 2026. Runde 5 ist vollständig übernommen und liegt auf `origin/entwicklung`. Terrassenburg, Glöckner, einzelne Schindeln und die Ziege auf dem Altar sind großartig. Auf einem ungestörten Rechner misst „Hoch“ jetzt 66 Bilder je Sekunde im Dorf und 86 auf der Lichtung, vorher 60 und 79. Deine Einsparung bei den Zeichenaufrufen wirkt also. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/wildnis-und-gesichter`. Reihenfolge nach Wirkung beim Spielen; lieber 1 bis 3 ganz fertig als alles halb.

## Was ich gerade baue

Das neue Modul `modules/wild`: Rudel von Hirschen, die äsen, ziehen und fliehen. Wölfe, die nachts jagen und im Winter bis ans Dorf kommen. Brumm lernt zu jagen, und die Hand kann Tiere greifen. Die Anzeige nutzt deine `fx/fauna.gd` und steht in `wild/herd_view.gd`. Diese eine Datei darfst du frei ändern, die übrigen im Ordner bitte nicht.

## 1 · Wildtiere vollenden

- **Klänge** als WAV oder OGG unter `assets/sfx/`, das Spiel sucht sie unter diesen Namen und bleibt sonst still: `wolfruf` (Heulen aus der Ferne, ohne Musik), `wolfknurr`, `wolfjaul` (getroffen oder verjagt), `rehschreck` (kurzer Warnlaut), `hufe` (Rudel bricht auf). Lieber keiner als ein künstlich klingender.
- **Kitz** `fauna/fawn.glb` mit hellen Tupfen und zu langen Beinen. Bis dahin zeige ich ein verkleinertes Reh.
- **Erlegt:** eine achte Bewegung `dead` (Index 7) für alle drei Arten, ruhig und ohne Blut. Bis dahin drehe ich das liegende Tier auf die Seite.
- **Aufschrecken:** Köpfe hoch, Ohren nach vorn, eine Sekunde Starre vor der Flucht. Als Bewegung `alert` (Index 8).
- **Gegriffen:** das Tier zappelt in der Hand, die Beine hängen. Brumm trägt erlegtes Wild im Maul.
- **Zeichen** `wolf` und `deer` in `hud/glyph.gd` für Hinweise und Aufträge.
- **Spuren:** Hufe, Pfoten, Schuhe und Brumms Tatzen im Schnee, die nach einer Weile zuwehen.

## 2 · Winter auf dem Wasser

- Teiche frieren vom Rand her zu, im Bach treiben Schollen. Im Frühling bricht das Eis auf.
- Nur Bild, die Simulation behandelt Wasser weiter als Wasser. Ob Eis später trägt, entscheide ich, sobald das Bild steht.
- Eiszapfen an Dachkanten, Rauhreif an Zäunen und Ästen, geräumte Wege vor den Türen.

## 3 · Brumm aus der Nähe

Laut [Kapitel 19](../19-art-bible.md) der deutlichste Restabstand zur Vorlage.

- Fellsträhnen wirken unter 10 m wie Bänder, die Schnauze ist zu glatt.
- Lachen, heraushängende Zunge, Gähnen, Niesen und Kratzen im Alltag.
- Schleichen und Sprung bei der Jagd. Der Auftrag heißt `hunt`, die Tat ebenso.
- **Drei Entwürfe für eine zweite Kreaturenart** als Bild, je ein ganzes Tier neben einem Haus und ein Gesicht, unter `documents/presentation/art-a.jpg` bis `art-c.jpg`. Jede mit eigener Silhouette, die man auf 300 m von Brumm unterscheidet. Noch nichts modellieren: Der Gründer wählt aus.

## 4 · Menschen aus der Nähe

- Gesichter mit klarer Augenpartie in jedem Licht, mehr Frisuren, Bärte, Kopftücher, Umhänge mit Faltenwurf.
- Der Wechsel zwischen den Detailstufen bei 14 und 42 Metern soll nicht springen.
- Kinder, die spielen: Fangen, Schneeballschlacht im Winter, Drachen im Herbst. Kulisse im Spielplatz oder auf der Wiese, ohne Einfluss auf die Simulation.

## 5 · Wunder mit eigenem Gesicht

- Jeder der 16 Bausteine der Wunderwerkstatt braucht ein Bild und eine Wirkung, die man ohne Text erkennt. Liste in `modules/miracles`.
- Heilen und Regen dürfen kräftiger auftreten. Regen lässt Felder sichtbar aufleben, Heilen richtet Menschen auf.
- **Erster Auftritt:** Beim ersten Blitz und im Nahrungsfenster dauert ein Bild noch bis zu 40 ms. Material und Teilchen beim Laden vorbereiten wie bei deinen Fackeln.

## 6 · Kleinigkeiten

- **Jägerhütte:** Geweih über der Tür, Fell auf dem Spannrahmen, Räucherofen. Das Gebäude `lodge` steht im Spiel, einfache Platzhalter liegen als `antlers.glb`, `hiderack.glb` und `smoker.glb` in `assets/models/decor`; ersetze sie unter denselben Namen und Maßen. Eigene Kleidung und eine Wurfbewegung für Jäger fehlen ebenfalls.
- **Rinde** der Bäume ist zu dunkel und zu grob.
- **Felswände** wiederholen sich. Überhänge und Pfützen fehlen.
- **Äste und Ranken**, die am Bildrand leicht ins Bild ragen, sofern sie die Sicht nicht stören.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Leistung:** „Hoch“ soll im Dorf über 60 Bildern je Sekunde bleiben. Sechs Bilder sind im Moment Reserve, bitte nicht alle ausgeben.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Verwundete Räuber:** Dein Wunsch nach einer Kennung im Kampfergebnis ist notiert. Der Trupp hat bisher keine einzelnen Männer, deine Lösung mit der ersten Figur passt.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-5.md`.

# 15 · Architekturentscheidungen

Jede Entscheidung mit Grund und Preis. Änderungen als neue Zeile ergänzen, alte nicht löschen.

| Nr. | Entscheidung | Grund | Preis |
|---|---|---|---|
| E-01 | Kleiner Kern `Omg`, alles andere sind Module mit `module.json` | Mods und eigene Teile nutzen denselben Weg | mehr Verträge zwischen Modulen |
| E-02 | Fester Simulationstakt von 10 je Sekunde, Bild und Physik unabhängig | wiederholbar, netzfähig, billig | weiche Darstellung braucht Zwischenbilder |
| E-03 | Bewohner in C++ mit flachen Daten, alles übrige in GDScript | 10.000 Agenten möglich | eigener Bau je Betriebssystem |
| E-04 | Bewohner entscheiden über bewertete Absichten, letzte Bewertung bleibt gespeichert | jede Handlung lässt sich erklären | keine langen Pläne |
| E-05 | Kreaturen lernen über Zusammenhang aus Handlung, Ziel und Ort mit Lob, Strafe und Zusehen | nachvollziehbar statt Blackbox | keine offenen neuronalen Netze |
| E-06 | Gebäude bestehen aus Bauteilen mit Tragwerk | echte Zerstörung, Reparatur und Stilwandel aus einer Quelle | mehr Zeichenaufrufe |
| E-07 | Eine Quelle für Erscheinung: `Omg.look` mischt göttlich, irdisch, höllisch | Welt, Hand und Oberfläche wandeln sich gemeinsam | jede Farbe muss dreifach festgelegt sein |
| E-08 | Alle Eingriffe laufen über `Omg.actions` | ein Prüfpunkt für Rechte, Häufigkeit und Plausibilität | keine direkten Abkürzungen im Spielcode |
| E-09 | Netz: Server verschickt Handlungen je Takt, alle rechnen mit, Prüfsummen je Modul, gezielte Berichtigung | 10 bis 16 kB/s je Spieler trotz großer Welt | Module müssen wiederholbar rechnen; Beitritt überträgt rund 1,2 MB |
| E-10 | Physik entscheidet nur der Server, Aufprälle gehen als Handlung an alle | Physik ist nicht wiederholbar | Lasten auf Clients folgen leicht verzögert |
| E-11 | Im Netz rechnet jeder alle Bewohner gleich genau | sonst hinge das Ergebnis von der Kamera ab | mehr Rechenzeit bei sehr großen Welten |
| E-12 | Texte nur über Schlüssel, Test sucht feste Texte im Code | vollständige Mehrsprachigkeit | jeder Text braucht zwei Einträge |
| E-13 | Modelle und Texturen als Python- und Blender-Programme in `art/` | reproduzierbar, klein, eigene Rechte | keine Handarbeit eines Künstlers |
| E-14 | Welten entstehen in C++ aus Startwert, Einstellungen und Generatorversion; gespeichert wird nur diese Angabe samt Änderungen | kleine Spielstände, gleiche Insel bei allen Mitspielern | jede Änderung am Generator braucht eine neue Versionsnummer |
| E-15 | Regeln liest das Spiel über `Omg.rule(key, ersatz)`, geändert werden sie nur durch die Handlung `rule` | Einstellungen gelten sofort und im Netz für alle | jede Regel muss im Katalog `settings.json` stehen |
| E-16 | Stätten sind Daten (`works.json`) mit Bedarf, Zuschlägen und Nutzungen | neue Gebäude ohne neuen Code | besondere Wirkungen brauchen weiter eine Funktion |
| E-17 | Im Hauptmenü läuft keine Spielwelt mehr, sondern eine eigene Titelbühne | schneller Start, frei gestaltbar | die Insel ist im Menü nicht zu sehen |
| E-18 | Bei Wundern behalten Bewohner ihre Aufgabe und halten nur einzeln kurz inne | das Dorf wirkt lebendig, Arbeit geht weiter | weniger auffällige Reaktion der Menge |
| E-19 | Verdeckte Karte als Gitter aus 128 × 128 Zellen, gezeichnet als eine Wolkenschicht vor der Kamera | ein Bild verdeckt alles, ohne dass jedes Modul davon wissen muss; im Netz wenige Byte | kostet Bildzeit, solange Land verdeckt ist |
| E-20 | Händler und Kundschafter laufen auf berechneten Wegen außerhalb der Bewohnersimulation; der Kundschafter ist ein echter Bewohner und fehlt so lange im Dorf | lange Wege belasten den Takt nicht, Speichern und Netz bleiben einfach | unterwegs reagieren sie kaum auf ihre Umgebung |
| E-21 | Funde sind Daten (`finds.json`) mit Preis und Folgen je Wahl; Lage aus dem Startwert der Welt | gleiche Funde bei allen Mitspielern, alte Spielstände bekommen sie nachträglich | besondere Wirkungen brauchen eine Funktion |
| E-22 | Die getragene Kreatur bleibt Teil des Takts und ist kein Physikkörper | wiederholbar und netzfähig | ein Wurf beschädigt keine Gebäude |
| E-23 | Feste Plätze für Bewegungen der Bewohner (zuerst 32, seit den Fischern 48); fehlt eine Berufsbewegung, gilt die allgemeine | Bewegungen lassen sich ergänzen, ohne die Simulation anzufassen | mehr als 48 brauchen eine Änderung am Shader |
| E-24 | Wunder und Verbindungen sind Listen aus Bausteinen (`blocks.json`), der Preis eigener Wunder folgt aus Wirkung und Reichweite | neue Wunder ohne Code, niemand baut sich ein kostenloses | eine wirklich neue Wirkung braucht weiter eine Funktion |
| E-25 | Eigene Wunder gehören zur Welt, höchstens drei; die Sammlung des Spielers liegt getrennt im Datenordner | Spielstand und Mitspieler haben immer dieselben | im Netz legt nur der Gastgeber welche an |
| E-26 | Der Zug der Wegelagerer ist ein Punkt auf einem berechneten Weg, die Figuren sind nur Bild | billig, wiederholbar, trotzdem angreifbar | einzelne Wegelagerer lassen sich nicht greifen |
| E-27 | Kämpfe mit Wegelagerern rechnet die native Simulation als Kräftevergleich an einem Ort, die Schläge sind Bild | wiederholbar, billig, das Dorf kann sich wehren | kein Zweikampf, den man einzeln lenken könnte |
| E-28 | Begebenheiten sind Daten (`tales.json`): Schritte, Antworten, Wirkungen; ohne Entscheidung gilt nach drei Minuten die letzte bezahlbare Antwort | neue Geschichten ohne Code, die Partie bleibt nie stehen | besondere Wirkungen brauchen eine Funktion |
| E-29 | Hinweise in der Welt entstehen laufend aus dem Zustand: Jedes Modul darf `alerts()` anbieten, gespeichert wird nichts | stimmt nach dem Laden und bei Mitspielern von selbst | alle Module werden viermal je Sekunde gefragt |
| E-30 | Die Leine steht an der Kreatur (`lead`) und begrenzt, was sie sich vornehmen kann; ihr Wille bleibt | führen, anbinden und Wachhund aus einer Regel, netzfähig | kein Zerren und Losreißen |
| E-31 | Die Jahreszeit folgt allein aus Tag und Uhrzeit; alle Folgen sind Kurven darüber (`sky.along`), die im Sommer neutral sind | nichts Zusätzliches im Spielstand, im Netz von selbst gleich, abschaltbar | örtliches Klima je Insel ändert den Winter nicht |
| E-32 | Wildtiere sind einfache Einträge mit Strecken zwischen zwei Takten; das Rudel entscheidet einmal je Sekunde für alle | rund 0,02 ms je Takt, wiederholbar, netzfähig, flüssiges Bild ohne Zwischenspeicher | ein Tier weicht Bäumen und anderen Tieren nicht einzeln aus |
| E-33 | Erst in der Hand oder erlegt wird ein Tier zum Physikkörper, abgesetzt wieder zum Eintrag | greifen, werfen und verfüttern mit den vorhandenen Regeln | es bekommt dabei eine neue Nummer, Aufträge auf genau dieses Tier verfallen |
| E-34 | Jäger sind gewöhnliche Bewohner mit eigenem Beruf; je Jagdhütte plant `hunters.gd` einmal je Sekunde für die ganze Gruppe, der Jagdplatz ist eine wandernde Stätte | Hunger, Schlaf und Angst gelten auch für Jäger, wiederholbar und netzfähig | ein einzelner Jäger lässt sich nicht lenken |
| E-35 | Die Wegsuche kennt den Wasserstand: Wasser ist teuer, aber nicht gesperrt. Brücken sind ein eigener Eintrag aus zwei Köpfen und Breite, auf ihnen gehen alle die Planken entlang | das Raster ist mit 6 m gröber als eine Brücke; vorher galt sie als Hindernis und das Wasser daneben als bester Weg | wer nur mit weitem Umweg trocken bliebe, watet weiter |
| E-36 | Der Landschaftsgenerator kennt alle seine Fassungen (`set_version`); eine Welt entsteht immer nach der Fassung, mit der sie begann | Verbesserungen erreichen neue Welten, ohne bestehende Spielstände zu verändern | alter Code bleibt neben neuem stehen, Prüfsummen für jede Fassung im Test `worlds` |
| E-37 | Der Körper der Kreatur folgt aus zwei Zahlen, Leibesfülle und Muskeln (`physique.gd`); das Bild mischt daraus drei Formen | jede Haltung ist sichtbar und hat Folgen, billig, netzfähig | kein Zunehmen an einzelnen Körperstellen |
| E-38 | Zweite Kreaturenart ist Entwurf C, der Ringelschweif; gewählt vom Projektgründer am 28.12.2026 | Umriss und Wesen unterscheiden sich klar von Brumm | gleicher Knochen- und Formenvertrag für beide Arten |
| E-39 | Bewegungen der Bewohner gehen über 0,42 s ineinander über, Wendungen sind in der Geschwindigkeit begrenzt | Sprünge zwischen Gehen und Arbeiten fielen am stärksten auf | der Übergang liegt im nativen Teil, die Zeichnung bekommt nur Mischwerte |
| E-40 | Wege bilden ein Netz mit einzelnen Einmündungen, Dörfer ein Netz aus Gassen; ab Landschaftsfassung 3 | Wunsch des Projektgründers: keine riesigen Kreuzungen, verschachtelte Dörfer, geschwungene Wege | gilt für neue Welten, bestehende Spielstände behalten Landschaft und Dörfer |
| E-41 | Treppen entstehen aus Wegverlauf und Gelände und stehen nicht im Spielstand | sie passen immer zum Boden, auch nach Landformung und in alten Welten | Stufen sind Bild, die Simulation läuft auf dem Boden darunter; nur beim Zeichnen werden die Füße auf die Stufe gehoben |
| E-42 | Jedes Feld hat Frucht, Reife und Erntestand (`fields.gd`); wachsende Beete geben 0,8, reife 1,9 des früheren Ertrags | man sieht, wie es um die Versorgung steht, Regen und Wunder lohnen sich sichtbar | der Ertrag schwankt über den Umlauf, im Mittel bleibt er ähnlich |
| E-43 | Fischer sind ein eigener Beruf mit Einzelplätzen auf Steg und Ufer; der Fang hängt von Laune und Wetter ab, nicht von der Ernte | der Hafen hilft über den Winter, ohne die Felder zu ersetzen | der Hafen ist kein Arbeitsplatz für Bauern mehr |
| E-44 | Zwischenstufen für ferne Bauteile rechnet das Projekt selbst und legt sie in `models/lods.res` ab | der Import von Godot sprang von 4.664 Dreiecken je Sockel direkt auf 88, also erst sehr weit weg | nach neuen Modellen einmal `sh tools/stufen.sh` |
| E-45 | Beide Kreaturenarten teilen Gene, Gehirn und Regeln; `species.json` verschiebt nur Mittelwerte der Wildform, Vorlieben, Trefferflächen und Puppe | eine dritte Art braucht ein Modell und einen Eintrag, keinen neuen Code; Erbgut, Spielstand und Netz bleiben gleich | Unterschiede im Wesen sind Neigungen, keine eigenen Fähigkeiten |
| E-46 | Paarung nur innerhalb der Art | Mischformen bräuchten Zwischenmodelle, und klare Arten sind leichter zu lesen | wer beide Arten will, braucht das Genomheiligtum |
| E-47 | Lose Dinge haben eine vereinbarte Ruhelage (`spot`), die mit dem Ereignis „zur Ruhe gekommen“ an alle geht | die Kreatur zielte auf die laufende Physiklage und wich im Netz deshalb ab; aufgefallen, weil Ringelschweif mehr spielt | Rollendes und Fliegendes ist für Kreaturen und Jäger erst nach gut einer Sekunde Ruhe ein Ziel |
| E-48 | Felsgruppen liegen als echte, greifbare Felsen in der Landschaft (`outcrops.gd`), 24 rund ums Dorf und 70 weit verteilt; alte Spielstände bekommen sie beim Laden, nie auf Wegen oder Häusern | der Projektgründer konnte dreimal keine Steine entdecken; die vorhandenen lagen zu weit weg und waren zu klein | alte Stände laden einmalig etwas länger; Bewohner gehen um große Findlinge herum |
| E-49 | Wege entstehen aus Schritten: Die Bewohnersimulation zählt Tritte je Wegzelle, daraus werden Trampelpfad, Erdweg und Straße, die in der Wegsuche billiger sind und ohne Nutzung wieder zuwachsen | Wunsch des Projektgründers; man sieht, wie das Dorf lebt | das Raster hat 6 m, das Bild glättet es; Pfade stehen im Spielstand |
| E-50 | Die Gesinnung der Kreatur bestimmt, was sie frisst: gut keine Menschen, böse alles, dazwischen Menschen nur in größter Not. Gute Tiere bekommen Fisch, Honig, Brot und eine Mahlzeit von Dorfbewohnern | Wunsch des Projektgründers | Kühe und Schafe sind jetzt echte Beute mit Nachwuchs (`livestock.gd`), nicht mehr nur Bild |
| E-51 | Der Spieler wählt den Körper unabhängig von der Gesinnung: Pflegeplan an der Kreatur (nach Laune, schlank, rund, muskulös) und Kost je Futterstätte | „macht es dem Spieler schwer, selber zu wählen“ | der Plan ist eine Neigung; Hunger, Lob und Strafe gehen vor |
| E-52 | Training ist eine eigene Handlung: Die Kreatur reißt Bäume aus und stemmt Felsen. Was sie dabei fallen lässt, hebt sie wieder auf | Wunsch des Projektgründers; sonst rodete ein trainierendes Tier den Wald | |
| E-53 | Der Gott ruft Wetter für die ganze Insel; es hält vier Minuten, dann entscheidet wieder die Natur | einfach zu verstehen, klare Folgen, im Netz ein einziger Wunsch | örtliche Wetterlagen gibt es nicht, dafür bleibt das Regenwunder |
| E-54 | Zweites Volk ist Entwurf B, das Nebelvolk; gewählt vom Projektgründer am 28.12.2026. Beschrieben wird jedes Volk in `folks.json` | Baustil, Tracht, Namen, Vorlieben und eine Eigenheit lassen sich ohne Code ergänzen | gilt für neue Welten, alte Spielstände behalten ihre Dörfer |
| E-55 | Die Herkunft eines Bewohners steckt in der Familiennummer (Volk × 64 + Name) | kein neues Feld in Spielstand und Netz, alte Stände laden unverändert, und Zugezogene behalten Namen und Tracht | höchstens 64 Familiennamen je Volk |
| E-56 | Das Nebelvolk wechselt den Gott nur nachts, wenn seine Eule wach ist | eine Eigenheit, die man spürt und über die man lachen kann | die Bekehrung kann bis zum Abend warten, eine Meldung sagt es dem Spieler |
| E-57 | Grollmar hält jede Abmachung, der Spieler darf sie brechen | der Wortbruch ist eine Entscheidung mit Folgen, kein Zufall | in der Waffenruhe sind Überfälle und Strafblitze ausgesetzt, um freie Dörfer wirbt er weiter |

## Widersprüche in den Vorgaben

| Thema | Widerspruch | Umgang |
|---|---|---|
| Sprachausgabe | Das Konzept fordert Stimmen für die Berater. In früheren Projekten wurden künstliche Stimmen und eigene Aufnahmen abgelehnt. | Untertitel und Lippenbewegung vorhanden, Zeilen sind einzeln benannt und können Tonspuren bekommen. **Entschieden am 27.12.2026:** Stimmen nur mit wirklich guten Aufnahmen, nichts Künstliches. |
| Grafiktechnik | Kapitel 04 nennt Lumen und Nanite aus der Unreal Engine, gewählt ist Godot. | Ziel ist die Wirkung, nicht die Technik; umgesetzt mit Godot-Mitteln |
| AAA-Anspruch | Umfang und Budget eines großen Studios stehen einem kleinen Projekt gegenüber. | wenige Inhalte vertiefen, Lücken offen benennen |
| Moral | „Gut und Böse“ und zugleich „keine binäre Moral“ | sechs Achsen, daraus gemischte Erscheinung |

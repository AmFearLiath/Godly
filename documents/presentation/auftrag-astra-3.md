# Auftrag an Astra, Runde 3: Eine Kreatur mit Seele, ein Land mit Jahreszeiten

Stand 27. Dezember 2026. Runde 2 ist übernommen und mit dem Spielstand zusammen geprüft: alle 18 Testreihen, Netztest, ein alter Spielstand, auf „hoch“ 63 bis 86 Bilder je Sekunde. Handwerk, Gespanne, Siedlerboot und Gerüste sind ein großer Sprung. Die früheren Aufträge bleiben als Nachschlagewerk: [Runde 1](auftrag-astra-1.md), [Runde 2](auftrag-astra-2.md). Was dort offen war, steht hier neu geordnet.

Reihenfolge nach Wirkung beim Spielen. Lieber einen Abschnitt ganz fertig als alle halb.

## 0 · Kurze Korrekturen zuerst

- **Werkzeugköpfe leuchten hellblau.** Hacke, Spitzhacke und Hammer wirken wie Glas (`handgriffe.jpg`). Gewünscht: dunkles, stellenweise blankes Eisen.
- **Gesichtstuch der Wegelagerer** sieht von vorn wie ein roter Bart aus (`kapuzen.jpg`). Besser dunkel oder gemustert und mit Knoten.
- **Volle böse Gesinnung** taucht das ganze Bild in Rot; Boden, Häuser und Leute lassen sich kaum trennen. Ansehen mit `cmd:alignment -1,wait:6,look:village:40:0.7:0.4,shot`. Der Schrecken soll aus Licht, Rauch, Glut und Material kommen, Farben bleiben unterscheidbar.
- **Ruckler bei Wundern:** Deine Messung zeigt Spitzen bis 50 ms, am stärksten Nahrung und Regen. Bitte herausfinden, was beim ersten Auftritt entsteht (Partikel, Netze, Materialien), und es beim Laden vorbereiten. Ziel: kein Bild über 25 ms.

## 1 · Die Kreatur (Hauptteil dieser Runde)

Sie ist die Hauptfigur und lernt, fühlt und zaubert; man sieht es ihr nur zu wenig an.

- **Gesicht:** Lachen, Staunen, schlechtes Gewissen, Zähnefletschen, Zunge, Blinzeln, Müdigkeit. Stimmung und Bedürfnisse stehen bereits an der Kreatur (`life.list`), Lob und Strafe kommen als Ereignis.
- **Eigene Bewegung je Handlung** nach `modules/life/acts.json`. Zuerst fressen, trinken, schlafen, tanzen, kämpfen, dann Bauen, Pflanzen, Löschen, Trösten.
- **Zauber:** Bei `practice`, `spell_water`, `spell_nature`, `spell_fire`, `spell_storm` zeigen Maul, Pranken und Fell das Element.
- **Hochheben:** Haltung, Mimik und Fell im Wind. Ansehen mit `bring:village+95+50,look:creature:22:0.6:0.3,lift`.
- **Fell** nass, verrußt, glänzend, verschneit; aus der Nähe weniger bandartig.
- **Gesinnung am Körper:** Der Wandel zwischen gut und böse soll über Hörner, Augen, Zähne und Haltung weiter wachsen, nicht nur über die Farbe.
- **Weitere Arten** nur als Entwurfsbilder; ihre Zahl entscheidet der Projektgründer.

## 2 · Jahreszeiten

Neu und fertig für dich: der Shaderwert `omg_season` und `sky.season`. 0 ist Frühling, 1 Sommer, 2 Herbst, 3 Winter, dazwischen fließend, nach 3 geht es weich zurück zu 0 (Bereich 0 bis 4). Zum Ansehen: `cmd:season 2.5`. Im normalen Spiel bleibt es noch Sommer, bis dein Bild da ist; danach schalte ich den Kalender ein und lasse Ernte, Holzbedarf und Wetter mitgehen.

- **Laub und Gras:** Blüte, sattes Grün, Gold und Rot, kahl oder verschneit. Nadelbäume bleiben grün. Übergang je Baum leicht versetzt.
- **Boden und Dächer:** Schnee auf flachen Flächen, Laub am Waldrand, Reif am Morgen. Wege bleiben als Wege lesbar.
- **Luft:** Pollen, Glühwürmchen, fallendes Laub, Schneefall statt Regen.
- **Felder:** Deine vier Stufen dürfen der Jahreszeit folgen statt der Uhr.
- **Leute:** im Winter Schal oder Umhang, Atemwolken nur nah an der Kamera.

Die Jahreszeit darf kein eigenes Netz je Baum brauchen; Farbe und Ausblenden im vorhandenen Shader genügen.

## 3 · Tiere

- **Kulisse wie die Hühner, ganz bei dir:** Schafe und Kühe am Dorfrand, Hunde und Katzen im Dorf, Vogelschwärme, die bei Wundern auffliegen, Möwen am Hafen.
- **Modelle für echte Wildtiere, die ich danach in die Simulation setze:** Hirsch, Reh und Wolf unter `assets/models/fauna/deer.glb`, `doe.glb`, `wolf.glb`, mit Stehen, Gehen, Rennen, Fressen, Liegen. Bitte dieselbe Technik wie bei den Bewohnern (Bewegungstextur, ein Zeichenaufruf je Art), damit fünfzig Tiere nichts kosten.

## 4 · Kämpfe und Begebenheiten

Diese beiden Dinge baue ich gerade parallel; sie kommen zuerst mit vorhandenen Bewegungen und Zeichen aus und erscheinen auf `origin/entwicklung`, während du arbeitest:

- **Bewohner stellen sich den Wegelagerern entgegen** (`finds/gang.gd`). Wünschenswert: Mistgabel, Dreschflegel und Fackel in der Hand der Verteidiger, Staub und Funken beim Schlag, ein getroffener Räuber humpelt. Alle 32 Bewegungsplätze sind belegt; für Einzelfiguren reicht eine Haltung im Shader wie bei `held-wriggle`.
- **Begebenheiten mit Entscheidung:** Fremde, Feste, Streit und Unglück als Fenster mit Bild, Text und zwei bis drei Antworten (`modules/tales`). Je Begebenheit wäre ein gemaltes Kopfbild im Stil des Titelbilds schön, 1024 × 384, unter `assets/ui/tales/<name>.png`. Fehlt das Bild, erscheint das Zeichen der Begebenheit.

## 5 · Landschaft und offene Reste

- **Tiefe:** Türme, Terrassen, Brücken und Ruinen im Mittel- und Hintergrund, Dunst und Gegenlicht. Das ist laut [Kapitel 19](../19-art-bible.md) der größte Abstand zu den Vorlagen.
- **Laub** mit mehr und kleineren Blättern, ohne mehr Kosten in der Ferne.
- **Wasser:** Uferschaum, Gischt am Wasserfall, nasse Wege bei Regen, Tropfen auf Dächern.
- **Wald- und Nahrungswunder:** Bäume wachsen sichtbar, Körbe und Garben fallen, die Festtafel ist gedeckt.
- **Übrige Rohmodelle** aus `art/staetten.py` und einzelne fehlende Schindeln bei Schaden.
- **Oberfläche:** ein kurzer Auftritt, wenn die Gesinnung eine Schwelle überschreitet, dazu Klänge je Gesinnung.

## Spielregeln für die Zusammenarbeit

1. **Ausgangspunkt** ist der neueste Stand von `origin/entwicklung`. Bitte einen neuen Zweig anlegen, zum Beispiel `feature/kreatur-und-jahreszeiten`. Kleine, in sich geschlossene Commits.
2. **Dein Bereich:** `modules/fx`, `modules/hud`, `modules/shell`, `modules/sky`, `settlement/crowd.gd`, `settlement/portraits.gd`, `life/puppet.gd`, `structures/trim.gd`, `structures/joinery.gd`, `assets`, `shaders`, `art`, `tools/crowd_bake.gd`. Claude ändert dort nur das Nötigste.
3. **Claudes Bereich:** alles, was rechnet oder gespeichert wird, also `native/`, Dörfer, Glaube, Wunderwirkung, Kreaturenverhalten, Reisen, Entdeckungen, Begebenheiten, Netz und die Texte dazu. Fehlt ein Ereignis oder ein Wert, bitte im Zweig vermerken.
4. **Effekte sind nur Bild:** kein Einfluss auf die Simulation, kein Eintrag im Spielstand, kein Zufall aus der Simulation.
5. **Leistung:** Auf „hoch“ läuft das Dorf aus 85 m mit rund 66, die Kreatur aus 16 m mit 63 Bildern je Sekunde. Dort ist höchstens eine halbe Millisekunde frei. Messen mit `sh tools/leistung.sh stufen=2` und `sh tools/leistung.sh wunder=1`, ohne andere Programme daneben.
6. **Sehen:** `sh tools/bild.sh ablauf probe plan="play,look:village:12:0.4:0.25,shot"`. Weitere Schritte: `cast:lightning:village:0.2`, `cart:60` mit Ziel `karren`, `scout:dorf1:0.5` mit Ziel `kundschafter`, `zug:0.5` mit Ziel `zug`, `cmd:season 3`. Modelle zeigt `sh tools/bild.sh studio probe body=teile of=bath,helix`.
7. **Prüfen:** `sh tools/pruefen.sh` und `sh tools/test.sh`. „Bewegung reduzieren“ beachten, alte Spielstände müssen laden.
8. **Herkunft** jedes neuen Bilds, Klangs und Modells in `LIZENZEN.md` eintragen, KI-erzeugte ausdrücklich.
9. **Übergabe** wie in [astra-2.md](astra-2.md): was fertig ist, was offen bleibt, Messwerte. Bildproben bitte verkleinert (Breite 1280, unter 250 KB), der Ordner hat inzwischen 47 MB.

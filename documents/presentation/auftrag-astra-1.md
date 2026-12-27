# Auftrag an Astra, Runde 1 (übernommen am 27. Dezember 2026)

> Erledigt ist, was in [astra.md](astra.md) steht. Offene Punkte führt der [aktuelle Auftrag](auftrag-astra.md) weiter.

Stand 27. Dezember 2026, gesichtet am laufenden Spiel (`495ba94`). Reihenfolge nach Wirkung: Was oben steht, fällt beim Spielen zuerst auf.

## 1 · Oberfläche, die sich mit dem Spieler wandelt (Wunsch des Projektgründers, zuerst)

Die Oberfläche soll deutlich besser werden und sichtbar zeigen, was für ein Gott man ist. Heute sieht sie bei guter und böser Spielweise gleich aus: `modules/hud/ornament.gd` trägt Nachtblau und Gold als feste Farben ein, nur das Machtglas und einzelne Kanten im Menü folgen der Gesinnung. Verlangt ist der fließende Wandel, siehe Kapitel 07 und 19.

| | Göttlich | Irdisch | Höllisch |
|---|---|---|---|
| Flächen | helles Elfenbein, Marmor, sanftes Leuchten | Pergament, Holz, Leder | schwarzer Stein, Risse mit Glut |
| Rahmen | runde Bögen, Gold, Federn und Ranken | schlichte Beschläge, Nägel, Kordel | spitze Zacken, Eisen, Dornen und Hörner |
| Symbole | hell gefasst, Strahlenkranz | wie geschnitzt | glühend eingebrannt |
| Bewegung | schwebt und glänzt | ruhig, leicht federnd | flackert, zuckt, raucht |
| Klang | Glöckchen, Harfe | Holz, Papier | Stein, Glut, Knurren |

**Verhalten**

- Der Wandel ist stufenlos. `Omg.look.weights` liefert die Anteile göttlich, irdisch, höllisch; sie ergeben zusammen 1. Auch gemischte Spieler bekommen ein stimmiges Bild, etwa Gold mit ersten Rissen.
- Farben und Formwerte kommen aus `game/framework/appearance.json` über `Omg.look.color(…)` und `.value(…)`. Neue Werte dort ergänzen, keine festen Farben im Code.
- Shader lesen `omg_divine`, `omg_infernal`, `omg_glow` und `omg_gold`; damit wandeln sich Flächen in jedem Bild, ohne neu aufgebaut zu werden. Alles Übrige hört auf `Omg.look.changed`.
- Einzelne Taten zeigen sofort Wirkung: Eine gute Tat lässt den Rahmen kurz aufleuchten, eine böse zieht einen Riss, der wieder verheilt. Das Ereignis `alignment {deed, divine, infernal}` meldet sie.
- Wer eine Schwelle überschreitet, bekommt einen kleinen Auftritt: Ranken wachsen oder Hörner brechen durch den Rahmen, Wappen und Mauszeiger verwandeln sich.
- Anordnung, Größe und Bedienung bleiben immer gleich, nur das Aussehen wechselt.

**Umfang:** Spielanzeige, Wunderleiste, Machtglas, Bauleiste mit Rubriken und Kacheln, Landformung, Auftragsmenü der Kreatur (T), Infokarten, Aufgabentafel, Sprechblasen, Meldungen, Inselkarte, Kapitelabschluss, Pause, Einstellungen und „Neues Spiel“ mit Inselvorschau.

**Was sonst noch fehlt:** eigene Symbole für Rubriken und Kreaturenaufträge, ein Mauszeiger, der zeigt, was die Hand gerade tun kann, größere und klarere Kacheln in der Bauleiste, weiche Übergänge beim Öffnen und Schließen.

**Fertig, wenn** dieselbe Ansicht bei Gesinnung 1, 0,5, 0, −0,5 und −1 fünf klar verschiedene, stimmige Bilder ergibt, Text überall gut lesbar bleibt (Kontrast mindestens 4,5 zu 1, auch bei Nacht und 140 Prozent Textgröße) und der Wechsel nicht ruckelt. Ansehen mit `plan="play,cmd:alignment_-1,wait:2,shot"`; im Spiel mit F10 und dem Befehl `alignment -1`.

## 2 · Effekte

| Was | Heute | Ziel | Ort |
|---|---|---|---|
| Blitz | ein gerader weißer Balken | verzweigte, flackernde Entladung, Lichtblitz auf Häusern und Boden, Funken, Brandfleck, Nachleuchten | `miracles.gd` `_bolt`, `sky.gd` `flash` |
| Regen | graue Stäbe vor der Kamera | feine, weiche Fäden, Spritzer auf Dächern und Boden, nasse Wege, dunkle Wolke über dem Wirkungskreis | `miracles.gd`, `sky.gd` |
| Feuer | helle Flecken, die über dem Dach schweben | Flammen, die am Balken lecken, Glut, Funkenflug, aufsteigender Rauch, verkohltes Holz, schwelende Reste | `fx.gd` `_flame`, `burst("smoke")` |
| Feuerball | Kugel und Staubwolke | Schweif im Flug, Druckwelle, Erdbrocken, Krater mit Glut | `miracles.gd`, `fx.gd` |
| Heilung | nur das grüne Siegel | aufsteigende Lichtfäden, sanftes Leuchten um geheilte Menschen und Tiere | `fx/seals.gd` |
| Nahrung, Wald | nur das Siegel | Körbe und Garben fallen herab; Bäume wachsen sichtbar aus dem Boden, Blüten und Blätter wirbeln | `fx/seals.gd`, `flora` |
| Einsturz | Staubwölkchen | Staubwand am Boden, rieselnde Steine, splitterndes Holz je Material | `fx.gd` `_on_broke` |
| Reparatur | Magischer Baustaub | Aufsteigende Staubwölkchen, schwebende Holz- und Steinfragmente, die sich passgenau zusammensetzen, sichtbare Wiederherstellung beschädigter Gebäudeteile, dezente materialabhängige Funken und abschließendes magisches Aufleuchten | `fx.gd` `_on_repaired` |
| Landformung | keiner | aufreißende Grasnarbe, rollende Erdklumpen, Staub | Ereignis `land_shaped` |
| Stätten | kleine Funken | Gabe steigt als Licht vom Altar auf, Opfer mit dunkler Glut, Nebel und Augen am Orakel, Lichtsäule der Wunderstätte, Funken in der Schmiede, Mehlstaub an der Mühle | Ereignisse `work_used`, `feast`, `pilgrims` |
| Glaubenswechsel | keiner | Welle in der Farbe des Gottes läuft durchs Dorf, Banner wechseln | Ereignis `converted` |
| Hand | leuchtende Zeichen | eigene Geste je Wunder, Schweif beim Werfen, Grollmars Hand mit dunklem Rauch | `modules/hand`, `modules/touch` |

**Die Kreatur zaubert jetzt selbst** (Regen, Heilung, Feuer, Blitz) und übt in der Wunderarena. Handlungen `practice` und `spell_water`, `spell_nature`, `spell_fire`, `spell_storm`: Maul, Pranken und Fell sollen das Element zeigen.

**Händlerkarren** fahren zwischen Dörfern (`modules/journeys`, Bild in `_make`): Zugtier, wechselnde Ladung, drehende Räder. Für Siedler, die per Boot kommen, fehlt das Boot.

**Wolken über unbekanntem Land** (`shaders/veil.gdshader`): weichere Ränder, plastischere Ballen, ein schöner Moment beim Aufreißen. Sie kosten auf „hoch“ schon 0,7 bis 3 ms je Bild und dürfen nicht teurer werden. Dazu passend die Wolken auf der Inselkarte (`shaders/atlas.gdshader`).

**Neu im Spiel, noch ohne Bild.** Zwei Wunder am selben Ort verbinden sich. Das Ereignis `combo {kind, pos, radius}` meldet `storm` (Unwetter mit mehreren Blitzen), `firestorm` (Funkenregen), `steam` (Dampfwolke), `jungle` (Urwald), `harvest` (goldener Segensregen), `banquet` (gedeckte Tafel) und `grove` (leuchtender Heilhain).

## 3 · Animationen der Bewohner

Vorhanden sind 16 allgemeine Bewegungen. Alle Berufe teilen sich Hacken, Ernten und Hämmern.

- **Eigene Arbeit je Beruf:** säen, mähen, sägen, Steine klopfen, schmieden, Teig kneten, weben, predigen, Wache stehen.
- **Werkzeug und Last in der Hand:** Axt, Hacke, Hammer, Korb, Balken, Sack, Eimer. Die Last steht in `carry_kind` (0 Nahrung, 1 Holz, 2 Stein).
- **Gefühle:** staunend nach oben zeigen, niederknien, kopflos fliehen mit erhobenen Armen, sich ducken, trauern, sich umarmen, lachen.
- **Alltag:** auf Bänken sitzen, am Stand feilschen, Wasser schöpfen, Kinder spielen Fangen, Feiernde tanzen im Kreis.
- **Kampf:** ausholen, abwehren, taumeln, fallen.
- **Übergänge:** heute 0,3 Sekunden Überblendung. Weicher beim Losgehen, Anhalten und Drehen.

## 4 · Kreatur

- **Gesicht:** Zunge, Lachen, Staunen, schlechtes Gewissen, Zähnefletschen, Blinzeln passend zur Stimmung.
- **Handlungen mit eigener Bewegung:** fressen, trinken, schlafen, tanzen, trösten, pflanzen, löschen, kämpfen, trainieren am Übungsplatz, vorführen in der Arena, schmollen, Pfote geben. Die Liste steht in `modules/life/acts.json`.
- **Fell:** Strähnen wirken unter zehn Metern wie Bänder; nasses, verrußtes und glänzendes Fell je nach Erlebnis.
- **Weitere Arten:** Entwürfe mit klar anderer Gestalt, etwa ein gepanzertes und ein gefiedertes Tier. Bitte dasselbe Skelettschema verwenden, damit Vererbung und Verhalten passen.

## 5 · Gebäude

- **Meine 40 Modelle** (`art/staetten.py`, `game/assets/models/decor/`) sind Rohfassungen: Altar, Orakel, Monument, Schmiede, Backofen, Webstuhl, Teleskop, Windmühlenflügel, Kreaturenhort, Futtertrog, Brunnen, Marktstand, neu auch Heilbad (`bath`), Kreaturenschule (`lectern`), Wunderarena (`spellring`) und Genomheiligtum (`helix`). Bitte in deinem Stil ersetzen, Dateinamen und Abmessungen behalten.
- **Bauphasen** mit Gerüst, Balkenstapel und arbeitenden Leuten, statt schwebender Teile.
- **Schadensstufen:** Risse, fehlende Schindeln, Ruß, Notstützen.
- **Göttliche und höllische Fassung** der Stätten: heller Marmor mit Gold, schwarzer Stein mit Glut.
- **Leben:** Rauch aus Schornsteinen, Schattenrisse hinter Fenstern, drehende Mühlenflügel, wehende Wäsche.
- **Felder** mit sichtbarer Frucht in vier Stufen, vom Keimling bis zur Garbe.

## 6 · Landschaft und Stimmung

- Dunst, Gegenlicht, tiefere Schatten, Lichtstrahlen am Morgen, Glühwürmchen in der Nacht. Die Nacht muss lesbar bleiben.
- Baumkronen mit feinerem Laub, Wind in Gras und Ästen, fallende Blätter.
- Wasser: Ufersaum, Schaum, Spiegelung, Fische, Gischt am Wasserfall.
- Mittel- und Hintergrund: Terrassen, Ruinen, Brücken, Türme am Horizont.
- Nutz- und Wildtiere: Schafe, Rinder, Hunde, Rehe, Vögel als reine Kulisse wie die Hühner.
- Vier Jahreszeiten als Farb- und Laubfassungen.

## Spielregeln für die Zusammenarbeit

1. **Ausgangspunkt** ist `origin/entwicklung`, Arbeit in einem eigenen Zweig, zum Beispiel `feature/effekte-animationen`. Kleine, in sich geschlossene Commits.
2. **Dein Bereich:** `modules/fx`, `modules/hud`, `modules/shell`, `modules/sky`, `settlement/crowd.gd`, `settlement/portraits.gd`, `life/puppet.gd`, `structures/trim.gd`, `structures/joinery.gd`, `assets`, `shaders`, `art`. Claude ändert dort nur das Nötigste.
3. **Claudes Bereich:** alles, was rechnet oder gespeichert wird, also `native/`, Dörfer, Glaube, Wunderwirkung, Kreaturenverhalten, Netz, Texte neuer Mechaniken. Fehlt ein Ereignis oder ein Wert, bitte im Zweig vermerken.
4. **Effekte sind nur Bild:** kein Einfluss auf die Simulation, kein Eintrag im Spielstand, kein Zufall aus der Simulation.
5. **Leistung:** Auf „hoch“ läuft das Dorf aus 85 m mit 64 Bildern je Sekunde. Mehr als eine Millisekunde zusätzlich ist dort nicht frei. Messen mit `sh tools/leistung.sh`, beim Wirken mit `sh tools/leistung.sh wunder=1`; kein Wunder soll ein Bild über 33 ms verlängern.
6. **Sehen:** `sh tools/bild.sh ablauf probe plan="play,look:village+22+14:32:0.5:0.6,cast:lightning:village+22+14:0.12,shot"` fotografiert jedes Wunder. Modelle zeigt `sh tools/bild.sh studio probe body=teile kinds=altar,smithy`.
7. **Prüfen:** `sh tools/pruefen.sh` und `sh tools/test.sh`. Einstellung „Bewegung reduzieren“ beachten.
8. **Herkunft** jedes neuen Bilds, Klangs und Modells in `LIZENZEN.md` eintragen, KI-erzeugte ausdrücklich.

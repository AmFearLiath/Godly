# Auftrag an Astra, Runde 4: Hand und Tier als Team, eine Welt, die Bescheid sagt

Stand 27. Dezember 2026, geschrieben während Runde 3 noch läuft. **Bitte Runde 3 in Ruhe zu Ende bringen**; dieser Auftrag schließt daran an. **Abgeschlossen, der aktuelle Auftrag steht in [auftrag-astra.md](auftrag-astra.md).** Frühere Aufträge: [Runde 1](auftrag-astra-1.md), [Runde 2](auftrag-astra-2.md), [Runde 3](auftrag-astra-3.md).

## Dein Zwischenstand

Deine Commits bis `382deb5` sind schon übernommen und liegen auf `origin/entwicklung`: Streicheln, Klaps, Halsband, Leine, Zeigegeste, Mimik, Eisen, Tücher, vorbereitete Wunder. Streicheln und Klaps sitzen am Kopf, die Leine hängt glaubwürdig durch. Herbst und Winter sehen schon im Entwurf hervorragend aus.

Vor der Übergabe bitte `origin/entwicklung` in deinen Zweig holen. Dort ändert sich `fx/bond.gd` an einer Stelle (`toggle`, `release`, `_follow`): Die Leine ruft das Tier nicht mehr alle 0,7 Sekunden, sondern nutzt die echte Leine aus Abschnitt 1.

## 0 · Kurze Korrekturen

- **Maul beim Streicheln und Aufhorchen:** Es steht weit offen und zeigt alle Zähne, das liest sich als Drohung. Beim Streicheln Augen halb zu und Maul geschlossen oder Zunge, beim Aufhorchen Maul zu, Ohren hoch, Kopf schief.
- **Nach dem Klaps** steht die Hand klein und weit neben dem Tier (Probe `shy`). Schöner wäre, wenn sie in einem kurzen Bogen in seiner Nähe ausschwingt.
- **Leuchtflecken im Fell** überstrahlen bei Sonne die Fellzeichnung. Am Tag ruhiger, nachts darf es leuchten.
- **Herbst:** Büsche an den Häusern sind einheitlich grell orange. Zwei bis drei Töne, einzelne Büsche schon kahl.

## 1 · Die Leine als richtiges Werkzeug

Ich baue dazu die Mechanik, du das Bild. Sie steht an der Kreatur und gilt für alle Mitspieler:

`c.lead` ist leer oder `{"who": Spieler, "at": Ort, "tied": bool}`. Handlungen: `leash {id}`, `leash_tie {id, at}`, `leash_off {id}`; an der Hand folgt `at` von selbst dem Zeiger ihres Spielers. Leinen am Pflock und in fremder Hand zeichnet vorerst schlicht `life/tethers.gd` mit deiner `lead.gd`. Ereignis: `leash {id, state}` mit `on`, `tied`, `off`.

- **Angebunden:** ein Pflock mit Ring, der beim Festmachen in den Boden fährt; die Leine liegt locker, das Tier läuft im Kreis darum. Beim Ableinen springt der Pflock heraus.
- **Zug:** Will das Tier woanders hin, spannt sich die Leine, es stemmt sich dagegen oder zerrt. Folgt es gern, hängt sie durch.
- **Fremde Hände:** Führt ein Mitspieler sein Tier, sieht man auch dessen Leine.
- **Halsband nach Gesinnung:** Blüten und Gold, Leder, Dornen und Kette.

## 2 · Aufträge, die man sieht

- **Zeigen:** Die Geste je Art des Auftrags leicht verschieden: sanft öffnen bei guten, kurz und hart bei bösen.
- **Antwort des Tiers:** Nicken und Losgehen, Kopfschütteln mit Begründung in der Haltung (müde, hungrig, beleidigt). Ereignisse `order_done` und `order_refused` sind da.
- **Neue Tat `chase`:** Das Tier jagt Wegelagerer. Anlauf, Bellen, Nackenfell hoch, danach stolzes Schütteln. Kommt als Tat in `acts.json`.
- **Tragen:** Holz und Stein sichtbar im Maul oder unter dem Arm, je nach Größe.

## 3 · Hinweise in der Welt

Neu ist das Modul `modules/alerts`: Es weiß, wo gerade etwas los ist (Wegelagerer, Kampf, Überfall, Brand, Begebenheit), stellt ein Zeichen über den Ort und einen Pfeil an den Bildrand. Mein Bild dafür ist schlicht. Von dir wünsche ich mir:

- **Marke und Randpfeil** (`alerts/markers.gd`) im Stil der Wundersiegel, wandelbar nach Gesinnung, gut lesbar bei Nacht, Regen und Schnee.
- **Lichtsäule am Ort** (`alerts/beacon.gd`): dezent, aus der Ferne sichtbar, aus der Nähe kaum.
- **Das Dorf reagiert:** Jemand läutet die Glocke, Leute zeigen in die Richtung, Fackeln gehen an, Türen schlagen zu.
- **Karte:** ruhiger Puls statt roter Punkte.

## 4 · Was aus Runde 3 bleibt

In dieser Reihenfolge, soweit noch offen:

1. Jahreszeiten fertigstellen. Sobald dein Stand übernommen ist, schalte ich den Kalender ein.
2. Tiere: Kulisse im Dorf und die drei Modelle Hirsch, Reh, Wolf.
3. Kämpfe: Mistgabel, Dreschflegel und Fackel für die Verteidiger, humpelnder Räuber.
4. Kopfbilder der zwölf Begebenheiten, 1024 × 384, unter `assets/ui/tales/<name>.png`. Namen: `minstrel`, `fence`, `fever`, `goat`, `stranger`, `feast`, `prophet`, `castaway`, `turncoat`, `ride`, `hunger`, `star`. Die Texte stehen in `modules/tales/locale/de.json`.
5. Tiefe der Landschaft: Türme, Terrassen, Brücken und Ruinen im Hintergrund.
6. Wasser, Laub, übrige Rohmodelle und Auftritt beim Gesinnungswechsel.

Passt nicht alles in diese Runde: lieber 1 bis 4 ganz als alles halb.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) unverändert, dazu:

- **Leistung:** Der Stand liegt auf „hoch“ jetzt bei 59 bis 82 Bildern je Sekunde, die Kreatur aus 16 m bei 59 bis 60. Dort ist nichts mehr frei. Was neu hinzukommt, muss an anderer Stelle eingespart werden, am ehesten bei Fellschalen und Zeichenaufrufen im Dorf.
- **Dein Bereich wächst** um `alerts/markers.gd`, `alerts/beacon.gd` und `life/tethers.gd`. Was dort steht, darfst du ganz ersetzen; die Liste der Meldungen kommt aus `alerts.view()`.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-3.md`. Dazu bitte zwei Zeilen, welche Punkte aus dieser Runde du schon angefangen hast.

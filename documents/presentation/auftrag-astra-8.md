# Auftrag an Astra, Runde 8: Ein zweites Volk, ein Gott mit Gesicht und Leben auf dem Wasser

> Erledigt und ins Spiel übernommen am 28. Dezember 2026, siehe [Übergabe](astra.md). Offen sind F und G, sie stehen im [aktuellen Auftrag](auftrag-astra.md).

Stand 28. Dezember 2026. Runde 7 mit beiden Nachträgen ist vollständig übernommen und liegt auf `origin/entwicklung`. Die Tafeln, die Hornkrone, der zugefrorene Hafen und die Auswahl auf der Klippe sehen großartig aus. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/zweites-volk`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb. Punkt 1 braucht zwischendurch eine Entscheidung des Gründers, solange geht es mit Punkt 2 weiter.

## Was aus deinen Hinweisen geworden ist

- **Treppe am Tempel:** Sie endet jetzt vor dessen Stufen. Keine Lauffläche steckt mehr im Boden. Auf sanfteren Aufgängen sind die Platten bis zur nächsten verlängert, `basis.z` der Stufen ist dort bis 2,4-mal so lang. Bitte prüfe, ob der Stein dabei verzerrt; die Maserung sollte sich nach Weltmaß richten.
- **Ruckler beim ersten Nahrungswunder:** Es war die Bauplatzsuche, sie prüfte jeden Platz gegen alle Gebäude. Statt 25 braucht sie unter 3 ms, und jedes Dorf kommt in einer anderen Sekunde an die Reihe.
- **Hafen:** Fischgestell, Netz und Korb stehen an jedem Hafen, auch in alten Spielständen.
- **`leistung.sh teile=1`** versteht jetzt auch `creature:16` und `storm:85`.
- **Die Wahl der Kreatur** ist am Spielstart angeschlossen, samt Erbgut, Wesen, Spielstand und Netz. Beschrieben sind beide Arten in `life/species.json`, dort stehen auch die Trefferflächen. Ringelschweif trägt jetzt ererbte Fellfarben von Fuchsrot bis Sandgold; ich habe dafür vier Zeilen in `puppet_ringel.gd` (`dress`) geändert.

## Nachtrag vom 28. Dezember: Wünsche des Gründers

Der Gründer hat gespielt und fünf Dinge genannt, die ins Bild gehören. **Bitte erst das zweite Volk fertig machen, dann A bis E, danach weiter mit Punkt 3.** F und G sind Feinschliff aus meiner Arbeit und haben Zeit.

### A · Kühe und Schafe neu bauen

„Viel zu grob erstellt, sie erfüllen den Qualitätsstandard nicht.“ Aus sechs Metern sieht man am Schaf lose Kugeln und an der Kuh offene Kanten zwischen Hals, Schulter und Rumpf, dazu weiche Farbflecken statt einer Zeichnung.

- Ein geschlossener Körper ohne sichtbare Nähte und Facetten, mit Schulter, Hüfte, Gelenken und Hufen. Messlatte sind Brumm und die Hirsche.
- **Kuh:** breites Maul, Wamme, Euter, klar begrenzte Flecken, Glocke am Halsband. **Schaf:** dichte Wolle mit Locken statt Kugeln, freies Gesicht, dünne Beine, im Frühling Lämmer.
- Je Tier mindestens drei Farbschläge und zwei Größen, damit eine Herde nicht aus Kopien besteht.
- Hund, Katze, Esel und Hühner bitte mit prüfen und angleichen.
- Quelle ist `art/fauna.py`, Anzeige `fx/fauna.gd` und `fx/meadow.gd`. Bewegungen und Namen bleiben.
- Abnahme: Bild aus sechs Metern neben der Kreatur, dazu eines aus 28 Metern.

### B · Marktplatz und Brunnen

Der Platz liegt wie ein graues Quadrat mit harten Kanten auf der Wiese.

- Runder, gewachsener Platz: Pflaster in Bögen, unregelmäßiger Rand, einzelne Steine laufen ins Gras aus, Moos in den Fugen. Wege münden ohne Kante ein. Er folgt dem Boden, statt auf ihm zu liegen.
- Der Brunnen wird der Mittelpunkt: verwitterter Stein, Stufe zum Sitzen, Wasser mit Überlauf, etwas Grün. Türkis und Glanz deutlich zurücknehmen.
- Drumherum Leben: Linde mit Rundbank, Blumenkübel, Marktstände mit Ware, Laternen.
- Für beide Völker, nach Gesinnung und Jahreszeit verschieden. Maße, Laufwege und der Eintrag `plaza` in `works.json` bleiben.

### C · Wellen im Hauptmenü

Rechts, auf der bösen Seite, laufen die Wellen als waagerechte Streifen über Ufer und Bäume. Das sieht nach Bildstörung aus, nicht nach Wasser. Der Teil steht in `shell/horizon.gdshader` hinter `if(uv.y>.53)`.

- Maske genau auf die Wasserfläche, am besten als eigenes Graustufenbild neben `valley.png`. Bäume, Felsen und Ufer bleiben unberührt.
- Perspektive: hinten feine, flache Kräuselung, vorn größere Wellen. Bewegung zum Betrachter, nicht quer über das Bild.
- Statt aufgehellter Linien lieber die Spiegelung leicht verziehen und Glanzpunkte setzen. Linke Seite im selben Zug prüfen.

### D · Futter für die Kreatur

Ich baue gerade, dass die Gesinnung den Speiseplan bestimmt: Böse Kreaturen fressen auch Menschen, gute nicht, sie bekommen dafür andere Nahrung. Bis deine Modelle da sind, nehme ich vorhandene Teile.

- `decor/manger.glb`: großer Futtertrog aus Holz und Stein, 3,5 × 1,6 m, leer. Dazu die Füllungen `manger_fruit.glb` (Obst, Kürbis, Brot), `manger_honey.glb` (Honigkuchen und Waben) und `manger_meat.glb` (Fleisch und Knochen), gleicher Nullpunkt.
- **Stand 28.12., abends:** Das ist jetzt im Spiel. Der Spieler wählt an der Futterstätte die Kost, `life.fare(id, kreatur)` sagt dir `mixed`, `fruit`, `honey` oder `meat`. Kühe und Schafe kann die Kreatur wirklich fressen; ihre Plätze kommen deshalb aus `OmgLivestock.spots`, angebunden in `fx/meadow.gd` (`_join`, `_stamp`, `_check`). Bitte so lassen, wenn du die Tiere aus Punkt A einbaust.
- Neue Handlungen warten auf eigene Bewegungen, bis dahin leihen sie sich vorhandene: `eat_fish`, `eat_cattle`, `eat_tree`, `ask_meal` (bittet Dorfbewohner um Essen) und `heave` (stemmt Baum oder Felsen über den Kopf, gern mit Zittern, Schnaufen und stolzem Blick). Die Haltungen stehen in `puppet.gd` und `puppet_ringel.gd`.
- Bewegungen für beide Arten: aus dem Trog fressen, an Knochen nagen, etwas Kleines schnappen und hinunterschlucken. Bitte komisch statt blutig, zum Beispiel bleibt ein Hut übrig.

### E · Ringelschweif näher an deinen Entwurf

Vorlage und Messlatte ist [Entwurf C](art-c.jpg). Im Spiel wirkt er noch wie ein gedrungenes Plüschtier. Die Unterschiede, nach Wirkung sortiert:

- **Gestalt:** Im Entwurf langgliedrig und schlaksig, mit langen Armen, die fast den Boden berühren, langen Beinen, schmaler Taille und kleinem Kopf. Im Modell kurze Glieder, runder Rumpf und großer Kopf.
- **Gesicht:** schiefes, verschmitztes Grinsen, kleinere Augen mit schweren Lidern und Seitenblick, dunkelblaue Zeichnung auch über den Lidern, kleine Ohren. Im Modell große, starre Augen und ein festes Zahnlächeln.
- **Farbe:** Sandgold mit hellem Bauch und weichen Übergängen statt sattem Orange. Die Mitte legst du in `dress` neu fest, das Erbgut verschiebt sie weiter nach beiden Seiten.
- **Fell:** feine, lange, fließende Strähnen, die Mähne steht wie vom Wind zerzaust ab. Im Modell sind die Büschel kurz und grob.
- **Hände und Füße:** lange, ledrige, dunkelbraune Greiffinger, mit denen er Dinge zwischen zwei Fingern hält.
- **Schweif:** weiche, breite Ringe in Honig und Rehbraun statt harter dunkler Bänder.

Knochennamen, Formregler und Bewegungen bleiben. Wenn sich Kopf oder Rumpf verschieben, passe bitte `bulk` und `hull` in `life/species.json` an und prüfe es mit `plan="play:ringel,face:4"`. Abnahme: gleiche Haltung und Kamera wie im Entwurf, beide Bilder nebeneinander. Der Gründer schaut es sich danach an.

### F · Himmel über der Insel

Der Spieler ruft jetzt Sonne, Wolken, Nebel, Regen und Gewitter für die ganze Insel (Taste V, Leiste `hud/weather_bar.gd`, Zeichen `cloud`, `fog`, `thunder` und `snow` in `glyph.gd`).

- **Nebel** ist bisher nur eine gleichmäßige Trübung. Schöner wären ziehende Schwaden am Boden, über Wasser dichter, aus denen Dächer herausragen. Stärke: `sky.fog` von 0 bis 1.
- **Der Moment des Rufens:** Wolken ziehen sichtbar auf oder reißen auf, ein Sonnenstrahl fällt auf das Dorf, beim Gewitter grollt es erst in der Ferne. Auslöser ist die Tat `weather_<art>`.
- Leiste und Zeichen gern an deine göttliche Oberfläche angleichen.

### G · Wege aus Schritten

Aus Trampelpfaden werden Erdwege und gepflasterte Straßen (`settlement/trails.gd`). Gemalt werden sie bisher nur in den Boden. Randsteine, Grasbüschel in der Mitte und Pfützen nach Regen wären ein schöner Feinschliff, Stufe je Ort liefert `settlement.trails.level(ort)`.

## 1 · Ein zweites Volk

Bisher bauen alle Dörfer im selben Fachwerk. Die Vision verlangt Völker mit eigener Baukunst. Das wäre der größte sichtbare Schritt seit der Kreatur.

**Zuerst drei Entwürfe, der Gründer wählt**, wie damals bei der Kreatur. Je Entwurf ein Bild im Stil der Vorlagen: ein kleiner Platz mit Haus, Tempel und drei Leuten in Tracht, dazu eine Zeile, wie dieses Volk tickt. Ablage als `volk-a.jpg`, `volk-b.jpg`, `volk-c.jpg`. Vorschläge, gern auch eigene:

- **Dünenvolk:** Lehm, Kuppeln, Sonnensegel, blaue Kacheln
- **Nebelvolk:** steile Schindeldächer bis zum Boden, geschnitzte Giebel, Moos und Laternen
- **Lagunenvolk:** Schilf und Bambus auf Stelzen, Stege, bunte Tücher

**Nach der Wahl:**

- Bausatz `models/build/<stil>_*.glb` mit denselben Teilen, Maßen und Nullpunkten wie `timber_*`. Welche Teile es gibt, zeigt der Ordner. Dann baut das Dorf ohne neuen Code damit.
- Tracht für Mann, Frau und Kind, dazu Schmuck für Tempel, Platz und Brunnen.
- Danach einmal `sh tools/stufen.sh`. Welches Dorf zu welchem Volk gehört, dazu Namen und Eigenheiten, baue ich.

## 2 · Der andere Gott bekommt ein Gesicht

Der Rivale wirkt Wunder und schickt Überfälle, zu sehen ist er nie.

- **Seine Hand:** Kommt `rival_hit`, erscheint sie kurz über dem Ort: fremd geformt, mit eigener Farbe, unverwechselbar nicht deine. Bei `rival_beaten` zerfällt sie.
- **Sein Zeichen** auf Bannern und Tempeln seiner Dörfer. Bei `converted` wechseln die Banner sichtbar den Herrn. Den Gott eines Dorfs nennt `settlement.town(id).god`: 0 ist der Spieler, −1 niemand.
- **Sein Porträt** als Büste mit Mimik in vier Stimmungen: höhnisch, wütend, beeindruckt, geschlagen. Bitte als Bühne wie bei den Beratern, mit `speak(text, mood)`. Diplomatie und Texte kommen von mir.

## 3 · Kinderstube der Kreaturen

- **Eier je Art:** Brumms Ei zottelig gesprenkelt, das von Ringelschweif glatt mit Spirale. Vor dem Schlüpfen wackelt es und bekommt Risse, bei `hatched` platzt es auf. Welche Art darin steckt, steht im Erbgut des Eis (`kind`).
- **Jungtiere:** großer Kopf, kurze Beine, tapsiger Gang. Mit zwei Jahren halbstark und schlaksig, danach erwachsen. Das Alter steht in `creature.age`.
- **Miteinander:** spielen, raufen, einander putzen und zusammen schlafen, auch zwischen Brumm und Ringelschweif.
- **Ringelschweif im Alltag:** Prüfe bitte jede Handlung im echten Spiel (`plan="play:ringel,…"`), besonders Leine, Streicheln und Lasten. Kopf, Brust und Hüfte sind aus acht Richtungen gut zu treffen.
- **Kleinigkeit auf der Klippe:** Bei der Blende nach der Wahl bleiben beide Tiere eine halbe Sekunde stehen, weil die Bühne nach `chosen` nicht mehr weiterläuft. Bitte bis `close()` weiterbewegen.

## 4 · Leben auf dem Wasser

- Morgens fahren kleine Boote vom Hafen hinaus, abends kommen sie zurück, mit Laterne am Bug. Möwen folgen ihnen und sitzen auf den Pfählen.
- Im Winter schlagen die Fischer Löcher ins Eis. Auf Eis ruht das Boot am Ufer.
- Draußen ab und zu eine Schwanzflosse, bei Sturm höhere Wellen und Gischt an Felsen.
- Alles nur Bild. Fischer, Plätze und Fang bleiben bei `works.fishers`.

## 5 · Nächte zum Staunen

Laternen in den Händen später Heimkehrer, Kerzenschein, der nach und nach erlischt, Glühwürmchen am Bach, Sternschnuppen, im Winter Polarlicht. Es passt zur Gesinnung, und jeder Weg bleibt so gut zu erkennen wie jetzt.

## 6 · Auch der böse Gott will etwas sehen

Bei voller böser Gesinnung verschwinden Leute und Wege im Rot. Bitte Haut, Kleidung und Wege aus der Einfärbung heraushalten und die Stimmung lieber über Himmel, Schatten und Glut erzählen. Vergleichsbild aus 45 m in beiden Gesinnungen.

## 7 · Luft schaffen

- Die Kreatur aus 16 m liegt bei 60 bis 62 Bildern je Sekunde, Ziel sind 70. Dort zählen Fellschalen und Strähnen.
- Das Dorf aus 28 m liegt bei 64, Ziel ebenfalls 70.
- `teile=2` und `netze=1` zeigen, wo es sich lohnt.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit). Besonders wichtig:

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `life/life.gd`, `life/creature.gd`, `life/genome.gd`, `shell/shell.gd`, `settlement/settlement.gd`, `lanes.gd`, `stairs.gd` und `faith/faith.gd`.
- **Frei:** `puppet.gd`, `puppet_ringel.gd`, `shell/choice.gd`, `fx/`, `hud/`, `crowd.gd`, alle Shader und Modelle.
- **Leistung:** „Hoch“ bleibt überall über 60 Bildern je Sekunde.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-7.md`.

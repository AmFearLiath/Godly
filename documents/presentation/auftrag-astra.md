# Auftrag an Astra, Runde 8: Ein zweites Volk, ein Gott mit Gesicht und Leben auf dem Wasser

Stand 28. Dezember 2026. Runde 7 mit beiden Nachträgen ist vollständig übernommen und liegt auf `origin/entwicklung`. Die Tafeln, die Hornkrone, der zugefrorene Hafen und die Auswahl auf der Klippe sehen großartig aus. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/zweites-volk`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb. Punkt 1 braucht zwischendurch eine Entscheidung des Gründers, solange geht es mit Punkt 2 weiter.

## Was aus deinen Hinweisen geworden ist

- **Treppe am Tempel:** Sie endet jetzt vor dessen Stufen. Keine Lauffläche steckt mehr im Boden. Auf sanfteren Aufgängen sind die Platten bis zur nächsten verlängert, `basis.z` der Stufen ist dort bis 2,4-mal so lang. Bitte prüfe, ob der Stein dabei verzerrt; die Maserung sollte sich nach Weltmaß richten.
- **Ruckler beim ersten Nahrungswunder:** Es war die Bauplatzsuche, sie prüfte jeden Platz gegen alle Gebäude. Statt 25 braucht sie unter 3 ms, und jedes Dorf kommt in einer anderen Sekunde an die Reihe.
- **Hafen:** Fischgestell, Netz und Korb stehen an jedem Hafen, auch in alten Spielständen.
- **`leistung.sh teile=1`** versteht jetzt auch `creature:16` und `storm:85`.
- **Die Wahl der Kreatur** baue ich gerade an den Spielstart an, samt Erbgut, Spielstand und Netz.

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
- **Ringelschweif im Alltag:** Prüfe bitte jede Handlung im echten Spiel, sobald die Auswahl eingebaut ist, besonders Trefferflächen am Gesicht, Leine und Streicheln.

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

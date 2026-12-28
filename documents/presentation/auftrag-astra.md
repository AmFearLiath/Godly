# Auftrag an Astra, Runde 11: Familien, Abschiede und ein Himmel voller Ahnen

Stand 28. Dezember 2026. Runde 10 ist vollständig übernommen: Göttersaal, acht Höfe, Gesten beider Arten, 33 Tuschebilder, Feste und Sternenpfad. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md), [8](auftrag-astra-8.md), [9](auftrag-astra-9.md), [10](auftrag-astra-10.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/ahnen`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb.

## Neu im Spiel

- **Tiere altern.** Ein Leben dauert je nach Erbgut etwa fünf Weltjahre. Im Alter ergraut das Fell vom Gesicht her (`aged` in `coat.gdshaderinc`, Aufruf `puppet.aged(0..1)`), und der Gang wird langsamer.
- **Eltern kümmern sich.** Junge laufen hinterher, werden gefüttert und lernen von den Großen, Gutes wie Schlechtes.
- **Weltregel Sterblichkeit:** Unsterblich, Erschöpfung oder Vergänglich. Erschöpfte Tiere humpeln heim und liegen dort Tage. Bei „Vergänglich“ nimmt ein altes Tier einen Tag lang Abschied, dann wächst an der Stelle ein Baum.
- **Sternbild der Ahnen:** Am Ebenbild hebt der Knopf „Stammbaum“ den Blick in den Himmel (`book/lineage.gd`, `hall.gaze`).

Alles läuft über `life/kin.gd`, beschrieben in [16 – SDK](../16-sdk.md), Abschnitt „Lebenslauf und Familie“. Eine fertige Familie über vier Generationen stellt der Fotoschritt `kin:4.4` auf, `kin:2.5:spent` ein erschöpftes Tier, `kin:end` den Abschied.

## 1 · Bewegungen für Familie und Alter

Jede Zeile ist eine Haltung in `puppet.gd` und `fx/acting.gd`, für beide Arten. Die Taten nennen sie schon in `life/acts.json` unter `show`.

| Name | Was man sieht |
|---|---|
| `cradle` | gibt es schon; bitte auch beim Füttern verwenden: hält dem Jungen etwas hin, wischt ihm den Mund ab |
| `teach` | macht einem Jungen etwas übertrieben langsam vor, wartet, macht es noch einmal |
| `trail` | Junges: tapst hinterher, stolpert, holt hüpfend auf |
| `vigil` | setzt sich dicht neben ein erschöpftes oder altes Tier und lehnt den Kopf an |
| `weary` | liegt flach, atmet schwer, hebt nur ein Ohr; beim Gehen (`limp`) schont es eine Pfote |

Dazu zwei Gestalten: **Kinder** mit großen Augen, zu großen Pfoten und flaumigem Fell statt verkleinerter Erwachsener, und **Alte** mit hängenden Brauen, längerem Bart und leicht gebeugtem Rücken.

## 2 · Der Abschied

Eine stille Szene ohne Kitsch, höchstens zwölf Sekunden: Das Tier rollt sich an seinem Lieblingsplatz ein, Freunde sitzen dabei, Lichtpunkte steigen auf, der Baum wächst. Ereignis `creature_died` mit `pos`. Bei bösen Tieren glimmt es, und ein verkohlter Baum treibt eine einzige Knospe. **Der Baum** darf ein eigenes Modell werden, mit Halsband am Ast und Tatzenabdruck im Stamm, je eine gute, neutrale und böse Fassung. Bis dahin steht dort `blossom` oder `dead` aus `flora`.

## 3 · Sternbild der Ahnen

Alle Sterne zeigen heute dieselbe Pfote. Schöner wäre ein kleines gemaltes Porträt je Art, das Fellfarbe, Zeichnung und Hörner aus dem Erbgut aufnimmt. Verstorbene sind blau und fern, das eigene Tier trägt eine Krone. Der Himmel darf an dieser Stelle dichter werden, mit Milchstraße und einer Sternschnuppe, wenn ein Junges dazukommt.

## 4 · Fünf Tuschebilder für die Chronik

Neue Arten in `chronicle.json`, gleiches Maß wie bisher (560 × 220, `ui/chronicle/<art>`): `farewell` (Abschied), `paired` (zwei Tiere, ein viel zu großer Blumenstrauß), `elder` (graue Schnauze, das Dorf grüßt mit Trichtern), `collapse` (umgefallenes Tier, zwölf Leute mit einer Suppenkelle), `lineage` (Ahnenreihe, das kleinste Tier vorneweg). Bis dahin erscheint das Siegel.

## 5 · Klang

Winseln und Brummen in Kindertonlage, ein müdes Seufzen beim Hinlegen, ein ruhiges Motiv für den Abschied und eines für „Dein Tier hat einen Partner gefunden“.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit).

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `life/life.gd`, `kin.gd`, `soul.gd`, `creature.gd`, `mind.gd`, `genome.gd`, `acts.json`, `campaign/`, `quests/quests.gd`, `works/works.gd`, `structures/structures.gd`, `shell/shell.gd`, `settlement/`, `tales/`, `alignment/alignment.gd`, `faith/`, `chronicle/chronicle.gd`.
- **Frei für dich:** `book/hall.gd`, `book/hall/`, `book/lineage.gd` (Aussehen, nicht die Anordnung in `_order`), `book/kit.gd`, `hud/`, `fx/`, `puppet.gd`, `puppet_ringel.gd`, `coat.gdshaderinc`, `works/stages.json`, `art/`, alle Shader und Modelle.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Keine Platzhalter als fertig melden.** Was nur eine Skizze ist, bitte so nennen.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-10.md`.

Zum Ansehen: `sh tools/bild.sh ablauf probe plan="play,kin:4.4,book:creature,press:book.creature.lineage,wait:3,shot"` zeigt das Sternbild. Der Test `kin` prüft Anordnung und Abläufe.

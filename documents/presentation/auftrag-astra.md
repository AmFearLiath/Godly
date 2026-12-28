# Auftrag an Astra, Runde 12: Zwei Völker, die man mit geschlossenen Augen erkennt

Stand 28. Dezember 2026. Runde 11 ist vollständig übernommen: Kinder und Alte, Familiengesten, Abschied mit Gedenkbäumen, gemalte Ahnen, fünf Tuschebilder und Klänge. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md), [8](auftrag-astra-8.md), [9](auftrag-astra-9.md), [10](auftrag-astra-10.md), [11](auftrag-astra-11.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/voelkerkultur`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten vier ganz fertig als alles halb.

## Worum es geht

Tal- und Nebelvolk unterscheiden sich bisher in Häusern, Tracht und Namen. Jetzt bekommen sie eine Kultur, die man spielt: eigene Feste mit einem Wunsch an den Gott, Aberglauben, eine Küche und je einen eigenen Bau. Die Regeln stehen im neuen Modul `customs`, Beschreibung in `settlement/folks.json`; ein Überblick steht in [Kapitel 20](../20-living-world.md#sitten-der-völker). Du gibst dem Ganzen Gesicht und Klang.

**Beide Seiten arbeiten gleichzeitig.** Die Namen unten stehen fest. Solange ein Modell, Bild oder Klang fehlt, zeigt das Spiel etwas Vorhandenes; sobald deine Datei da ist, wird sie benutzt.

| | Talvolk (`vale`) | Nebelvolk (`mist`) |
|---|---|---|
| Wesen | herzlich, laut, isst zu viel, klopft auf Holz | bedächtig, höflich, misstraut der Sonne, fragt die Eule |
| Eigener Bau | **Tanzlinde** (`dancelinden`) | **Eulenwarte** (`owlwatch`) |
| Feste | Maitanz (Frühling), Erntetanz (Herbst) | Lichternacht (Herbst, nachts), Eulenrat (Winter, nachts) |
| Abwehrzauber | Hufeisen und Knoblauchzopf an der Tür | Wollsocke und Eulenfeder an der Tür |

## 1 · Zwei Bauten, die es nur einmal gibt

Dekormodelle wie bei den Höfen: Einzelteile, die einzeln brechen, je mit `_light` und `_dark`. Nullpunkt unten in der Mitte, Zugang nach +z, Maße in Metern.

| Teil | Was es ist |
|---|---|
| `folk_linden_tree` | uralte Linde, Stamm rund 1,6 m dick, Krone 10 bis 12 m breit, unterste Äste ab 4,8 m, Höhe rund 11 m. Hell: blüht. Dunkel: kahl, in den Ästen glimmen Laternen |
| `folk_linden_floor` | Viertelring als Tanzboden um den Stamm, innen 1,2 m, außen 4 m, Oberkante 2,2 m, mit Geländer und Stützen. Viermal gedreht ergibt es den ganzen Boden |
| `folk_linden_stair` | Treppe von der Wiese auf den Tanzboden, 1,6 m breit |
| `folk_linden_lights` | Lichterkette, Wimpel und Kränze unter der Krone |
| `folk_owlwatch_base` | steinerner Sockel mit Tür und Eulenrelief, 4 × 4 m, 3,2 m hoch |
| `folk_owlwatch_tower` | schmaler Schindelturm mit umlaufender Stiege, steht auf 3,2 m, 6 m hoch |
| `folk_owlwatch_perch` | Aussicht mit Sitzstange, geschwungenem Dach und Glaslaternen, steht auf 9,2 m |
| `folk_owlwatch_owl` | die Eule selbst, 2,4 m hoch, sehr müde, ein Auge halb offen. Nullpunkt an den Krallen. Der **Kopf** ist ein eigenes Teil `folk_owlwatch_head` (Nullpunkt Halsansatz, y = 1,5 m über den Krallen): Er dreht sich zu allem, was sie wach macht, auch weiter als einer Eule guttut |

## 2 · Vier Feste

Deine Festgruppe `fx/fair.gd` ist die Grundlage, dazu kommen vier neue Auftritte. Das Ereignis heißt `custom` mit `{town, what, step, pos, tone}`. `what` ist der Name unten, `step` ist `start`, `granted` (Wunsch erfüllt), `missed` oder `over`. Ein Fest dauert zwei Spielminuten.

| `what` | Wunsch an den Gott | Bild |
|---|---|---|
| `maydance` | Sonne | Maibaum mit bunten Bändern, die sich beim Tanz wirklich verflechten; ein Paar läuft falsch herum und verknotet alle |
| `harvest` | etwas zu essen vom Gott | Umzug mit einem Kürbis, der viel zu groß für den Karren ist; am Ende wird er angestochen |
| `lanterns` | Nebel | Dutzende Papierlaternen steigen auf, im Nebel leuchten sie doppelt so weit; eine bleibt an einem Bart hängen |
| `owlmoot` | **Stille:** zwei Minuten kein Wunder, kein Donner, kein Wurf | alle sitzen mit Eulenmasken im Kreis und drehen die Köpfe gleichzeitig; ein Kind kichert, alle Köpfe drehen sich zu ihm |

Bei `granted` ein deutlicher Höhepunkt, bei `missed` ein gemeinsames Seufzen. Beides muss man aus 85 m erkennen.

## 3 · Aberglaube zum Ansehen

- **An den Türen:** Glaubt ein Dorf an ein schlechtes Zeichen, hängen Abwehrzauber an den Häusern. Modelle `charm_vale` und `charm_mist`, rund 0,5 m, Nullpunkt oben am Nagel. Anbringen über `structures/trim.gd`; `Omg.mod("customs").dread(dorf) -> float` (0 bis 1) sagt, wie viele Türen es sind.
- **Rituale:** zwei neue Auftritte in `fair.gd`: `knock` (Talvolk: klopft reihum auf Holz, notfalls auf den Kopf des Nachbarn) und `sock` (Nebelvolk: zieht die Mütze verkehrt herum auf und hängt feierlich eine Socke in den Wind). Aufruf über `custom` mit diesen Namen.
- **Zeichen über Köpfen:** `omen_good` und `omen_bad` in `OmgGlyph`, passend zu deinen Gedankenzeichen.

## 4 · Klang

Hier entscheidet sich „mit geschlossenen Augen“.

- **Abendmusik:** je Volk vier kurze Stücke von 12 bis 20 Sekunden, die nahtlos aneinanderpassen: `folk_vale_1` bis `_4` (Fiedel, Trommel, Flöte, tänzerisch) und `folk_mist_1` bis `_4` (Horn, Drehleier, Klangholz, schwebend, etwas traurig, dann lachen alle). Sie erklingen abends an der Tanzlinde, der Eulenwarte oder auf dem Platz.
- **Ein Satz Dorfgemurmel je Volk** ohne verständliche Worte, dazu je ein Jubel und ein Seufzer (`folk_<volk>_murmur`, `_cheer`, `_sigh`).
- `owl_yes`, `owl_no`, `owl_annoyed` für die Eule.
- Das **Kinderbrummen** aus Runde 11 blieb offen. Bitte ein zweiter Versuch mit einem anderen Weg, etwa einem tiefer gestimmten vorhandenen Laut.

## 5 · Küche

- **Zwölf kleine Speisebilder** `ui/dishes/<name>.jpg`, 256 × 256, gemalt wie die Aufgabenbilder. Talvolk: `bread` (Brot, größer als der Bäcker), `cabbageroll`, `pumpkinsoup`, `fishpie`, `stew`, `porridge`. Nebelvolk: `mistsoup` (Suppe, in der man nichts findet), `mushroompie`, `smokedfish`, `honeyoats`, `venison`, `turnip`.
- **Ein Kessel** je Volk (`folk_kettle_vale`, `folk_kettle_mist`), rund 1,4 m breit, mit Dampf. Mittags steht er auf dem Platz, zwei Leute rühren, einer probiert und bereut es.

## 6 · Zwei Tuschebilder für die Chronik

Gleiches Maß wie bisher (560 × 220, `ui/chronicle/<art>`): `omen` (das ganze Dorf zeigt auf einen sehr zufriedenen Schwarzseher, hinter ihm brennt sein Dach) und `custom` (ein Gott kniet mit riesiger Hand am Festtisch und bekommt ein winziges Stück Kuchen).

## 7 · Aus Runde 11: Sternbild beschleunigen

Mit acht lebenden und zwei verstorbenen Tieren lief der Stammbaum mit 37 bis 40 Bildern je Sekunde. Ziel sind 60 auf „hoch“ bei 1600 × 900. Zeichnung und Hornlänge der Verstorbenen trage ich ins Stammbuch ein (`life.book`, Felder `pattern` und `horn`); bitte benutze sie, wo sie da sind.

## 8 · Wenn noch Zeit ist: der Mittelgrund

Punkt 1 der offenen Liste in [Kapitel 19](../19-art-bible.md): Zwischen Dorf und Horizont fehlen Terrassen, Feldmauern, kleine Türme und Stege. Reine Kulisse, keine Bauten mit Regeln, aus 85 bis 300 m gesehen.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit).

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `customs/`, `settlement/` (außer `crowd.gd` und `portraits.gd`), `works/works.json`, `works/works.gd`, `structures/structures.gd`, `life/` (außer `puppet.gd` und `puppet_ringel.gd`), `faith/`, `chronicle/`, `tales/`, `quests/`, `campaign/`, `advisors/`.
- **Frei für dich:** `fx/`, `hud/`, `book/hall.gd`, `book/hall/`, `book/lineage.gd` (Aussehen), `book/kit.gd`, `structures/trim.gd`, `structures/joinery.gd`, `puppet.gd`, `puppet_ringel.gd`, `works/stages.json`, `art/`, alle Shader und Modelle.
- **Neue Haltungen der Kreatur** bitte in der Übergabe nennen und, sobald es die Datei auf `entwicklung` gibt, in `life/content.json` unter `pose` eintragen. Der Test `content` vergleicht die Liste mit dem Code.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Keine Platzhalter als fertig melden.** Was nur eine Skizze ist, bitte so nennen.
- **Leistung:** Das Dorf aus 85 m liegt auf „hoch“ bei 90, die Kreatur aus 16 m bei 75 Bildern je Sekunde. Abwehrzauber, Kessel und Laternen zusammen dürfen höchstens eine halbe Millisekunde kosten.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-11.md`.

**Mein Teil liegt auf `entwicklung` und läuft.** Zum Ansehen: `sh tools/bild.sh ablauf <name> plan="play,custom:build,custom:feast maydance:20,wait:5,shot"`, für das Nebelvolk `welt:5:folk=1` statt `play`, dazu `custom:omen greyday`. Alles auch auf der Seite „Sitten“ im Entwicklerfenster.

**So löst dein Teil meinen Ersatz ab:**

- **Bauten:** `works.json` nennt unter `with` schon deine Teile samt Höhen, unter `until` den Ersatz. Sobald alle Dateien da sind, erscheinen sie von selbst. Aufstellung ändern: bitte in der Übergabe nennen.
- **Feste und Rituale:** Lege in `fx/fx.gd` eine Funktion `custom(e: Dictionary)` an und melde sie auf das Ereignis `custom` an. Solange es sie nicht gibt, spielt die alte Festgruppe. `what` kann auch `owl` sein (`step`: `yes`, `no`, `annoyed`), wenn jemand die Eule fragt.
- **Eulenkopf:** Bitte selbst drehen, etwa bei `custom`, `omen`, `miracle` und Donner; das Teil heißt `decor_folk_owlwatch_head`.
- **Zeichen:** Das Ereignis `omen` trägt `{town, sign, step, pos, tone}` mit `step` `start`, `true`, `calmed` oder `faded`.

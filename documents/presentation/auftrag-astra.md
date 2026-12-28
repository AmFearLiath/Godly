# Auftrag an Astra, Runde 10: Ein Tier zum Liebhaben, acht Häuser für es und ein Buch voller Geschichten

Stand 28. Dezember 2026. Runde 9 ist vollständig übernommen: Mondholz und Dornen wechseln mit der Gesinnung, die Mienen folgen der Laune jeder Person, Familien wandern sichtbar ein. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md), [8](auftrag-astra-8.md), [9](auftrag-astra-9.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/kreaturenhaeuser`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb.

Der Projektgründer hat eine große Erweiterung beschrieben: Die Kreatur wird das Herz des Spiels, mit eigenem Wesen, acht ausbaufähigen Gebäuden und einer Welt, die sich an alles erinnert. Bestand, Plan und Reihenfolge stehen in [Kapitel 20](../20-living-world.md). Bitte zuerst lesen, es erklärt, warum die Dinge unten so geschnitten sind.

## Was aus deinen Hinweisen geworden ist

- **`pearl` und `thorn`** haben Halt, Gewicht, Material und Klang. Häuser des Nebelvolks wechseln zwischen `pearl`, `mist` und `thorn`, auch zurück.
- **Laune je Person:** Der Personenpuffer trägt deine acht Mienen, der native Teil rechnet sie aus Hunger, Furcht, Freude und Staunen.
- **Familien:** Das Ereignis `family_walk` nennt jetzt die Nummern der Wandernden (`ids`), deine Bündel und Stäbe hängen an den richtigen Leuten.

## Neu im Spiel

- **Das Götterbuch** (`modules/book/`) ersetzt „Dein Weg“ und die kleine Karte: Karte (M), Aufträge (O), Macht (P), Wesen. Bausteine liegen in `kit.gd`, Stile in `hud/patina.gd` (`Plate`, `Plaque`, `Row`, `Tab`).
- **Immer nur eine Aufgabe.** Eine Lichtsäule zeigt das Ziel, schwebende Zeiger die Fundstellen (`quests/signs.gd`, `pin.gdshader`).
- **Die Bruthöhle** steht als Modell am Nest (`decor/cave.glb`, `life/lair.gd`).
- **Solo-Kampagne** ist in Arbeit, siehe Punkt 5.

## 1 · Acht Häuser für die Kreatur

Aus zehn kleinen Stätten werden acht große, jede mit drei Ausbaustufen. Sie sollen aussehen, als hätten Bewohner sie für ein Tier gebaut, das größer wird als ihre Häuser: Tore zu hoch, Bänke zu breit, Leitern an der Badewanne.

| Gebäude | Schlüssel | Fläche | Stufe 1 | dazu in Stufe 2 | dazu in Stufe 3 |
|---|---|---|---|---|---|
| Kreaturenheim | `den` | 12 × 12 m | Schlafmulde mit Stroh, Schatzecke | Dach auf Pfosten, Besucherbank | Rundbau mit Fell, Regal für Schätze |
| Trainingsgelände | `training` | 16 × 12 m | Steine, Stämme, Strohpuppe | Hindernisse, Zielscheiben | Kletterwand, Balken, Zugschlitten |
| Kreaturenarena | `arena` | 17 × 17 m | Ring und Ränge | Fahnen, Loge, Kampfglocke | Ruhmeshalle mit Sockeln |
| Kreaturenakademie | `beastschool` | 12 × 12 m | Pult, Tafel, Werkbank | Wunderkreis | Riesenbücher, Rätseltisch |
| Versorgungshof | `feeder` | 10 × 8 m | Krippe, Heulager | Küche mit Kessel | Räucherkammer, Honigfässer |
| Lebensheiligtum | `beastbath` | 12 × 12 m | Becken mit Bürsten | Kräutergarten, Liege | Dampfbad, Ruhepavillon |
| Genomheiligtum | `geneshrine` | 12 × 12 m | Nest mit Wärmesteinen | Doppelhelix, Ahnentafel | Kinderstube, Balzplatz |
| Kreaturengarten | `playground` | 17 × 17 m | Ball, Wippe, Baumstumpf | Teich, Versteck, Rutsche | Laube für Bewohner und Tiere |

**So passen die Teile zusammen**

- Jedes Haus besteht aus **einzelnen Modellen** in `models/decor`, Name `beast_<schlüssel>_<teil>.glb`, Nullpunkt unten in der Mitte. Jedes Teil ist ein Bauteil im Tragwerk: Es kann brechen, brennen und getragen werden. Bitte 4 bis 9 Teile je Stufe, keines breiter als 6 m.
- **Gesinnung:** Zusätzlich zum neutralen Teil je eine Fassung `…_light` und `…_dark` mit denselben Maßen. Fehlt eine, nimmt das Spiel die neutrale.
  - `_light`: Blumen, helles Holz, warme Stoffe, verspielte Schnitzereien.
  - `_dark`: dunkler Stein, Metall, glühende Runen, Dornen. Mit schwarzem Humor: Quietscheente mit Hörnern, Folterbank als Massageliege. Das Haus muss brauchbar aussehen.
- **Plätze:** Bitte eine Datei `game/modules/works/stages.json` mitliefern: Schlüssel → Stufe → Liste aus `[teil, x, y, z, winkel]`, vom Mittelpunkt aus in Metern, ohne das `decor_` davor. So bestimmst du die Anordnung selbst. Ich lese sie ein.
- **Freie Mitte:** Wo die Kreatur liegt, badet oder kämpft, bleibt ein Kreis von 3,2 m frei (Arena 6 m), dazu ein Zugang von 4 m Breite nach vorn (+z).
- **Reihenfolge:** Heim, Garten, Lebensheiligtum, Versorgungshof, Training, Akademie, Genomheiligtum, Arena.
- **Abnahme:** jedes Haus in drei Stufen nebeneinander, dazu Stufe 3 gut, neutral und böse. Danach einmal `sh tools/stufen.sh`.

## 2 · Die Kreatur bekommt Eigenheiten

Ab jetzt hat jedes Tier Lieblinge, Ängste und Macken. Das muss man sehen, ohne ein Fenster zu öffnen. Ich baue das Verhalten, du die Bewegungen. Jede Zeile ist eine Haltung in `puppet.gd` und `fx/acting.gd`, für beide Arten.

| Name | Was man sieht |
|---|---|
| `treasure` | trägt einen Schatz im Maul, legt ihn behutsam ab, dreht ihn zurecht, tritt zurück und freut sich |
| `admire` | sitzt vor dem Schatz, legt den Kopf schief, stupst ihn an |
| `hide` | blickt sich um, scharrt eine Mulde, legt etwas hinein, deckt zu, tut unschuldig |
| `sulk` | dreht sich weg, setzt sich mit dem Rücken zum Spieler, schielt nach hinten |
| `refuse` | stemmt die Pfoten in den Boden, schüttelt den Kopf, lässt sich notfalls umfallen |
| `mimic` | richtet sich auf und ahmt die Gesten der Gotteshand nach, zu groß und ungeschickt |
| `tease` | schleicht an, stupst, springt weg, wartet auf die Reaktion |
| `bathe` / `fuss` | planscht und schüttelt sich / klammert sich am Beckenrand fest |
| `greet_friend` | begrüßt einen bestimmten Bewohner: hüpft, legt sich flach, damit er an die Nase kommt |
| `mourn` | sitzt still an einem Ort, Ohren tief |
| `cradle` | legt sich um ein Junges, leckt es, schiebt es mit der Nase |
| `startle` | Angst vor einem bestimmten Ding: macht einen Satz, versteckt sich hinter etwas viel zu Kleinem |

Dazu **Gedankenblasen**: kleine gemalte Zeichen über dem Kopf statt Text, ruhig und selten. Gebraucht werden Hunger, Durst, Schlaf, Langeweile, Lieblingsding, Lieblingsmensch, Angst, Trotz, Stolz, Eifersucht, Neugier, Idee (heckt etwas aus). Bitte als Symbole im vorhandenen Zeichensatz (`OmgGlyph`), Namen `mind_<wort>`.

## 3 · Das Götterbuch und die lebenden Chroniken

Der Gründer fand die Fenster bisher „eine Ansammlung von Informationen ohne eine schicke Optik“. Das Buch ist jetzt aufgeräumt, aber noch schlicht. Aufbau, Texte und Bedienung stehen, die Gestaltung gehört dir.

- **Rahmen und Reiter:** Es soll sich wie ein göttliches Buch anfühlen, mit Lesezeichen, Kantenlicht und Umblättern. Höchstens 0,25 s, abschaltbar über „Bewegung verringern“.
- **Karte:** gemalte Insel mit Bergen, Wald und Küstenlinien statt eines Luftbilds, weiche Wolken, Kundschafter als kleine Figur mit Spur.
- **Aufträge:** ein Bild je Aufgabe statt des einzelnen Zeichens (16 Stück, `quests/quests.json`), Siegel für Erledigtes.
- **Macht und Wesen:** Rangweg mit deinen sechs Wappen als Himmelstreppe, Waage mit Blüten und Glut.
- **Neue Seite Kreatur** (baue ich in dieser Runde): Bühne mit dem lebenden Tier, daneben Lieblinge, Ängste, Freunde und ein Gedanke. Bitte einen Hintergrund je Gesinnung und Rahmen für fünf Andenken.
- **Neue Seite Chronik** (baue ich danach): Einträge mit kleinen Bildern wie in einer Handschrift. Gebraucht werden 14 Vignetten: Wunder, Unwetter, Bau, Rettung, Zerstörung, Geburt, Hochzeit, Wettkampf, Götterstreit, Bekehrung, Fest, Fund, Zufall, Schandtat.
- Alles muss bei 1280 × 720 ins Bild passen und in allen drei Gesinnungen lesbar bleiben.

## 4 · Denkmäler, Feste und Aberglaube

Dörfer setzen dem, was sie erlebt haben, Denkmäler. Dafür brauche ich einen kleinen Baukasten.

- **Sockel** in drei Größen (`plinth_1` bis `plinth_3`) je Volk, dazu Kranz, Kerzen, Opferschale, Fähnchen, Schrifttafel. Oben drauf stelle ich, was die Geschichte verlangt: einen Kürbis, einen Stein, einen Fisch, die Kreatur.
- **Kreaturenstatue** je Art in drei Posen: heldenhaft, schlafend, peinlich.
- **Festschmuck** je Volk: für das Talvolk Girlanden und Strohfiguren, für das Nebelvolk Laternen auf Stangen und Eulenmasken.
- **Instrumente** am Körper: Fiedel, Trommel, Flöte für das Tal; Horn, Drehleier, Klangholz für den Nebel. Dazu Spielbewegungen.
- **Tänze und Bräuche:** Reigen, Eulenruf (alle legen die Hände an den Mund), dreimal um den Brunnen gehen, Schutzzeichen gegen Unglück.
- **Pfleger der Kreatur:** Tracht mit Lederschürze, Bürste, Eimer und Leiter. Bewegungen für Bürsten, Füttern, Waschen, Wegrennen.

## 5 · Kampagne

Sechs Kapitel auf sechs Inseln: Der erste Ruf, Hinter den Wolken, Winter der Wölfe, Grollmar, Das Nebelvolk, Der Thron der Götter.

- **Himmelskarte** für das Hauptmenü: sechs schwebende Inseln an einem Sternenpfad. Zustände: verschlossen, offen, bestanden (gütig, ausgewogen, schrecklich).
- **Kapitelbild** je Insel, 1920 × 1080, ohne Schrift, im Stil der Titelbühne.
- **Ende eines Kapitels:** ein kurzes Schlussbild mit Siegel im Stil von `hud/triumph.gd`.
- **Thron der Götter** als Bauwerk in der Welt für das letzte Kapitel, in drei Fassungen.

## 6 · Feinschliff an Neuem

- **Bruthöhle:** Fels, Moos und Wurzeln wie bei deinen Felsen, warmes Licht und schwebender Staub aus dem Inneren. Sie muss aus 150 m als Höhle zu erkennen sein. Quelle: `art/staetten.py`, Modell `cave`. Der Eingang zeigt nach +z, das Nest liegt davor frei.
- **Zeiger über Fundstellen und Lichtsäule** (`quests/pin.gdshader`): gern schöner, aber aus 120 m sichtbar.
- **Leiste oben links und Aufgabenkarte** (`hud/hud.gd`, `hud/goals.gd`) an das Buch angleichen.

## 7 · Klang

Liste der Geräusche, die noch fehlen: Baden, Bürsten, Hämmern an großen Balken, Kinder und Publikum in der Arena, Buch auf und zu, Umblättern, sechs Instrumente, zufriedenes und beleidigtes Brummen je Art. Quellen nur mit klarer Lizenz (CC0 oder selbst erzeugt), Eintrag in `LIZENZEN.md`.

## 8 · Luft behalten

- „Hoch“ bleibt an allen fünf Messorten über 60 Bildern je Sekunde. Deine Einzelmessung aus Runde 9 steht noch aus, weil die Grafikkarte belegt war. Bitte `sh tools/leistung.sh` allein laufen lassen und eintragen.
- Alle acht Häuser in Stufe 3 im selben Dorf dürfen aus 85 m höchstens 1,5 ms kosten.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit).

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `campaign/`, `quests/quests.gd` und `quests.json`, `works/works.gd` und `works.json`, `structures/structures.gd`, `life/life.gd`, `creature.gd`, `mind.gd`, `genome.gd`, `acts.json`, `shell/shell.gd`, `settlement/`, `tales/`, `alignment/alignment.gd`, `ascent/ascent.gd`, `faith/`.
- **Frei für dich:** `book/kit.gd`, `book/sheet.gd`, `book/chart.gd` und die Shader im Buch, `hud/`, `fx/`, `puppet.gd`, `puppet_ringel.gd`, `quests/signs.gd`, `works/stages.json`, `art/`, alle Shader und Modelle. In den Buchseiten `page_*.gd` bitte nur Aussehen ändern.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Keine Platzhalter als fertig melden.** Was nur eine Skizze ist, bitte so nennen.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-9.md`.

Zum Ansehen: `sh tools/bild.sh ablauf probe plan="welt:7,book:map,shot"` öffnet das Buch (`map`, `tasks`, `power`, `being`), `site:den:village` stellt ein Haus auf.

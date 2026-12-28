# Auftrag an Astra, Runde 10: Ein Saal für einen Gott, acht Häuser für sein Tier

Stand 28. Dezember 2026. Runde 9 ist vollständig übernommen: Mondholz und Dornen wechseln mit der Gesinnung, die Mienen folgen der Laune jeder Person, Familien wandern sichtbar ein. Frühere Aufträge: [1](auftrag-astra-1.md), [2](auftrag-astra-2.md), [3](auftrag-astra-3.md), [4](auftrag-astra-4.md), [5](auftrag-astra-5.md), [6](auftrag-astra-6.md), [7](auftrag-astra-7.md), [8](auftrag-astra-8.md), [9](auftrag-astra-9.md).

**Bitte von `origin/entwicklung` einen neuen Zweig anlegen**, zum Beispiel `feature/kreaturenhaeuser`. Die Punkte sind nach Wirkung sortiert. Lieber die ersten drei ganz fertig als alles halb. **Punkt 1 ist dem Projektgründer am wichtigsten.**

Der Projektgründer hat eine große Erweiterung beschrieben: Die Kreatur wird das Herz des Spiels, mit eigenem Wesen, acht ausbaufähigen Gebäuden und einer Welt, die sich an alles erinnert. Bestand, Plan und Reihenfolge stehen in [Kapitel 20](../20-living-world.md). Bitte zuerst lesen, es erklärt, warum die Dinge unten so geschnitten sind.

## Was aus deinen Hinweisen geworden ist

- **`pearl` und `thorn`** haben Halt, Gewicht, Material und Klang. Häuser des Nebelvolks wechseln zwischen `pearl`, `mist` und `thorn`, auch zurück.
- **Laune je Person:** Der Personenpuffer trägt deine acht Mienen, der native Teil rechnet sie aus Hunger, Furcht, Freude und Staunen.
- **Familien:** Das Ereignis `family_walk` nennt jetzt die Nummern der Wandernden (`ids`), deine Bündel und Stäbe hängen an den richtigen Leuten.

## Neu im Spiel

- **Der Göttersaal** (`modules/book/hall.gd`) ersetzt alle Übersichtsfenster. Er ist ein echter 3D-Raum über den Wolken mit fünf Stationen, siehe Punkt 1.
- **Bänder statt Kästen:** Alle Tafeln im Spiel sind jetzt dunkle, seitlich auslaufende Bänder mit zwei goldenen Fäden (`hud/band.gd`, Oberfläche `patina.gdshader`). Überschriften stehen in der Antiqua Crimson Text.
- **Immer nur eine Aufgabe.** Eine Lichtsäule zeigt das Ziel, schwebende Zeiger die Fundstellen (`quests/signs.gd`, `pin.gdshader`).
- **Die Bruthöhle** steht als Modell am Nest (`decor/cave.glb`, `life/lair.gd`).
- **Solo-Kampagne** ist spielbar, siehe Punkt 6.
- **Wesen der Kreatur** ist fertig: Sie hat Lieblinge, Ängste, Schätze, Freunde und schlechte Laune. Dreizehn neue Taten in `life/acts.json` nennen unter `show` die Haltung, die sie gern hätten. Sobald deine Puppe eine davon kennt, wird sie ohne weiteren Code gespielt.
- **Die acht Kreaturengebäude** lassen sich in drei Stufen bauen. `works/stages.json` gibt es schon, gefüllt mit vorhandenen Modellen als Zwischenstand. Sie wartet auf deine Bausätze, siehe Punkt 2.
- **Das Buch der Erinnerung** ist die sechste Station im Saal (`page_chronicle.gd`, Modelle `buch`, `lesepult`, `feder`), siehe Punkt 4.
- **Generationen** sind fertig: Tiere altern, ziehen Junge auf, finden Partner und können je nach Weltregel zusammenbrechen oder sterben. Der Stammbaum steht als Sternbild am Himmel des Ebenbilds (`book/lineage.gd`), siehe Punkt 3.

## 1 · Der Göttersaal

Der Gründer sagt: „Die Panels gefallen mir immer noch nicht, gestaltet die bitte vollständig neu, alles muss viel mehr nach einer Göttersimulation aussehen.“ Eine eigene Vorstellung hat er nicht. Die Richtung steht deshalb hier: **Ein Gott liest keine Fenster. Er geht durch seinen Saal.**

Gerüst, Kamerafahrten, Bedienung und Daten sind fertig. Was fehlt, ist die Pracht. Die Modelle aus `art/saal.py` sind schlichte Grundformen und dürfen alle ersetzt werden.

| Station | Schlüssel | Was dort steht | Was du daraus machst |
|---|---|---|---|
| Weltenbecken | `map` | Marmorbecken mit der Insel als Relief unter Wolken, Klick schickt Kundschafter | Miniaturhäuser je Volk, Bäume und Berge im Relief, glitzerndes Wasser mit Strömung, der Kundschafter als winzige Figur mit Leuchtspur, Beckenrand mit Reliefs der zwölf Taten |
| Schicksalsfenster | `tasks` | Bleiglasfenster mit Live-Ausblick auf das Ziel, ein Edelstein je Aufgabe | Glasbilder rund um den Ausblick, Steinmetzarbeit im Bogen, Edelsteine in 16 Schliffen, die beim Erfüllen aufleuchten und ihr Licht auf den Boden werfen |
| Himmelstreppe | `power` | sechs Stufen mit deinen Wappen | je Rang ein eigenes Podest: vom flackernden Feuer bis zum Thron im Sonnenlicht; erreichte Stufen leben, kommende sind noch Rohstein |
| Seelenwaage | `being` | Waage mit Blüten und Glut | die Waage als Kunstwerk, getragen von Pip und Grimm als Statuen; Schalen füllen sich sichtbar mit dem, was der Spieler tat |
| Ebenbild | `creature` | die lebende Kreatur auf einem Podest | Podest mit fünf Nischen für Andenken, Halsbänder und Spielzeug am Boden, Tatzenabdrücke im Marmor |

**Für alle Stationen**

- **Der Saal wandelt sich mit der Gesinnung** (`omg_divine`, `omg_infernal`). Gütig: Ranken, Blüten, Vögel, weiße Vorhänge im Wind, Springbrunnen. Schrecklich: Obsidian, Lavaadern, Ketten, Kohlebecken, zerrissene Banner. Neutral: warmer Marmor in der blauen Stunde. Die Übergänge laufen stufenlos.
- **Der Saal wächst mit dem Rang:** Am Anfang eine leere Terrasse mit rissigem Boden, am Ende Säulenhalle, Kuppel und Chor. Den Rang gibt `Omg.mod("ascent").rank` (0 bis 5). Bitte in drei Abschnitten bauen, damit jeder Aufstieg etwas Neues zeigt.
- **Leben:** Pip und Grimm sitzen irgendwo im Saal und tun etwas Albernes, je Station etwas anderes.
- **Himmel** (`hall/heaven.gdshader`): Tageszeit und Wetter der Insel dürfen durchscheinen. Hinter Schrift bleibt er dunkel.
- **Klang:** ein leiser Grundton je Gesinnung, dazu ein eigener Klang je Station (Wasser, Glas, Schritte auf Stein, Metall, Atem).
- **Bänder im Spiel** (`hud/band.gd`, `patina.gdshader`): feinere Enden und Zierstücke, Leiste oben links, Aufgabenkarte, Machtanzeige und Wunderleiste als zusammengehörige Familie. Menütasten im Pausenmenü an die Bänder angleichen.

**Technische Vorgaben**

- Neue Modelle nach `game/assets/models/hall/<name>.glb`, geladen über `_part(name, …)` in `hall.gd`. Behältst du Namen, Nullpunkt und Maße, ist kein Code nötig. Flächen heißen `marble`, `brass` oder `glow`, daraus wird der Shader gewählt.
- Jede Station ist ein Feld von 11 m Breite. Kameraort, Blickziel und Schatten hinter der Schrift stehen in `STAND`.
- Texte liegen rechts (Becken, Fenster, Ebenbild), oben links und unten (Treppe) oder an beiden Seiten (Waage). Dort bleibt es ruhig und dunkel. Kontrast mindestens 5,3, auch gütig und bei 1280 × 720.
- **Tempo:** Während der Saal offen ist, pausiert das Bild der Insel. Gemessen bei 1920 × 1061: 230 Bilder je Sekunde am Becken und am Fenster, 201 am Ebenbild. Unter 100 soll keine Station fallen. Messen: `fps:3` im Ablauf.
- „Bewegung verringern“ schaltet Kamerafahrten und Wehen ab (`_calm`).
- **Abnahme:** alle fünf Stationen in gütig, neutral und schrecklich, dazu die Treppe bei Rang 0, 3 und 5.

## 2 · Acht Häuser für die Kreatur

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

## 3 · Die Kreatur bekommt Eigenheiten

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
| `teach` | macht einem Jungen etwas übertrieben langsam vor, wartet, macht es noch einmal |
| `trail` | Junges: tapst hinterher, stolpert, holt hüpfend auf |
| `vigil` | setzt sich dicht neben ein erschöpftes oder altes Tier und lehnt den Kopf an |
| `weary` | liegt flach, atmet schwer, hebt nur ein Ohr; beim Gehen (`limp`) schont es eine Pfote |

**Alter und Abschied.** Tiere werden jetzt alt. Die Puppe bekommt `aged(0..1)`: Bisher ergraut das Fell, vom Gesicht her. Es fehlen eine eigene Altersgestalt (hängende Brauen, längerer Bart, leicht gebeugter Rücken), eine Kindergestalt mit großen Augen und zu großen Pfoten und eine ruhige Szene für den Abschied: Das Tier rollt sich ein, Lichtpunkte steigen auf, an der Stelle wächst ein Baum. Dieser Baum darf ein eigenes Modell werden, mit einem Halsband oder Tatzenabdruck am Stamm, in guter und böser Fassung.

**Sternbild der Ahnen** (`book/lineage.gd`, Knopf „Stammbaum“ am Ebenbild): Jedes Tier ist ein Stern in seiner Fellfarbe, Lebende leuchten golden, Verstorbene blau, das eigene trägt eine Krone. Heute zeigen alle dieselbe Pfote. Schöner wäre ein kleines gemaltes Porträt je Art und Fellzeichnung sowie ein Sternenhimmel, der an dieser Stelle dichter wird.

Dazu **Gedankenblasen**: kleine gemalte Zeichen über dem Kopf statt Text, ruhig und selten. Gebraucht werden Hunger, Durst, Schlaf, Langeweile, Lieblingsding, Lieblingsmensch, Angst, Trotz, Stolz, Eifersucht, Neugier, Idee (heckt etwas aus). Bitte als Symbole im vorhandenen Zeichensatz (`OmgGlyph`), Namen `mind_<wort>`.

## 4 · Die lebenden Chroniken

Die Chronik hat jetzt eine sechste Station im Saal: ein **großes aufgeschlagenes Buch** auf einem Pult, in das eine Feder schreibt. Links stehen die Ereignisse nach Jahren, rechts das gewählte in beiden Fassungen. Papier und Ränder zeichnet `hall/leaf.gdshader`, im Bösen glimmen sie. Ringsum ist noch wenig: Hier soll eine **Halle der Erinnerung** entstehen, mit einem Fries, der mit der Geschichte der Welt wächst.

- **Seitenbilder:** Über jeder Geschichte steht ein gezeichnetes Siegel mit dem Zeichen des Ereignisses. Schöner wäre eine Tuschezeichnung je Art, 560 × 220, freigestellt, Tinte `#33200f`: `assets/ui/chronicle/<art>.png`. Die Arten stehen in `chronicle/chronicle.json`, die wichtigsten sind `rescue_hunger`, `raid_won`, `wrath`, `hatched`, `champion`, `won_over`, `rival_beaten`, `risen`.
- **Buch, Pult, Feder** aus `art/saal.py` gern schöner. Die Lage der Seiten (Neigung 38 Grad, 5,24 × 3,44 m, Mitte auf 2,35 m) bitte behalten, darauf liegt die Schrift.

- **14 Reliefs** für den Fries, je 1,2 × 0,8 m, Tiefe höchstens 12 cm: Wunder, Unwetter, Bau, Rettung, Zerstörung, Geburt, Hochzeit, Wettkampf, Götterstreit, Bekehrung, Fest, Fund, Zufall, Schandtat. Namen `fries_<wort>.glb`. Ruhig mit Witz: Bei „Zufall“ stolpert jemand über ein Huhn.
- **Rahmen und Tafel** für eine Legende, dazu ein leeres Feld, das auf die nächste wartet.
- **Fünf Andenken-Nischen** am Ebenbild für die Schätze der Kreatur.

## 5 · Denkmäler, Feste und Aberglaube

Dörfer setzen dem, was sie erlebt haben, Denkmäler und feiern den Jahrestag. Drei schlichte stehen schon im Spiel: `memorial` (offene Hand mit Sonne), `memorial_dark` (gespaltener Fels in Ketten), `memorial_beast` (sitzendes Götterwesen), Quelle `art/staetten.py`. Sie dürfen ersetzt werden. Darüber hinaus brauche ich einen kleinen Baukasten.

- **Sockel** in drei Größen (`plinth_1` bis `plinth_3`) je Volk, dazu Kranz, Kerzen, Opferschale, Fähnchen, Schrifttafel. Oben drauf stelle ich, was die Geschichte verlangt: einen Kürbis, einen Stein, einen Fisch, die Kreatur.
- **Kreaturenstatue** je Art in drei Posen: heldenhaft, schlafend, peinlich.
- **Festschmuck** je Volk: für das Talvolk Girlanden und Strohfiguren, für das Nebelvolk Laternen auf Stangen und Eulenmasken.
- **Instrumente** am Körper: Fiedel, Trommel, Flöte für das Tal; Horn, Drehleier, Klangholz für den Nebel. Dazu Spielbewegungen.
- **Tänze und Bräuche:** Reigen, Eulenruf (alle legen die Hände an den Mund), dreimal um den Brunnen gehen, Schutzzeichen gegen Unglück.
- **Pfleger der Kreatur:** Tracht mit Lederschürze, Bürste, Eimer und Leiter. Bewegungen für Bürsten, Füttern, Waschen, Wegrennen.

## 6 · Kampagne

Sechs Kapitel auf sechs Inseln: Der erste Ruf, Hinter den Wolken, Winter der Wölfe, Grollmar, Das Nebelvolk, Der Thron der Götter.

- **Himmelskarte** für das Hauptmenü: sechs schwebende Inseln an einem Sternenpfad. Zustände: verschlossen, offen, bestanden (gütig, ausgewogen, schrecklich).
- **Kapitelbild** je Insel, 1920 × 1080, ohne Schrift, im Stil der Titelbühne.
- **Ende eines Kapitels:** ein kurzes Schlussbild mit Siegel im Stil von `hud/triumph.gd`.
- **Thron der Götter** als Bauwerk in der Welt für das letzte Kapitel, in drei Fassungen.

## 7 · Feinschliff an Neuem

- **Bruthöhle:** Fels, Moos und Wurzeln wie bei deinen Felsen, warmes Licht und schwebender Staub aus dem Inneren. Sie muss aus 150 m als Höhle zu erkennen sein. Quelle: `art/staetten.py`, Modell `cave`. Der Eingang zeigt nach +z, das Nest liegt davor frei.
- **Zeiger über Fundstellen und Lichtsäule** (`quests/pin.gdshader`): gern schöner, aber aus 120 m sichtbar.

## 8 · Klang

Liste der Geräusche, die noch fehlen: Baden, Bürsten, Hämmern an großen Balken, Kinder und Publikum in der Arena, Betreten und Verlassen des Saals, sechs Instrumente, zufriedenes und beleidigtes Brummen je Art. Quellen nur mit klarer Lizenz (CC0 oder selbst erzeugt), Eintrag in `LIZENZEN.md`.

## 9 · Luft behalten

- „Hoch“ bleibt an allen fünf Messorten über 60 Bildern je Sekunde. Deine Einzelmessung aus Runde 9 steht noch aus, weil die Grafikkarte belegt war. Bitte `sh tools/leistung.sh` allein laufen lassen und eintragen.
- Alle acht Häuser in Stufe 3 im selben Dorf dürfen aus 85 m höchstens 1,5 ms kosten.

## Spielregeln für die Zusammenarbeit

Es gelten die neun Regeln aus [Runde 3](auftrag-astra-3.md#spielregeln-für-die-zusammenarbeit) und die Zusätze aus [Runde 4](auftrag-astra-4.md#spielregeln-für-die-zusammenarbeit).

- **Bei mir in Arbeit, bitte nicht anfassen:** `native/`, `campaign/`, `quests/quests.gd` und `quests.json`, `works/works.gd` und `works.json`, `structures/structures.gd`, `life/life.gd`, `creature.gd`, `mind.gd`, `genome.gd`, `acts.json`, `shell/shell.gd`, `settlement/`, `tales/`, `alignment/alignment.gd`, `ascent/ascent.gd`, `faith/`.
- **Frei für dich:** `book/hall.gd`, `book/hall/`, `book/kit.gd`, `book/chart.gd`, `book/outlook.gd`, `art/saal.py`, `hud/`, `fx/`, `puppet.gd`, `puppet_ringel.gd`, `quests/signs.gd`, `works/stages.json`, `art/`, alle Shader und Modelle. In den Stationsseiten `page_*.gd` bitte nur Aussehen ändern; `page_creature.gd` erweitere ich gerade um Lieblinge und Erinnerungen.
- **Fehlt dir ein Ereignis oder ein Wert,** schreib es in deine Übergabe, statt die Simulation zu ändern.
- **Keine Platzhalter als fertig melden.** Was nur eine Skizze ist, bitte so nennen.
- **Übergabe** in `astra.md`, der vorige Bericht wird `astra-9.md`.

Zum Ansehen: `sh tools/bild.sh ablauf probe plan="welt:7,book:map,shot"` öffnet den Saal (`map`, `tasks`, `power`, `being`, `creature`), `being:1` und `being:-1` stellen die Gesinnung ein, `fps:3` misst das Tempo, `site:den:village` stellt ein Haus auf.

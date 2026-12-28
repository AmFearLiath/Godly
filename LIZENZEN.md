# Lizenzen und Herkunft

Stand: 28. Dezember 2026. Für das Spiel selbst ist noch **keine Lizenz** festgelegt (Entscheidung des Projektgründers, siehe `documents/08-architecture.md`). Diese Datei nennt alles, was nicht eigens für „Oh My Gods!“ entstand.

| Bestandteil | Herkunft | Lizenz |
|---|---|---|
| Godot Engine 4.8 | godotengine.org, Text unten | MIT |
| Jolt Physics | in Godot enthalten, Jorrit Rouwe | MIT |
| Schrift Inter (`game/assets/fonts`) | The Inter Project Authors, Text unten | SIL OFL 1.1 |
| Schrift Crimson Text (`game/assets/fonts/CrimsonText.ttf`) | Copyright (c) 2010, Sebastian Kosch, mit Reserved Font Name „Crimson Text“; unveränderte Datei, Lizenztext unten bei Inter | SIL OFL 1.1 |
| Göttersaal: Terrasse, Becken, Fenster, Treppe, Waage und Podest | Eigene Modelle aus art/saal.py, eigene Shader in game/modules/book/hall. Keine fremden Vorlagen. | eigen |
| Grundbewegungen der Bewohner (`game/assets/crowd/clips.json`, `bones.res`) | Mesh2Motion, umgerechnet | CC0 |
| Hirsch, Reh, Wolf, Kuh, Schaf, Hund und Katze mit Bewegungen | Für dieses Spiel mit KI-Unterstützung modelliert und animiert. Eigene Geometrie, Farben und Gelenkbahnen aus art/fauna.py, Bewegungstexturen aus tools/fauna_bake.gd und Bildproben aus Godot. Keine fremden Modelle oder Animationsdaten. | eigen |
| Zwölf Kopfbilder der Begebenheiten in game/assets/ui/tales | KI-generierte Illustrationen mit OpenAI ImageGen zu den zwölf Dorfgeschichten dieses Projekts. Jeweils von 2048 × 768 auf 1024 × 384 verkleinert. Keine externen Bildvorlagen. | eigen |
| Weidetiere, Markt, Vogelschwärme und Möwen | Eigene Platzierung und Animation mit KI-Unterstützung aus meadow.gd und swallow.gdshader. Vergleichsbilder aus Godot. | eigen |
| Tragehaltung, Holzpflock, Brumms Doppelbellen und beide Gesinnungsklänge | Eigene Animation und Geometrie mit KI-Unterstützung. brummruf.wav, lichtruf.wav und glutruf.wav für das Spiel mit OpenAI Sound KI-generiert. Keine Sprachprofile. | eigen |
| Dorfwache mit Glocke, Türbeschlägen, Fackeln, Mistgabel, Dreschflegel und Topfdeckel, Gesten bei Alarm und Not | Eigene prozedurale Modelle und Animationen mit KI-Unterstützung in watch.gd, trim.gd, portraits.gd und den zugehörigen Shadern | eigen |
| Kalenderzeichen und Flügel beim Gesinnungswechsel | Mit KI-Unterstützung als Vektorgrafik in portent.gd gezeichnet, Mitte aus dem vorhandenen sigil.svg | eigen |
| Blumenfässer, feinere Baumkronen, winterliche Beete, Herbstgras, Werkstattoberflächen, Regenpflaster, Gischt, Eisschollen und Wasserfäden | Prozedurale Bearbeitung der Spielmaterialien und eigener Pflanzen mit KI-Unterstützung in trim.gd, joinery.gd und den Pflanzen-, Wasser- und Geländeshadern | eigen |
| Terrassenburg, Bogenbrücke und Ruine in der Ferne | Eigene prozedurale Modelle mit KI-Unterstützung aus horizon.gd und ridges.gdshader, Bildproben direkt aus Godot | eigen |
| Einzeln ausfallende Schindeln und Regen auf Ziegeldächern | Vorhandene Dachmodelle, mit KI-Unterstützung nach zusammenhängenden Ziegeln gruppiert und in joinery.gd, cladding.gdshaderinc und shingles.gdshader animiert | eigen |
| Grollmar, seine Hand und die Banner | Eigene, mit KI-Unterstützung programmierte Modelle und Animationen in fx/chisel.gd, fx/blackhand.gd und hud/grollmar.gd. Eigene Bannerzeichen im Shader, Mast aus art/staetten.py. Bildproben aus Godot. | eigen |
| Uferlichter, Handlaternen und Polarlicht | Eigene KI-unterstützte Gestaltung in GDScript und Shadern. | eigen |
| Hafen, Südwester, Kahn, Möwen, Fluke und Eislöcher | Eigene KI-unterstützte Gestaltung in fx/skiff.gd und Wasser-Shader. | eigen |
| Ringelschweif, längere Glieder, Greifhand, Mimik und Fell, Maske riverbank.svg | Eigene KI-unterstützte Gestaltung in art/ringel.py und Shadern, Uferlinien nach valley.png. | eigen |
| Lindenplatz, Brunnenstufen, Trog und drei Füllungen | Eigene KI-unterstützte Gestaltung in Blender, GDScript und Shadern. Quellen art/staetten.py und fx/square.gd. | eigen |
| Geschlossene Tierkörper von Kuh, Schaf, Hund und Katze | Eigene KI-unterstützte Gestaltung in art/fauna.py. Aufbereitung mit NumPy und scikit-image, nur zur Erzeugung nötig. | eigen |
| Eier, Flaum, Schalenbruch und Begegnungen der Jungtiere | Eigene KI-unterstützte Gestaltung in GDScript und Shadern. | eigen |
| Buch der Erinnerung mit 33 transparenten Tuschezeichnungen in `game/assets/ui/chronicle`, Buchbeschlägen, Reliefs, Pult und Feder | Drei eigens erzeugte Bildbögen aus OpenAI ImageGen, KI-generiert und für die Tintenfarbe des Spiels aufbereitet. Bildaufträge in `documents/presentation/bildauftrag-10.md`. Eigene Modelle aus `art/saal.py` und `art/gewoelbe.py`, Pergament in `leaf.gdshader`. | eigen |
| Runde 11, `game/assets/ui/ancestors.png` und die fünf Tuschezeichnungen `collapse`, `elder`, `farewell`, `lineage`, `paired` in `game/assets/ui/chronicle/` | Mit OpenAI ImageGen für dieses Spiel KI-generiert. Für die Porträts diente eine eigene Aufnahme aus Runde 10 als Vorlage. Druckfarbe, Motivzuordnung und Arbeitsaufträge stehen im [Bildbericht](documents/presentation/bildauftrag-11.md). | eigen |
| Runde 11, Brauen und Bart beider Tierarten, drei Erinnerungsbäume mit Halsband und Tatze, Bewegungen, Sternbild und Lichteffekte | Eigens für das Spiel mit KI-Unterstützung in GDScript und Godot-Shadern erstellt. Verwendet die vorhandenen Tierkörper, Dorffiguren sowie die eigenen Texturen für Laub, Borke und Rauschen. | eigen |
| Runde 11, `myth_cubcry.wav`, `myth_sigh.wav`, `myth_kinfarewell.wav` und `myth_pair.wav` in `game/assets/sfx/` | Tierlaute und zwei Instrumentalmotive mit OpenAI Sound KI-generiert, ohne externe Samples. Als Mono-WAV mit 24 kHz ausgegeben, Pegel angepasst, Enden ausgeblendet und den Seufzer gekürzt. | eigen |
| Bildproben `documents/presentation/ahnen11-*.jpg` | Eigene Godot-Aufnahmen und Übersicht der Spielgrafiken, für die Dokumentation verkleinert. | eigen |
| Runde 10, acht Kreaturenhäuser mit 258 Bauteilen in `game/assets/models/decor/beast_*.glb` und Anordnung in `works/stages.json` | Eigens für das Spiel mit KI-Unterstützung in Python und Blender modelliert. Generator `art/bestien.py` mit hauseigenen Grundformen und Materialien. | eigen |
| Runde 10, alle neuen Saalmodelle einschließlich der 14 Figurenreliefs, Glasfassungen, Architektur und Rangaltäre unter `game/assets/models/hall` | Eigene KI-unterstützte Blender-Modelle aus `art/gewoelbe.py`. Pip, Grimm und die anderen Figuren verwenden die bestehenden Körper und Texturen des Spiels. | eigen |
| Runde 10, Höhle, Denkmäler, Sockel, Figuren, Festdekorationen, Trachtenzubehör, Instrumente, Pflegerausrüstung und drei Throne in `game/assets/models/decor` | Eigene KI-unterstützte Modellierung in Blender mit `art/fest.py`, `art/staetten.py` und `art/bestien.py`. Fernstufen in `lods.res` vom Godot-Werkzeug des Projekts. | eigen |
| Göttersaal, Andenken, Bewegungen, Gedankensymbole, Bänder, Kapitelrahmen, Lichtzeichen und Festspiel | Eigene KI-unterstützte Gestaltung in GDScript und Godot-Shadern. Verwendet die bereits dokumentierten Schriften, Texturen, Flügel und Zeichen des Spiels. | eigen |
| `game/assets/ui/errands.jpg`, `annals.jpg`, `theatre.jpg` und `chapters/isle1.jpg` bis `isle6.jpg` | Für dieses Spiel mit OpenAI ImageGen KI-generiert. [Bildaufträge und Zuordnung](documents/presentation/bildauftrag-10.md). Keine externen Bildvorlagen. | eigen |
| Die 28 Tondateien `game/assets/sfx/myth_*.wav` aus Runde 10 | Für dieses Spiel mit dem OpenAI-Audiowerkzeug KI-generiert. Tierlaute, Wasser, Bürste, Balken, Kinder und Publikum, sechs Instrumente, Saaltür, drei Raumklänge, fünf Stationen und Buchgeräusche. Ausgewählt, zugeschnitten und als Mono-WAV mit 24 kHz ausgegeben. Keine fremden Samples als Ausgangsmaterial. | eigen |
| Bildproben `documents/presentation/saal10-*.jpg` | Eigene Screenshots aus Godot und Übersichten aus den oben genannten Spieldateien, für die Dokumentation verkleinert. | eigen |
| Wetterleiste, Wolkenschicht, Sonnenruf, Bodennebel, Fernwiesen und Wegsaum aus Runde 9 | Eigene KI-unterstützte Gestaltung in Godot mit GDScript und Shadern, mit den vorhandenen Gelände- und Wettertexturen und dem bereits verwendeten Donner. | eigen |
| Grollmars Thron und Mienen, Handschlag, Münze, Vertrag und Dorfzeichen | Eigene KI-unterstützte Modelle, Animation und Vektorgrafik in hud/throne.gd, hud/accord.gd, fx/accord.gd und fx/chisel.gd, auf Grundlage der vorhandenen Handschuhe und Büste. | eigen |
| Kraftprobe, Zweig, Rinde, Kuhglocke, Mähne, Augen und Pfotendruck | Eigene KI-unterstützte Modellierung und Animation für die bestehenden Kreaturen. Der Laut verwendet den vorhandenen Ruf. | eigen |
| Dorfbewohner, Reisegepäck, Linde und neuer Dorfbrunnen | Eigene KI-unterstützte Modelle aus portraits.gd, chisel.gd, square.gd und art/staetten.py sowie Shader und Animation in Godot. | eigen |
| Rangwappen, Waage, Titel, Blüten, Halbmond und Erwachen | Eigene KI-unterstützte Vektorgrafik, Animation und Shader in den Modulen ascent, hud und quests mit der vorhandenen Inter-Schrift. | eigen |
| Bildproben mond9-*.jpg | Eigene Aufnahmen aus Godot mit den hier aufgeführten Spielinhalten. Einige Aufnahmen kombinieren mehrere Kamerabilder. | eigen |
| Nebelvolk, pearl_*.glb und thorn_*.glb, Eulen und Stoffvarianten | Eigene KI-unterstützte Gestaltung auf Grundlage der Nebelhäuser in art/nebel.py, GDScript und Shadern. | eigen |
| Nebelvolk, mist_*.glb, Trachten und Geweiheulen | Eigene KI-unterstützte Gestaltung in Blender, GDScript und Shadern nach Studie B. Quelle art/nebel.py und Fachwerk-Bausatz. | eigen |
| Dünen-, Nebel- und Lagunenvolk, volk-a.jpg bis volk-c.jpg | KI-erzeugte Studien mit dem integrierten OpenAI-Bildwerkzeug auf Basis zweier Spielvorlagen des Auftraggebers. Bildaufträge in documents/presentation/voelker.md. | eigen |
| Brumms Körperbau und Bewegungen | Eigene Formregler und Skelettanimationen aus art/kreatur.py und life/puppet.gd, mit KI-Unterstützung entwickelt. | eigen |
| Göttliche Tafeln und Erfolgssiegel aus Runde 7 | Eigene Vektorgrafiken seraph.svg und eclipse.svg, Pfote und Spirale in regalia.gd, Materialien und Animationen mit KI-Unterstützung. Die Bildproben sind Aufnahmen aus Godot. | eigen |
| Kurze Fanfaren triumph_good und triumph_bad | Mit OpenAI Sound KI-erzeugte Instrumentalaufnahmen, jeweils 3,8 Sekunden. | eigen |
| Kitz, Wildbewegungen, Geweih- und Wolfszeichen, Aufnahmen aus Runde 6 | Eigene prozedurale Geometrie, Animation und Vektorgrafik mit KI-Unterstützung, Spielbilder aus Godot. Die fünf Wildlaute wolfruf, wolfknurr, wolfjaul, rehschreck und hufe wurden mit OpenAI Sound KI-erzeugt. | eigen |
| Jagdhütte und Wurfbewegung | Geweih, Spannrahmen und Räucherofen aus eigenen Blender-Skripten in art/staetten.py überarbeitet. Kleidung, Bewegung und Flug mit KI-Unterstützung am vorhandenen Skelett und Speermodell entwickelt. | eigen |
| Häuser an den Gassen | Eigene KI-unterstützte Gestaltung von Erkern, Anbauten, Dach- und Eingangsschmuck in trim.gd. | eigen |
| Wunderwerkstatt der Runde 7 | Die 16 Klänge sigil_* sind eigene Synthesen aus art/werkklang.py ohne Samples. Klangprogramm und 16 animierte Formen in omens.gdshader mit KI-Unterstützung entwickelt. | eigen |
| Die Wahl auf der Morgenklippe | Eigene KI-unterstützte Gestaltung in choice.gd, roost.gd, dawn.gdshader und moss.gdshader. Verwendet die vorhandene Talansicht valley.png und beide eigenen Tiermodelle. | eigen |
| Mühle, Terrassen, Aussichtstürme und Steinbrücke | Eigene KI-unterstützte Gestaltung in hillside.gd und art/bogen.py, mit Bauteilen aus horizon.gd und form.py. | eigen |
| Winterufer und Schnee auf den Bauwerken | Eigene KI-unterstützte Gestaltung von Eisfront, Rissen und Schneeverwehungen auf Grundlage der vorhandenen Materialien. | eigen |
| Hühner und Hofkatze | Eigene KI-unterstützte Gestaltung und Animation aus hens.gd, hens.gdshader und kitten.gdshader. | eigen |
| Morgenstimmung am Fluss | Eigene KI-unterstützte Gestaltung von Dunst, Gegenlicht und Blattgruppen mit bestehenden Texturen. | eigen |
| Bergwege | Eigene KI-unterstützte Gestaltung von Trockenmauern und Geländern aus climb.gd, dazu Bänke und Laternen aus dem Bestand. | eigen |
| Heilung und Regen | Eigene KI-unterstützte Gestaltung von Licht, Heilgesten, Wolken, Regenvorhängen, Ringen, Pfützen, Dampf und Regenbogen in Godot. | eigen |
| Fischerei | Eigene KI-unterstützte Gestaltung von Kleidung, Rute, Fangnetz, Trockenständer, Korb und Fischschwarm in portraits.gd, art/fischmarkt.py und shoal.gd. Drei neue Bewegungen auf der vorhandenen Grundhaltung in work_pose.gd. Bildproben aus Godot. | eigen |
| Weizen, Kohl und Kürbisse | Mit KI-Unterstützung programmiertes Pflanzennetz, Furchen, Reife- und Regenfarben in crops.gd, grain.gdshader und terrain.gdshader. | eigen |
| Wegstufe, Randpfosten und Wegränder | Mit KI-Unterstützung erstellte eigene Blender-Geometrie aus art/treppe.py und prozeduraler Bodenshader. Bildproben aus Godot. | eigen |
| Ringelschweif | Eigene, mit KI-Unterstützung programmierte Geometrie, Fell, Gesichtsformen, Materialien und Bewegungen nach Studie art-c aus diesem Projekt. Quelle art/ringel.py und puppet_ringel.gd. Bildproben aus Godot. | eigen |
| Kreaturenstudien art-a, art-b, art-c | Mit OpenAI ImageGen KI-erzeugte Konzeptbilder für die Auswahl der zweiten Art. | eigen |
| Winterwasser, Spuren, Traufe, geräumte Eingänge und Ausstattung der Jägerhütte | Eigene prozedurale Modelle und Shader mit KI-Unterstützung, Rinde auf vorhandener Materialgrundlage. | eigen |
| Brumms Pfote, Jagd, Gesichtsbewegungen und Fellfasern | Eigene Animation am vorhandenen Skelett und Shader mit KI-Unterstützung. | eigen |
| Dorfporträts, Umhang und Tücher, Kinder beim Spiel | Ergänzungen an Geometrie, Material und Bewegung, Drachen und Schneeball prozedural mit KI-Unterstützung. | eigen |
| Bausteine der Wunderwerkstatt und Regen auf dem Acker | Eigene Vektorzeichen, Shader, Bewegungen und Abwandlungen der vorhandenen Spielsymbole mit KI-Unterstützung. | eigen |
| Felssimse und Ranken am Waldrand | Prozedurale Geometrie, Material und Bewegung im Spiel mit KI-Unterstützung auf vorhandenen Felstexturen. | eigen |
| Werkzeuge, geknotete Tücher und Licht bei böser Gesinnung | Eigene Änderungen an prozeduralen Modellen, Materialien und Licht mit KI-Unterstützung. Vergleichsbilder der dritten Runde aus Godot. | eigen |
| Jahreszeiten – Laub, Blüten, Wiesen, Schneedecken, Kragen, Atem, Pollen, Glühwürmchen und Flocken | Bestehende Spielmodelle und Materialien, prozedurale Shader und Geometrie mit KI-Unterstützung programmiert. Vergleichsbilder direkt aus der Spielkamera in Godot 4.8. | eigen |
| Ortssiegel, Randpfeile, Kartenpuls und Lichtsäule | Eigene prozedurale Zeichnungen und Shader mit KI-Unterstützung auf der Basis von markers.gd, atlas.gd und beacon.gdshader. Bildproben aus Godot mit gestellten Meldungen. | eigen |
| Leine und Pflock, Blüten, Kettenglieder und Dornen am Halsband | Eigene prozedurale Geometrie, Materialien und Animationen mit KI-Unterstützung auf der Basis von lead.gd und tethers.gd. Bilder und zweite Bewegungsprobe aus Godot mit vorhandenem Spielton. | eigen |
| Kreatur und Hand – Streichen, Klaps, Leine, Halsband, Zielzeichen, Mimik, Körpergesten, Fellzustände und Zauberlicht | Eigene prozedurale Animation und Geometrie auf den vorhandenen Körpern, mit KI-Unterstützung programmiert in bond.gd, lead.gd, acting.gd, puppet.gd und den zugehörigen Shadern. Bildproben und Film der dritten Runde direkt aus Godot mit vorhandenem Spielton. | eigen |
| Dorfleben – Ähren, Wäsche, Holzgerüst, Balkenstapel, Schornsteinrauch und Schadensdarstellung | Eigene prozedurale Netze, Partikel und Shader aus KI-unterstützt erstelltem Code in homestead.gd, grain.gdshader, laundry.gdshader und village.gdshader. | eigen |
| Platz- und Schöpfbrunnen, Marktstand, Schmiede, Backofen, Mühlenrad mit Segeln, Altar und Monument | Eigene Blender-Modelle und Ergänzungen der bisherigen Projektmodelle mit art/werkstatt.py und art/staetten.py. Eigener Shader für Marmor, Gold und Glut. Modelle und Shader wurden mit KI-Unterstützung programmiert. | eigen |
| Siedlerboot und Funde – Heiligtum, Standbild, Gerippe, Wrack, Räuberlager und Truhe in zwei Zuständen | Weiterentwicklung der eigenen Rohfassungen aus art/staetten.py mit dem ergänzenden, KI-unterstützt programmierten Blender-Modul art/inseln.py. | eigen |
| Bugwelle und Besatzung | Eigener KI-unterstützter Shader bow_wave.gdshader und Inszenierung in ferry.gd mit den vorhandenen Dorfmodellen. | eigen |
| Kapuzen, Knüppel und Flickwerk | Eigene prozedurale Erweiterung des Figurennetzes aus KI-unterstützt erstelltem Code in portraits.gd. | eigen |
| Siegel eigener Wunder | Zeichen aus dem vorhandenen OmgGlyph der Werkstatt, im Spiel auf das Gelände projiziert mit eigenem, KI-unterstützt erstelltem Code in seals.gd und seal.gdshader. | eigen |
| Reiseausstattung und Gespann – Rucksack, Stab, Laterne, Esel, Geschirr, Räder, Karren und drei Warenladungen | Eigene, mit KI-Unterstützung programmierte Modelle aus portraits.gd und art/handel.py, in Blender 4.2 exportiert bzw. im Figurennetz erzeugt. Die Bewegung des Gespanns berechnet caravan.gd. | eigen |
| Dorfleben – neue Arbeits- und Tragebewegungen, Werkzeuge, Lasten, Saat, Feuer, Wasser und Beleuchtung | work_pose.gd ergänzt die genannten CC0-Grundbewegungen rechnerisch. Neue Geometrie, Bewegungsregie und Shader aus eigenem, KI-unterstützt erstelltem Code. Die Bilder zur zweiten Runde und die Bewegungsprobe stammen direkt aus Godot. | eigen |
| Kopfform der Bewohner | auf Grundlage von „Marble Bust 01“, Poly Haven, stark überarbeitet | CC0 |
| Teil der Geräusche (`game/assets/sfx`) | rubberduck auf OpenGameArt, dazu eigene Klangsynthese | CC0 / eigen |
| Instrumentenklänge der Musik (`game/assets/music`) | Versilian Community Sample Library, eigene Kompositionen | CC0 / eigen |
| Bauteile, Pflanzen, Dekor (`game/assets/models`), Musik, 59 von 76 Geräuschen | aus dem eigenen Projekt „Titanenruh“ übernommen | eigen |
| 44 Modelle für Stätten, Dorfplatz, Funde und Boot (`game/assets/models/decor`), Steinbruch und Vorräte | eigens erzeugt mit `art/staetten.py` und `art/vorrat.py` | eigen |
| Titellandschaft (`game/modules/shell/valley.png`), Eichenholz, Kalkputz und Borten (`game/assets/tex/old_oak.png`, `limewash.png`, `brocade.png`) | mit dem Bildgenerator von OpenAI aus eigenen Texten erzeugt, Wortlaut in [imagegen.md](documents/presentation/imagegen.md) und [materialien.md](documents/presentation/materialien.md) | **KI-erzeugt**; vor einem Verkauf Nutzungsrechte prüfen und beim Händler angeben |
| Siegel und Logo (`seal.glb`, `sigil.svg`), Titelbühne, Oberfläche, Gesichter und Kleidung der Bewohner | eigens erzeugt, Quelltexte in `art/seal.py` und den Modulen | eigen |
| Gesinnungstafeln und Piktogramme, Niederschlag und Blitzkanal, Lichtfäden, Feuerkugel, Schweif und Wunderfarben | Eigene prozedurale Geometrie, Zeichenvorschriften und Shader, mit KI-Unterstützung programmiert. Die Bildschirmfotos in `documents/presentation/astra.md` stammen direkt aus Godot. Keine neuen Fremddateien. | eigen |
| Wetter im Titelbild, Blütenblätter, neue Flügel und Saphir, Gesichter von Pip und Grimm, Hühner | Eigene prozedurale Modelle und Shader mit KI-Unterstützung im Quellcode, erzeugt aus `art/seal.py`, `art/berater.py`, `modules/fx/hens.gd` und der Titelbühne. Die bestehende KI-Titellandschaft bleibt Grundlage. | eigen |
| Texturen, Hand, Kreatur, Berater, 3D-Logo, Insel | eigens erzeugt, Quelltexte in `art/` | eigen |
| `native/gdextension_interface.h` | Godot Engine | MIT |

Nicht enthalten und nie benutzt: Inhalte aus Black & White, Creatures oder anderen geschützten Werken.

Werkzeuge ohne Auslieferung: Blender 4.2 (GPL), Python mit NumPy, SciPy und Pillow, Microsoft Visual C++, Zig 0.17.1 (MIT) für die Linux-Bibliothek.

## Schriften Inter und Crimson Text

Copyright 2016 The Inter Project Authors (https://github.com/rsms/inter)
Copyright (c) 2010, Sebastian Kosch (sebastian@aldusleaf.org), with Reserved Font Name "Crimson Text".

```
-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.
```

## Godot Engine (MIT-Lizenz)

Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.


Bestandteile Dritter in der Godot Engine:
- Godot Engine: 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat)
- Bullet Continuous Collision Detection and Physics Library: 2011, Ole Kniemeyer, MAXON, www.maxon.net; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat and Zlib)
- Bullet Continuous Collision Detection and Physics Library: 2003-2008, Erwin Coumans; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat and Zlib)
- Bullet Continuous Collision Detection and Physics Library: 2007, Starbreeze Studios; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat and Zlib)
- Linux AppStream Metadata File: 2017-2022, Rémi Verschelde (CC0-1.0)
- Godot Engine logo: 2017, Andrea Calabró (CC-BY-4.0)
- Betsy: 2020-2022, Matias N. Goldberg (Expat)
- Chipmunk2D Joint Constraints: 2007, Scott Lembcke (Expat)
- Open Dynamics Engine: 2001-2003, Russell L. Smith, Alen Ladavac, Nguyen Binh (BSD-3-clause)
- Jolt Physics: 2021, Jorrit Rouwe; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat)
- Jolt Physics: 2021, Jorrit Rouwe (Expat)
- Joint Non-Local Means (JNLM) denoiser: 2020, Manuel Prandini; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat)
- The Android Open Source Project: 2016-2020, The Android Open Source Project (Apache-2.0)
- ProcessPhoenix: 2015, Jake Wharton (Apache-2.0)
- Robert Penner's Easing Functions: 2001, Robert Penner; 2014-present, Godot Engine contributors; 2007-2014, Juan Linietsky, Ariel Manzur (Expat)
- CozyCubeGames' trail and lines plugin: 2024, CozyCubeGames (Expat)
- NVidia's FXAA 3.11, simplified by Simon Rodriguez: 2014-2015, NVIDIA CORPORATION; 2017 Simon Rodriguez (BSD-3-clause and Expat)
- Intel ASSAO and related files: 2016, Intel Corporation (Expat)
- Temporal Anti-Aliasing resolve implementation: 2016, Panos Karabelas (Expat)
- Subpixel Morphological Antialiasing: 2013, Jorge Jimenez; 2013, Jose I. Echevarria; 2013, Belen Masia; 2013, Fernando Navarro; 2013, Diego Gutierrez (Expat)
- AccessKit: 2023, The AccessKit Authors. (Expat)
- AMD FidelityFX Super Resolution: 2021, Advanced Micro Devices, Inc. (Expat)
- AMD FidelityFX Super Resolution 2: 2022-2023, Advanced Micro Devices, Inc. (Expat)
- ANGLE: 2018, The ANGLE Project Authors. (BSD-3-clause)
- Arm ASTC Encoder: 2011-2025, Arm Limited (Apache-2.0)
- Basis Universal: 2019-2025, Binomial LLC. (Apache-2.0)
- Brotli: 2009, 2010, 2013-2016 by the Brotli Authors. (Expat)
- CA certificates: Mozilla Contributors (MPL-2.0)
- Clipper2: 2010-2025, Angus Johnson (BSL-1.0)
- Convection Texture Tools Stand-Alone Kernels: 2018, Eric Lasota; 2018, Microsoft Corp. (Expat)
- D3D12 Memory Allocator: 2019-2026, Advanced Micro Devices, Inc. (Expat)
- DirectX Headers: Microsoft Corporation (Expat)
- doctest: 2016-2023, Viktor Kirilov (Expat)
- dr_libs: 2020, David Reid (Unlicense or MIT-0)
- Embree: 2009-2021 Intel Corporation (Apache-2.0)
- ENet: 2002-2024, Lee Salzman (Expat)
- etcpak: 2013-2026, Bartosz Taudul (BSD-3-clause)
- DroidSans font: 2008, The Android Open Source Project (Apache-2.0)
- Inter font: 2016, The Inter Project Authors (OFL-1.1)
- JetBrains Mono font: 2020, JetBrains s.r.o. (OFL-1.1)
- Noto Sans font: 2012, Google Inc. (OFL-1.1)
- Open Sans font: 2020, The Open Sans Project Authors (OFL-1.1)
- Vazirmatn font: 2015, The Vazirmatn Project Authors. (OFL-1.1)
- The FreeType Project: 1996-2026, David Turner, Robert Wilhelm, and Werner Lemberg. (FTL)
- GamepadMotionHelpers: 2020-2023, Julian "Jibb" Smart (Expat)
- glad: 2013-2022, David Herberth; 2013-2020, The Khronos Group Inc. (CC0-1.0 and Apache-2.0)
- glslang: 2015-2020, Google, Inc.; 2014-2020, The Khronos Group Inc; 2002, NVIDIA Corporation. (glslang)
- Graphite engine: 2010, SIL International (Expat)
- Grisu2 float serialization algorithm: 2009, Florian Loitsch; 2018-2023, The simdjson authors (Expat and Apache-2.0)
- HarfBuzz text shaping library: 2010-2022, Google, Inc.; 2015-2020, Ebrahim Byagowi; 2019,2020, Facebook, Inc.; 2012, 2015, Mozilla Foundation; 2011, Codethink Limited; 2008, 2010, Nokia Corporation and/or its subsidiary(-ies); 2009, Keith Stribley; 2011, Martin Hosken and SIL International; 2007, Chris Wilson; 2005-2006, 2020-2023, Behdad Esfahbod; 2004, 2007-2010, 2013, 2021-2023, Red Hat, Inc.; 1998-2005, David Turner and Werner Lemberg; 2016, Igalia, S.L.; 2022, Matthias Clasen; 2018, 2021, Khaled Hosny; 2018-2020, Adobe, Inc.; 2013-2015, Alexei Podtelezhnikov (HarfBuzz)
- International Components for Unicode: 1991-2026, Unicode, Inc. (Unicode)
- libbacktrace: 2012-2021, Free Software Foundation, Inc. (BSD-3-clause)
- libjpeg-turbo: 2009-2025, D. R. Commander; 2015, Viktor Szathmáry.; 1991-2020, Thomas G. Lane, Guido Vollbeding (BSD-3-clause and IJG)
- KTX: 2013-2020, Mark Callow; 2010-2020 The Khronos Group, Inc. (Apache-2.0)
- OggVorbis: 2002, Xiph.org Foundation (BSD-3-clause)
- OggVorbis: 2002-2020, Xiph.org Foundation (BSD-3-clause)
- libpng: 1995-2026, The PNG Reference Library Authors.; 2018-2026, Cosmin Truta.; 2000-2002, 2004, 2006-2018 Glenn Randers-Pehrson.; 1996-1997, Andreas Dilger.; 1995-1996, Guy Eric Schalnat, Group 42, Inc. (Zlib)
- OggTheora: 2002-2009, Xiph.org Foundation (BSD-3-clause)
- WebP codec: 2010, Google Inc. (BSD-3-clause)
- Manifold: 2020-2026, The Manifold Authors (Apache-2.0)
- Mbed TLS: The Mbed TLS Contributors (Apache-2.0)
- meshoptimizer: 2016-2026, Arseny Kapoulkine (Expat)
- metal-cpp: 2024, Apple Inc. (Apache-2.0)
- mingw-std-threads: 2016, Mega Limited (BSD-2-clause)
- MiniUPnP Project: 2005-2025, Thomas Bernard (BSD-3-clause)
- MiniZip: 1998-2026, Gilles Vollant; 2007-2008, Even Rouault; 2009-2010, Mathias Svensson (Zlib)
- bcdec: 2022, Sergii Kudlai (Unlicense or Expat)
- Fast Filtering of Reflection Probes: 2016, Activision Publishing, Inc. (Expat)
- FastLZ: 2005-2020, Ariya Hidayat (Expat)
- FastNoise Lite: 2023, Jordan Peck and contributors (Expat)
- libjingle: 2012-2013, Google Inc. (BSD-3-clause)
- NVIDIA NVAPI (minimal excerpt): 2019-2022, NVIDIA Corporation (Expat)
- OK Lab color space: 2021, Björn Ottosson (Expat)
- Minimal PCG32 implementation: 2014, M.E. O'Neill (Apache-2.0)
- PolyPartition / Triangulator: 2011-2021, Ivan Fratric and contributors (Expat)
- Quite OK Audio Format: 2023, Dominic Szablewski (Expat)
- r128 library: Alan Hickman (Unlicense)
- SMAZ: 2006-2009, Salvatore Sanfilippo (BSD-3-clause)
- SMOL-V: 2016-2024, Aras Pranckevicius (Unlicense or Expat)
- stb libraries: Sean Barrett (Unlicense or Expat)
- YUV2RGB: 2008-2011, Robin Watts (BSD-2-clause)
- Multi-channel signed distance field generator: 2014-2025, Viktor Chlumsky (Expat)
- OffsetAllocator: 2023, Sebastian Aaltonen (Expat)
- OpenXR Loader: 2020-2026, The Khronos Group Inc. (Apache-2.0)
- PCRE2: 1997-2007, University of Cambridge; 2007-2024, Philip Hazel; 2009-2024, Zoltan Herczeg (BSD-3-clause)
- re-spirv: 2024, renderbag and contributors (Expat)
- Recast: 2009, Mikko Mononen (Zlib)
- RVO2: 2016, University of North Carolina at Chapel Hill (Apache-2.0)
- SDL: 1997-2026, Sam Lantinga (Zlib)
- hidapi: 2010, Alan Ott, Signal 11 Software (BSD-3-clause)
- SPIRV-Cross: 2015-2021, Arm Limited (Apache-2.0 or Expat)
- SPIRV-Headers: 2015-2024, The Khronos Group Inc. (Expat)
- SPIRV-Reflect: 2017-2022, Google Inc. (Apache-2.0)
- Swappy: 2019, The Android Open Source Project (Apache-2.0)
- ThorVG: 2020-2026, The ThorVG Project (Expat)
- TinyEXR: 2014-2021, Syoyo Fujita; 2002, Industrial Light & Magic, a division of Lucas Digital Ltd. LLC (BSD-3-clause)
- ufbx: 2020, Samuli Raivio (Expat)
- V-HACD: 2011, Khaled Mamou; 2003-2009, Erwin Coumans (BSD-3-clause)
- volk: 2018-2025, Arseny Kapoulkine (Expat)
- Vulkan Headers: 2015-2025, The Khronos Group Inc.; 2015-2025, Valve Corporation; 2015-2025, LunarG, Inc. (Apache-2.0)
- Vulkan Memory Allocator: 2017-2025, Advanced Micro Devices, Inc. (Expat)
- Wayland core protocol: 2008-2012, Kristian Høgsberg; 2010-2012, Intel Corporation; 2011, Benjamin Franzke; 2012, Collabora, Ltd. (Expat)
- Wayland protocols: 2008-2013, Kristian Høgsberg; 2010-2013, Intel Corporation; 2013, Rafael Antognolli; 2013, Jasper St. Pierre; 2014, Jonas Ådahl; 2014, Jason Ekstrand; 2014-2015, Collabora, Ltd.; 2015, Red Hat Inc. (Expat)
- Mesa Wayland protocols: 2008-2011, Kristian Høgsberg; 2010-2011, Intel Corporation (X11)
- Wslay: 2011, 2012, 2015, Tatsuhiro Tsujikawa (Expat)
- xatlas: 2018-2020, Jonathan Young; 2013, Thekla, Inc; 2006, NVIDIA Corporation, Ignacio Castano (Expat)
- zlib: 1995-2026, Jean-loup Gailly and Mark Adler (Zlib)
- Zstandard: Meta Platforms, Inc. and affiliates. (BSD-3-clause)

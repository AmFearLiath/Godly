# 14 · Stand der Umsetzung

Stand: 29. Dezember 2026, Version 0.1.0, Zweig `entwicklung`. Dieses Kapitel sagt, was wirklich läuft, was geprüft ist und was fehlt. „Geprüft“ heißt: Es gibt einen Test oder eine Messung, siehe [17 – Tests und Leistung](17-tests-performance.md). Ohne Prüfung gibt es keine Bewertung.

**Einordnung:** Die Phasen 1 bis 3 (Analyse, Framework, technischer Nachweis) sind abgeschlossen. Phase 4 (Vertical Slice) ist spielbar: ein Einstieg mit Aufgaben, drei Dörfer, ein gegnerischer Gott, Bauen, Landformung, Kreaturenaufträge und erzeugte Welten. Abgenommen ist sie nicht. Bisher hat nur der Projektgründer gespielt, seine Rückmeldungen sind eingearbeitet. Eine Solo-Kampagne mit sechs Kapiteln ist da, aber noch von niemandem durchgespielt. Alles über zwei Völker und zwei Kreaturenarten hinaus fehlt.

## Technischer Nachweis (Kapitel 08)

| Nachweis | Ergebnis |
|---|---|
| Dorf mit 200 Bewohnern | erfüllt, dazu zwei weitere Dörfer mit zusammen rund 100 Bewohnern, Bildraten in Kapitel 17 |
| Animierte Fellkreatur | erfüllt, prozeduraler Gang, langes Fell, genetisch bestimmtes Aussehen, wächst auf Hausgröße |
| Tausende Pflanzen | erfüllt, jede einzeln greifbar und brennbar |
| Fluss und Wasserfall | erfüllt: Fluss, See, Meer, 36 m hoher Wasserfall mit Gischt |
| Tageszeit und Wetter | erfüllt: Tag, Nacht, Wolken, Nebel, Regen, Schnee, Gewitter |
| Hand mit Wurfphysik | erfüllt, Jolt, mehrere Hände zugleich |
| Gebäudezerstörung | erfüllt, Tragwerk je Bauteil, Bewohner und Gott bauen wieder auf |
| Fließende Gesinnung von Welt und Oberfläche | erfüllt für Himmel, Licht, Pflanzen, Hand, Gebäudestil und Oberfläche; Stätten haben noch keine göttliche und höllische Fassung |
| Netztest mit zwei Spielern | erfüllt, siehe Kapitel 17 |
| Über 10.000 abstrakte Agenten | erfüllt, 10.000 in 3 bis 11 ms je Simulationsschritt, zehn Schritte je Sekunde |

## Anforderungen

| ID | Stand | Beleg und Lücke |
|---|---|---|
| G-001 | teilweise | Grundgefühl spielbar; bisher ein Spieler |
| G-002 | umgesetzt | Greifen, Tragen, Werfen, Pflanzen, Streicheln, Schlagen; Tests `world`, `shared` |
| G-003 | umgesetzt | Kamera von Bodennähe bis Inselblick; nur mit Maus und Tastatur, kein Gamepad |
| G-004 | teilweise | vier Stufen gemessen; die Bildqualität nähert sich dem Zielbild, erreicht es aber noch nicht |
| G-005 | teilweise | Sandbox und ein Einstieg mit Startsequenz, Aufgaben und Entscheidungen, Test `quests`; sechs Ränge vom kleinen zum allmächtigen Gott, Test `ascent`; zwölf Begebenheiten mit Antworten und Folgen, Test `tales`; Kampagne siehe G-059 |
| G-006 | umgesetzt | autoritativer Server, Tests `netztest`, `repeat`, `shared` |
| G-007 | umgesetzt | eine Kreatur mit Bedürfnissen, Zielen und Begründungen; ihr Körper folgt der Haltung (rund, schlank, dürr, muskulös) mit Folgen für Tempo, Kraft und Kälte, Test `life`; ihre Gesinnung bestimmt die Kost, der Spieler wählt Pflegeplan und Futter und lässt sie mit Bäumen und Felsen trainieren, Test `diet`; Tröge zeigen ihre Füllung, einige Handlungen haben noch knappe Bewegungen |
| G-008 | teilweise | Vererbung und Mutation geprüft; Balz und Eier im Spielablauf; zwei Arten mit eigenem Wesen, Paarung nur unter sich, Test `species`; weitere Arten und Räuber-Beute-Beziehungen zwischen Kreaturen fehlen |
| G-009 | umgesetzt | Kreatur und Bewohner, Tests `life`, `population` |
| G-010 | umgesetzt | Lob, Strafe, Zusehen, eigene Erfahrung |
| G-011 | umgesetzt | Beruf, Familie, Freundschaft, Erinnerung, Gerüchte, Legenden |
| G-012 | teilweise | drei Dörfer, Bauplätze, 43 Stätten und Werkstätten, Selbstausbau, Händlerkarren zwischen Dörfern; keine Verwaltung |
| G-013 | teilweise | sechs Wunder mit Weltwirkung, verstärkt durch Stätten, sieben Verbindungen aus zwei Wundern, dazu bis zu drei eigene Wunder je Welt aus 16 Bausteinen, Tests `divine`, `forge`; Wetter für die ganze Insel, Test `weather` |
| G-014 | umgesetzt | sechs Achsen, Test `divine`; spürbare Folgen für Preise, Zuzug, Kraft und fremde Dörfer, erklärt in der Startsequenz und im Fenster „Dein Weg“, Test `ascent` |
| G-015 | teilweise | 113 Beraterzeilen, Intro, kleine Vorfälle aus 38 Taten, 28 Dingen und 33 Irrtümern; ob es lustig ist, hat noch kein Mensch beurteilt |
| G-016 | umgesetzt | siehe [16 – SDK](16-sdk.md) |
| G-017, G-041 | umgesetzt | 3207 Texte, Deutsch und Englisch vollständig, Test `texts` |
| G-018 | umgesetzt | [LIZENZEN.md](../LIZENZEN.md) |
| G-019 | umgesetzt | Weiterspielen und Laden führen zu exakt derselben Welt, Test `repeat` |
| G-020 | teilweise | Wetter, Feuer, Wachstum, Geländeverformung; Jahreszeiten mit Ernte, Heizen, Frieren und eigenem Wetter, Test `year`; Hirsche und Wölfe leben in Rudeln, jagen, fliehen und vermehren sich, Test `wild`; Felder reifen durch Pflege und Regen und werden abgeerntet, Test `farm`; Fischer angeln am Hafen, Test `fish`; weitere Tierarten fehlen |
| G-021 | teilweise | ein gegnerischer Gott mit Gesicht, eigener Kraft, Wundern und Überfällen, Test `faith`; Verhandlungen mit Geschenk, Waffenruhe, Tribut, Wette, eigenen Forderungen und Wortbruch, Test `parley`; keine Heere, nur ein Gegner |
| G-022 | teilweise | Windows-Server geprüft; Linux-Bibliothek gebaut, aber nie ausgeführt |
| G-023 | teilweise | Berater mit Mimik, Gestik und Untertiteln; bewusst ohne Stimmen, bis gute Aufnahmen vorliegen |
| G-024 | teilweise | zwei Kreaturenarten, vor dem Spiel gewählt; zwei Völker mit eigener Baukunst, Tracht, Namen und Vorlieben, das Nebelvolk als Nachbar oder als eigenes Volk, Test `folk`; eigene Küche, Aberglaube, vier Feste mit Wunsch an den Gott und je ein eigener Bau, Test `customs`; seine Häuser ändern sich noch nicht mit der Gesinnung |
| G-025 | teilweise | Genom, Gesinnung, Berater, Wunder; Welt, Quests, Kultur fehlen |
| G-026, G-037 bis G-039 | umgesetzt | Bäume, Felsen, Findlinge, Vorräte, Bauteile, Bewohner und die Kreatur (Umschalt und Klick), Test `lift` |
| G-027 bis G-031 | offen | Optionen |
| G-032 | umgesetzt | neues Siegel, Intro und Titelbühne, siehe [Präsentation](presentation/README.md) |
| G-033 | umgesetzt | Godot 4.8, GDScript und C++ |
| G-034 bis G-036 | offen | Entscheidungen des Projektgründers |
| G-040 | umgesetzt | |
| G-042 | umgesetzt | 44 baubare Bauten mit Bedarf, Aufgabe und Wirkung, darunter Jagdhütte (Test `hunt`), Heilbad, Schule, Wunderarena und Genomheiligtum für die Kreatur, Test `works`; göttliche und höllische Fassungen fehlen |
| G-043 | umgesetzt | Tragwerk je Bauteil, Trümmer greifbar, Bewohner löschen und reparieren, der Gott setzt Ruinen selbst wieder zusammen (Taste U oder T); Tests `world`, `shared`, `mending` |
| G-044 | umgesetzt | kleiner Start mit 24 Bewohnern, Wachstum, Bekehrung durch Gutes, Furcht oder Handel, Familien ziehen um, Siedler kommen per Boot, Test `journeys`; unbekanntes Land liegt unter Wolken, Kreatur, Händler und Kundschafter decken es auf, Test `discovery`; sechs Arten von Funden mit je einer guten und einer bösen Wahl, Wegelagerer als Gefahr, die sichtbar ins Dorf ziehen und unterwegs aufzuhalten sind, bei Tag stellen sich ihnen Bewohner entgegen, Test `finds`; Zeichen über dem Ort, Randpfeil, Glocke und Karte zeigen, wo etwas los ist, Test `alerts` |
| G-045 | umgesetzt | Aufträge mit Abwägung, Ablehnung und Begründung, Lernen aus Lob und Strafe, Test `life`; Leine an der Hand oder am Pflock, Jagd auf Wegelagerer, Test `leash`; Jagd auf Wild und Vertreiben von Wölfen, Test `wild` |
| G-046 | teilweise | heben, senken, glätten, ebnen, Rampen und Terrassen, Rückgängig, Kosten, Test `land`; Flussbetten und neue Wasserflächen fehlen |
| G-047 | teilweise | Modelle, Effekte, Kreatur und Musik eigen; Bewegungen der Bewohner und ein Teil der Geräusche sind CC0 |
| G-048 | umgesetzt | Inseln aus Zahl oder Text, Vorschau, feste Generatorversion, Prüfung auf bewohnbaren Start, Test `worlds` |
| G-050 | umgesetzt | jedes Tier hat Lieblinge, Ängste, Schätze, Freunde, Launen und Erinnerungen und nennt seine Gründe, Test `soul`; zwei Wesen unterscheiden sich messbar; dreizehn eigene Gesten je Art und Gedankenzeichen über dem Kopf |
| G-051 | umgesetzt | Kindheit, Alter mit grauem Fell und langsamerem Gang, Eltern füttern und unterrichten Junge, Partnerwahl nach gegenseitiger Sympathie, Stammbaum als Sternbild im Göttersaal, Weltregel zur Sterblichkeit, Test `kin`; eigene Bewegungen für Fürsorge, Erschöpfung und Abschied fehlen |
| G-052 | teilweise | acht Gebäude mit je drei Stufen, Bau durch Bewohner, Schaden je Stufe, gütige und schreckliche Gestalt, Test `stages`; eigene Bausätze aus 258 Bauteilen (Runde 10), Pfleger am Versorgungshof und Bad; keine Gestalt je Volk |
| G-053 | teilweise | Kraft, Ausdauer, Geschick, Leibesfülle, Zauberkunst; Selbstvertrauen und geistige Reife fehlen |
| G-054 | teilweise | zwei Völker mit Bau, Tracht, Namen, Vorlieben; Feste, Musik, Küche und Aberglaube je Volk fehlen |
| G-055 | umgesetzt | Streiche, Begebenheiten, übertriebene Sagen; Baukasten für kleine Vorfälle aus Tat, Ding, Zeuge und Irrtum, in einer Stunde Spiel wiederholt sich nichts, Tests `mishaps` und `mishaps_hour`; eigene Bewegungen, Bilder und Klänge fehlen |
| G-056 | umgesetzt | Weltchronik mit Wahrheit und Sage, Denkmäler, Feiertage, Lebenslauf jeder Kreatur, Test `chronicle`; 33 Tuschebilder und ein Fries im Göttersaal, für die fünf Ereignisse der Generationen fehlen die Bilder noch |
| G-057 | teilweise | drei Disziplinen in der Arena gegen Dorfgegner, zweite Tiere und das Untier des Rivalen, Test `stages`; keine Turniere zwischen Spielern |
| G-058 | teilweise | 40 Testreihen, Netztest mit Verzögerung; keine Prüfung bei jedem Push, kein Langzeitlauf, Linux nie ausgeführt |
| G-059 | umgesetzt | sechs Kapitel mit Vorspann, eigenen Aufgaben, Enden und Epilog, Tests `campaign`, `chapters`; Schwierigkeit und Länge nie von Menschen erprobt |
| G-049 | umgesetzt | Voreinstellungen, Regeln auch während der Partie, Austausch als kurzer Code |
| G-060 bis G-063 | begonnen | Konzept, Verträge und Auftrag stehen, der Anschluss im Framework ist da (Test `start`); Editoren, Labor und Bibliothek baut Gemini, siehe [Kapitel 21](21-atelier.md) |

## Qualitätsbewertung

Schulnoten im Vergleich zum Anspruch aus Kapitel 00, streng gemeint. Ohne Prüfung keine Note.

| Bereich | Note | Begründung |
|---|---|---|
| Framework, Speichern, Netz | 2 | gründlich getestet, noch keine Langzeitprobe über Stunden oder echtes Internet |
| Leistung | 2 | auf „hoch“ an allen fünf Messorten 75 bis 99 Bilder/s; einzelne lange Bilder nach Wundern sind noch ungeklärt |
| Bewohner | 2− | verteilen sich im Dorf, gehen und arbeiten glaubwürdig, Übergänge zwischen Bewegungen laufen weich ineinander, auf Treppen und Stegen stehen sie auf den Stufen und Planken |
| Kreatur | 3+ | nachvollziehbares Verhalten, lernt Wunder, findet um Hindernisse herum; zwei Arten zur Wahl |
| Zerstörung und Hand | 2− | überzeugend, Feinschliff bei schweren Lasten nötig |
| Grafik | 2− | Häuser, Bewohner, Dorfplatz und Wege nach den neuen Vorlagen; Burg, Viadukt und Ruine am Horizont, Mühle, Hanggärten, Hühner und Nutztiere sind da, Dörfer sind verschachtelt, steile Wege haben Treppen; ein zweites Volk baut mit Schindeln und Moos, siehe [19](19-art-bible.md) |
| Berater und Intro | 2 | neu inszeniertes Intro mit eigener Titelbühne, ohne Stimmen fehlt etwas Wirkung |
| Oberfläche | 2− | Marmor, Glas oder Obsidian je nach Gesinnung, Erfolgsmeldung in der Bildmitte; kein Gamepad |
| Ton und Musik | keine | nie bewertet, da nur ohne Ton geprüft |
| Spielspaß, Balance, Einstieg | keine | keine Spieltests mit Menschen |

## Bekannte Schwächen

- Kampagne: Jede Aufgabe ist im Test lösbar, aber kein Mensch hat ein Kapitel zu Ende gespielt. Länge, Tempo und Schwierigkeit sind geschätzt.
- Kreaturengebäude: Bei sehr großen Tieren oder am Hang können sich Bürste des Pflegers und Pfote verfehlen.
- Klang: 28 neue Geräusche für Tiere, Höfe und Saal sind künstlich erzeugt (keine Stimmen). Wie sie zusammen über Lautsprecher wirken, hat noch niemand beurteilt.
- Kleine Vorfälle: Häufigkeit und Folgen sind geschätzt. Zuschauer nutzen vorhandene Bewegungen, Klänge fehlen. Zwischen eng stehenden Häusern bleibt auch der beste Blickwinkel manchmal verdeckt.
- Denkmäler entstehen weiter aus drei Gesamtmodellen; Astras frei kombinierbare Sockel, Statuen und Kränze sind da, aber noch nicht mit der Chronik verbunden.
- Wettkämpfe laufen als kurzer Auftritt mit Meldung ab, Gegner aus den Dörfern sind nicht zu sehen.
- Zum Fest kommen vom ganzen Dorf nur einige Leute, im Test zwölf von neunzig; eigene Tänze und Schmuck fehlen.
- Die Chronik kennt 33 Arten von Ereignissen mit je einer Sage in drei Größen. Wer viele Jahre spielt, liest manche zweimal.

- Werkzeuge treffen Boden und Werkbank nicht überall genau, weil alle dieselbe Griffhöhe haben.
- Ab und zu dauert ein einzelnes Bild nach einem Wunder 36 bis 64 ms. Die größte Ursache, das ständige Neupflastern des Marktplatzes, ist behoben; der Rest entsteht beim Zeichnen und ist nicht geklärt.
- Die ausgewachsene Kreatur weicht Bäumen nur sanft aus und läuft durch dichte Gruppen hindurch; Häuser streift sie selten (0,1 bis 0,2 % ihrer Wege).
- Der Rücken der Berater wirkt von hinten kahl.
- Zu Spielbeginn häufen sich Geburtsmeldungen; aus 200 gewünschten Bewohnern werden 186 bis 198.
- Mit 738 sichtbaren Bewohnern sinkt „hoch“ auf 56 Bilder/s.
- Eigene Handlungen wirken im Netz erst nach 0,2 bis 0,3 Sekunden, weil sie auf den nächsten Takt warten.
- Wer im Werkzeugfenster des Gastgebers die Welt ändert, gleicht Mitspieler erst über die Berichtigung an, also bis zu sechs Sekunden später.
- Die Wolken über unbekanntem Land kosten auf „hoch“ 0,7 bis 3 Millisekunden je Bild.
- Die Leine wirkt immer: Ein unwilliges Tier wird bockig, reißt sich aber nie los. Angebunden wird nur ein Tier je Pflock.
- Hinweise gibt es für Wegelagerer, Wölfe, äsendes Wild auf den Feldern, Überfälle, Brände, Begebenheiten, Aufträge, Hunger und Frost, nicht für Krankheit.
- Jahreszeiten: Ein Jahr dauert acht Tage, also gut eine Stunde. Gerechnet wurden ganze Jahre ohne Eingriff des Spielers: Ein Dorf mit 24 Leuten geriet je nach Startwert im Winter gar nicht oder rund neun Minuten in Holznot, keines starb aus; ab 80 Leuten reichte der Vorrat. Ob sich das fordernd anfühlt, muss ein Spieltest zeigen. Wege, Tempo und Wunder kennen den Winter nicht, Flüsse frieren nicht zu.
- Alte Spielstände bekommen die Jahreszeiten ebenfalls; je nach Tag beginnt das Weiterspielen mitten im Winter. In den Weltregeln lassen sie sich abschalten.
- Wildtiere: Auf acht erzeugten Welten wurden je drei Jahre Rudel und Kalender gerechnet, das Dorf stand dabei still. Es blieben 12 bis 34 Hirsche und Rehe. Wölfe schrumpften auf manchen Inseln bis auf ein Tier, dann wandern neue zu. Ans Dorf kamen sie null- bis dreimal im Jahr. Ob das spannend oder lästig ist, muss ein Spieltest zeigen.
- Wölfe reißen im Dorf nur „ein Schaf“ als Abzug vom Nahrungsvorrat. Die Kreatur dagegen frisst echte Kühe und Schafe von der Weide, sie fehlen dann bis zum Nachwuchs. Bären, Füchse und Vögel als echte Tiere gibt es nicht.
- Ein erlegtes Tier ist vorerst das liegende Modell auf der Seite, Kitze und Welpen sind verkleinerte Erwachsene, und für Wolfsgeheul, Hufe und Warnlaute fehlen noch die Klänge. Alles ist in Astras Runde 6 bestellt.
- Bei Tag stellen sich Bewohner den Wegelagerern vor dem Dorf entgegen, nachts nur die Jäger, falls das Dorf eine Jagdhütte hat. Im Test gewannen sie jeden Kampf bei Tag; eine Niederlage ist nur mit künstlich gestärkten Räubern geprüft. Ob das zu leicht ist, muss ein Spieltest zeigen.
- Zwölf Begebenheiten wiederholen sich nach etwa einer Stunde Spielzeit. Preise und Folgen sind geschätzt, nicht erprobt; eigene Bilder fehlen, statt ihrer steht dort ein Zeichen.
- Eigene Wunder zeichnen ihr Zeichen in gewählter Farbe auf den Boden, eigene Effekte oder Klänge haben sie nicht. Ihre Preise sind gerechnet, nicht im Spiel erprobt. Anlegen kann sie nur, wer die Welt ausrichtet.
- Auf der Karte der Standardinsel liegen sieben Funde; ob das zu viel oder zu wenig ist, muss ein Spieltest zeigen.
- Kost und Training: Für Stemmen, Betteln und Rindefressen fehlen noch ausgearbeitete Bewegungen, sie sind bei Astra bestellt. Wie schnell ein Tier rund, schlank oder muskulös wird, ist an zwei gerechneten Tagen eingestellt, nicht im Spieltest.
- Das Nebelvolk gibt es nur in neuen Welten; ältere Spielstände behalten ihre Dörfer. Seine Häuser sehen bei guter und böser Gesinnung gleich aus, zwei Bausätze dafür sind bei Astra bestellt. Der Unterschied im Alltag beschränkt sich auf Vorlieben, Namen und die Eule, die nur nachts zustimmt.
- Verhandeln: Preise, Fristen und Grollmars Bereitschaft sind geschätzt und nur gerechnet geprüft. Er bietet je Partie nur wenige verschiedene Vorstöße an, und im Netz sprechen alle Mitspieler als ein Gott mit ihm.
- Gerufenes Wetter gilt immer für die ganze Insel. Preise und Wirkung auf die Stimmung sind geschätzt. Im Nebel bricht kein neuer Überfall auf; einer, der schon unterwegs ist, kehrt nicht um.
- Trampelpfade folgen dem 6-Meter-Raster der Wegsuche. Eine erste eigene Straße entsteht nach gut zwei Spieltagen, ungenutzte brauchen rund 13 Tage zum Zuwachsen.
- Eine geworfene Kreatur verletzt sich selbst, richtet aber an Häusern keinen Schaden an.
- Wiederaufbau durch den Gott: Preise (rund 8 bis 17 Kraft für eine Hütte oder ein Wohnhaus, höchstens 90 für ein Großbauwerk, eigener Schaden zur Hälfte) sind gerechnet, nicht im Spieltest erprobt. Wer beim Unglück verletzt wurde oder starb, kommt dadurch nicht zurück. Schaden durch die eigene Kreatur zählt als fremder, außer wenn sie Feuer speit. Eigene Klänge und Bilder fehlen, es klingen die vorhandenen Bretter.
- Felder: Reife, Ernte, Regen, Feuer und Fraß wirken und stehen im Spielstand, Weizen, Kohl und Kürbis sehen verschieden aus. Im Mittel bringt ein Feld im Test 1,10-mal so viel wie das frühere gleichförmige; ob das die Versorgung zu leicht macht, muss ein Spieltest zeigen.
- Fischer gibt es nur mit einem Hafen, also ab 40 Bewohnern. Der Fischbestand kann nicht leergefischt werden, und auf zugefrorenem Wasser wird vorerst weiter wie im Sommer geangelt.
- Ringelschweif unterscheidet sich in Anlagen (neugieriger, verspielter, gelehriger, kleiner, weniger ruhig) und Vorlieben. Wie stark man das beim Spielen merkt, muss ein Spieltest zeigen. Eigene Handlungen, die nur eine Art kann, gibt es nicht.
- Die andere Art kommt später nur über ein Ei der Ahnen am Genomheiligtum dazu, und erst, wenn das erste Tier einen Partner hat. Beide Arten können keine Mischlinge bekommen.
- Generationen: Ein Tier lebt je nach Erbgut etwa fünf Jahre zu acht Tagen, das sind rund fünf Stunden Spielzeit. Ob das zu kurz oder zu lang ist, muss ein Spieltest zeigen. Drei Generationen wurden im Test mit fünffachem Wachstum, satten Mägen und warmen Eiern gerechnet, nicht in gewöhnlicher Spielzeit. Graue Haare und langsamer Gang sind da, eine eigene Altersgestalt und Bewegungen für Füttern, Lehren, Humpeln und Abschied sind bei Astra bestellt.
- Bei „Vergänglich“ wächst am Ort des Abschieds ein Gedenkbaum mit Tatzenabdruck und Halsband, bei bösen Tieren ein verkohlter mit einer Knospe. Hinterlässt ein Tier keine Jungen, bleibt der Gott ohne Kreatur, bis das letzte Ei gewärmt und ausgebrütet ist.
- Der Stammbaum am Himmel läuft mit zehn Tieren nur mit 37 bis 40 Bildern/s; Beschleunigung ist in Astras Runde 12 bestellt.
- Erzeugte Inseln haben höchstens eine Brücke, nahe dem eigenen Dorf.
- Gassennetz, freie Wege und Bergpfad gibt es nur in neu erzeugten Welten; Treppen auch in alten. Auf der ersten Insel führt eine Landstraße weiter zwischen den Feldern hindurch. Was Spieler von Hand auf einen Weg pflanzen, bleibt dort stehen.
- Bewohner, Karren und Boten nehmen die Brücke, wenn der Umweg vertretbar ist, sonst waten sie weiter durch den Fluss. Wild watet immer. Eine beschädigte Brücke gilt als gesperrt, bis sie geflickt ist.
- Jagdhütte: Gerechnet wurden acht Inseln mit 36 Leuten über zwei Wintertage ohne Eingriff des Spielers. Ohne Hütte schrumpfte der Vorrat um 36 Nahrung am Tag, mit Hütte im Mittel um 1; der schlechteste Einzelfall lag bei 35, der beste bei einem Plus von 30. Über ein ganzes Jahr blieben auf zwei Inseln 239 und 272 Nahrung übrig, ohne Hütte null, und der Hirschbestand hielt sich. Das meiste Fleisch kommt aus Fallen, große Beute ist selten. Holz geht kleinen Dörfern im Spätwinter weiter aus. Die Jäger nehmen die Hirsche einzeln, erlegen aber keine Wölfe auf eigene Faust.
- Volle böse Gesinnung färbt das Bild stark rot. Wege und Häuser sind seit [Runde 3](presentation/astra-3.md) besser zu erkennen, Leute heben sich aus der Ferne weiter schwach ab.
- Titelbild und drei Oberflächentexturen stammen aus einem Bildgenerator, siehe [Lizenzen](../LIZENZEN.md).
- Auf „sehr hoch“ fällt die Bildrate im Dorf auf rund 50.
- Ob Windows und Linux dieselbe Insel errechnen, ist nicht geprüft.
- Serverliste und Suche im lokalen Netz fehlen; beitreten geht nur über die Adresse.

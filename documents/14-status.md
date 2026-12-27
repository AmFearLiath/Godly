# 14 · Stand der Umsetzung

Stand: 27. Dezember 2026, Version 0.1.0, Zweig `entwicklung`. Dieses Kapitel sagt, was wirklich läuft, was geprüft ist und was fehlt. „Geprüft“ heißt: Es gibt einen Test oder eine Messung, siehe [17 – Tests und Leistung](17-tests-performance.md). Ohne Prüfung gibt es keine Bewertung.

**Einordnung:** Die Phasen 1 bis 3 (Analyse, Framework, technischer Nachweis) sind abgeschlossen. Phase 4 (Vertical Slice) ist spielbar, aber nicht abgenommen: Kein Mensch außer dem Entwicklungsprozess hat das Spiel bisher gespielt. Kampagne, Konflikte, weitere Völker und Kreaturenarten fehlen vollständig.

## Technischer Nachweis (Kapitel 08)

| Nachweis | Ergebnis |
|---|---|
| Dorf mit 200 Bewohnern | erfüllt, rund 190 eigenständige Bewohner, 72 bis 78 Bilder/s in 1080p auf „hoch“ |
| Animierte Fellkreatur | erfüllt, prozeduraler Gang, langes Fell, genetisch bestimmtes Aussehen, wächst auf Hausgröße |
| Tausende Pflanzen | erfüllt, jede einzeln greifbar und brennbar |
| Fluss und Wasserfall | erfüllt: Fluss, See, Meer, 36 m hoher Wasserfall mit Gischt |
| Tageszeit und Wetter | erfüllt: Tag, Nacht, Wolken, Regen, Gewitter |
| Hand mit Wurfphysik | erfüllt, Jolt, mehrere Hände zugleich |
| Gebäudezerstörung | erfüllt, Tragwerk je Bauteil, Bewohner reparieren |
| Fließende Gesinnung von Welt und Oberfläche | erfüllt für Himmel, Licht, Pflanzen, Hand, Oberfläche, Gebäudestil |
| Netztest mit zwei Spielern | erfüllt, siehe Kapitel 17 |
| Über 10.000 abstrakte Agenten | erfüllt, 10.000 in 3 bis 11 ms je Simulationsschritt, zehn Schritte je Sekunde |

## Anforderungen

| ID | Stand | Beleg und Lücke |
|---|---|---|
| G-001 | teilweise | Grundgefühl spielbar; nicht von Menschen erprobt |
| G-002 | umgesetzt | Greifen, Tragen, Werfen, Pflanzen, Streicheln, Schlagen; Tests `world`, `shared` |
| G-003 | umgesetzt | Kamera von Bodennähe bis Inselblick; nur mit Maus und Tastatur, kein Gamepad |
| G-004 | teilweise | vier Stufen gemessen; die Bildqualität liegt noch unter dem Zielbild |
| G-005 | teilweise | Sandbox spielbar, Kampagne fehlt |
| G-006 | umgesetzt | autoritativer Server, Tests `netztest`, `repeat`, `shared` |
| G-007 | umgesetzt | eine Kreatur mit Bedürfnissen, Zielen und Begründungen; Test `life` |
| G-008 | teilweise | Vererbung und Mutation geprüft; Zucht nur über Werkzeuge, nicht im Spielablauf |
| G-009 | umgesetzt | Kreatur und Bewohner, Tests `life`, `population` |
| G-010 | umgesetzt | Lob, Strafe, Zusehen, eigene Erfahrung |
| G-011 | umgesetzt | Beruf, Familie, Freundschaft, Erinnerung, Gerüchte, Legenden |
| G-012 | teilweise | Bauen, Vorräte, Tempel, Reparatur; nur ein Dorf, keine Verwaltung |
| G-013 | teilweise | sechs Wunder mit Weltwirkung; Kombinationen fehlen |
| G-014 | umgesetzt | sechs Achsen, Test `divine` |
| G-015 | teilweise | 47 Beraterzeilen, Intro, Situationskomik; mehr Inhalt nötig |
| G-016 | umgesetzt | siehe [16 – SDK](16-sdk.md) |
| G-017, G-041 | umgesetzt | 433 Texte, Deutsch und Englisch vollständig, Test `texts` |
| G-018 | umgesetzt | [LIZENZEN.md](../LIZENZEN.md) |
| G-019 | umgesetzt | Weiterspielen und Laden führen zu exakt derselben Welt, Test `repeat` |
| G-020 | teilweise | Wetter, Feuer, Wachstum, Geländeverformung; keine Jahreszeiten, keine Wildtiere |
| G-021 | offen | |
| G-022 | teilweise | Windows-Server geprüft; Linux-Bibliothek gebaut, aber nie ausgeführt |
| G-023 | teilweise | Berater mit Mimik, Gestik und Untertiteln; keine Sprachausgabe |
| G-024 | offen | |
| G-025 | teilweise | Genom, Gesinnung, Berater; Welt, Wunder, Quests, Kultur fehlen |
| G-026, G-037 bis G-039 | umgesetzt | Bäume, Felsen, Bauteile, Bewohner; Kreaturen lassen sich nicht hochheben |
| G-027 bis G-031 | offen | Optionen |
| G-032 | umgesetzt | 3D-Logo, neu gebaut nach der Vorlage |
| G-033 | umgesetzt | Godot 4.8, GDScript und C++ |
| G-034 bis G-036 | offen | Entscheidungen des Projektgründers |
| G-040 | umgesetzt | |

## Qualitätsbewertung

Schulnoten im Vergleich zum Anspruch aus Kapitel 00, streng gemeint. Ohne Prüfung keine Note.

| Bereich | Note | Begründung |
|---|---|---|
| Framework, Speichern, Netz | 2 | gründlich getestet, noch keine Langzeitprobe über Stunden oder echtes Internet |
| Leistung | 2− | über dem Ziel, aber die ausgewachsene Kreatur formatfüllend lässt auf „hoch“ kaum Reserve (62 Bilder/s) |
| Bewohner | 2− | glaubwürdiger Alltag, Übergänge zwischen Bewegungen springen |
| Kreatur | 3+ | nachvollziehbares Verhalten, einfache Wegsuche, nur eine Art |
| Zerstörung und Hand | 2− | überzeugend, Feinschliff bei schweren Lasten nötig |
| Grafik | 3− | Kreatur, Felsen, Wurzelballen und Häuser nach den Vorlagen überarbeitet; es fehlen Bauten in der Tiefe, Tiere, Stimmung im Licht und Menschen, die der Nähe standhalten, siehe [19](19-art-bible.md) |
| Berater und Intro | 3 | Ausdruck gut, ohne Stimmen fehlt viel Wirkung |
| Oberfläche | 3+ | klar und lesbar, kein Gamepad |
| Ton und Musik | keine | nie bewertet, da nur ohne Ton geprüft |
| Spielspaß, Balance, Einstieg | keine | keine Spieltests mit Menschen |

## Bekannte Schwächen

- Das Heilwunder ist zu unauffällig, Regenstreifen direkt vor der Kamera zu dick, Felder wirken kahl.
- Bewohner wechseln ohne Übergang zwischen Bewegungen. Aus der Nähe sind Gesichter in manchem Licht rot und Hälse schwarz.
- Die ausgewachsene Kreatur weicht Bäumen nur sanft aus und läuft durch dichte Gruppen hindurch; Häuser streift sie selten (0,4 % ihrer Wege).
- Der Rücken der Berater wirkt von hinten kahl.
- Zu Spielbeginn häufen sich Geburtsmeldungen; aus 200 gewünschten Bewohnern werden 186 bis 198.
- Mit 738 sichtbaren Bewohnern sinkt „hoch“ auf 56 Bilder/s.
- Eigene Handlungen wirken im Netz erst nach 0,2 bis 0,3 Sekunden, weil sie auf den nächsten Takt warten.
- Wer im Werkzeugfenster des Gastgebers die Welt ändert, gleicht Mitspieler erst über die Berichtigung an, also bis zu vier Sekunden später.
- Serverliste und Suche im lokalen Netz fehlen; beitreten geht nur über die Adresse.

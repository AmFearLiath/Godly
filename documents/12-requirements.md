# 12 · Anforderungskatalog und Verbindlichkeit

**Statusschema:** MUSS = verbindlicher Produktanspruch; SOLL = geplanter Schwerpunkt; OPTION = erweiterte Idee zur Prüfung; ENTSCHEIDUNG = noch nicht festgelegt. Diese Einordnung priorisiert und löscht keine ursprüngliche Idee.

| ID | Status | Anforderung |
|---|---|---|
| G-001 | MUSS | Eigenständiges 3D-Götterspiel mit spürbarem Black-&-White-2-Spielgefühl |
| G-002 | MUSS | Göttliche Hand als zentrales, präzises Interaktionswerkzeug |
| G-003 | MUSS | Nahtloser Zoom und intuitive, konsistente Steuerung |
| G-004 | MUSS | Beeindruckende AAA-ambitionierte Grafik mit skalierbaren Qualitätsstufen |
| G-005 | MUSS | Solo-Kampagne und freie Sandbox |
| G-006 | MUSS | Multiplayer vom Architekturstart an konzipieren |
| G-007 | MUSS | Eigene intelligente, autonome, erziehbare Hauptkreatur |
| G-008 | MUSS | Genetische Vererbung, Zucht, Mutation und verschiedene Kreaturenpersönlichkeiten |
| G-009 | MUSS | Simulierte Bedürfnisse, Emotionen, Erinnerungen, Entwicklung und Konsequenzen |
| G-010 | MUSS | Kreatur lernt aus Belohnung, Vorführen, Beobachtung und eigener Erfahrung |
| G-011 | MUSS | Lebendige Bewohner mit Persönlichkeit, Beruf, Beziehungen und Erinnerungen |
| G-012 | MUSS | Organischer Siedlungsbau, Wirtschaft, Religion und autonome Verwaltung |
| G-013 | MUSS | Wunder mit tatsächlicher Weltwirkung und nachvollziehbaren Kombinationen |
| G-014 | MUSS | Unterschiedliche göttliche Persönlichkeitsdimensionen statt rein binärer Moral |
| G-015 | MUSS | Humorvoll, mit emergenten Situationen |
| G-016 | MUSS | Framework first; API, SDK, Tools, Dokumentation und Tests synchron entwickeln |
| G-017 | MUSS | 100 % lokalisierbares Spiel und Tools |
| G-018 | MUSS | Eigenständiges geistiges Eigentum und selbst erstellte/korrekt lizenzierte Assets |
| G-019 | MUSS | Persistente Saves einschließlich genetischer und relevanter Gedächtnisdaten |
| G-020 | SOLL | Echte Gelände-/Umweltdynamik, Wetter, Jahreszeiten, Ökosysteme |
| G-021 | SOLL | Kriegsführung, Bündnisse und friedliche Lösungswege |
| G-022 | SOLL | Vollständige Windows-/Linux-Dedicated-Serverlösung |
| G-023 | SOLL | Zwei sprechende situative göttliche Berater |
| G-024 | SOLL | Verschiedene Kulturen, Völker, Architekturen und Kreaturenarten |
| G-025 | SOLL | Ausführliche Editoren für Gehirn, Genom, Welt, Wunder, Quests, Kultur |
| G-026 | SOLL | Umfangreiche physikalische Interaktion, Zerstörung, Wiederaufbau |
| G-027 | OPTION | Direkt in Kreaturenperspektive wechseln |
| G-028 | OPTION | Gemeinsames Pantheon als sicherer Multiplayer-Hub |
| G-029 | OPTION | Kreaturen-Crossbreeding zwischen Spielerkonten nach Zustimmung |
| G-030 | OPTION | Zeit-, Gravitations- und komplexe Transformationswunder |
| G-031 | OPTION | Eigenständige SysCore-Server-App |
| G-032 | MUSS | Offizieller Titel **Oh My Gods!**; konsistente Verwendung in Dokumentation und Spiel; Logo und Markenidentität noch zu gestalten |
| G-033 | MUSS | Initial Godot 4.x mit hybrider GDScript/C++-GDExtension-Architektur; technische Qualitätsnachweise verpflichtend; Enginewechsel nur nach begründeter Neubewertung und Freigabe |
| G-034 | ENTSCHEIDUNG | Anzahl spielbarer Arten/Kreaturen, Vererbungsdetails, Sterblichkeit |
| G-035 | ENTSCHEIDUNG | Kampagnenlänge, Weltgröße, Spielerzahlen, Hardwareziele |
| G-036 | ENTSCHEIDUNG | Konkrete Lore, Pantheonregeln, Multiplayer-Transferpolitik |

## Abnahmekriterien
Für jede MUSS-Anforderung müssen später funktionale Tests, dokumentierte Spielerszenarien, klare Systemgrenzen, UI-Interaktion und messbare Qualitätskriterien feststehen. Eine Konzeptdatei allein erfüllt keine Implementierungsanforderung.

## Änderungsverfahren
Neue Ideen im passenden Kapitel aufnehmen, hier referenzieren und ihren Status kennzeichnen. Verbindlichkeit nur durch bewusste Produktentscheidung ändern; keine stillschweigende Entfernung, Kürzung oder Prioritätsverschiebung.

## Verbindliche Ergänzungen (27.12.2026)
| ID | Status | Anforderung |
|---|---|---|
| G-037 | MUSS | Alle physischen Weltobjekte greifen, bewegen, werfen und zerstören können; keine willkürlich unzerstörbaren Objekte im Solo |
| G-038 | MUSS | Bäume ausreißen, umpflanzen oder zu Ressourcen verarbeiten; Steine bewegen, werfen und verwerten |
| G-039 | MUSS | Physikalische Einschläge beschädigen oder zerstören Gebäude; interaktive Trümmer und konsistente Weltfolgen |
| G-040 | MUSS | Gesamte UI und Weltästhetik dynamisch an gute, böse und gemischte Spielweise anpassen |
| G-041 | MUSS | Immer vollständige Lokalisierbarkeit aller Spiel-, Admin-, Editor-, Plugin- und Entwickleroberflächen sowie dynamischer Texte; keine neuen Funktionen ohne Lokalisierungsintegration |

**Titelentscheidung vom 27.12.2026:** Oh My Gods! ersetzt den Arbeitstitel Godly; die rechtliche Marken- und Domainprüfung bleibt offen.

Diese Anforderungen präzisieren G-002, G-014, G-017, G-020 und G-026. Universelle Zerstörbarkeit und Wurfinteraktion sind verbindlich, nicht bloß SOLL. Multiplayer-Rechte bleiben gültig. Konkrete Implementierung, Leistungsgrenzen und Materialmodelle sind im technischen Prototyp zu validieren.

## Weitere verbindliche Anforderungen
| ID | Status | Anforderung |
|---|---|---|
| G-042 | MUSS | Eigene religiöse und funktionale Gebäude mit Aufgaben und Glaubenswirkung |
| G-043 | MUSS | Struktureller Gebäudeeinsturz mit zerstörten Bauteilen und Trümmern |
| G-044 | MUSS | Definierter Spielstart, Bevölkerungswachstum, Erkundung und Bekehrung |
| G-045 | MUSS | Gute, böse und neutrale Kreaturenaufgaben mit autonomem Lernen |
| G-046 | MUSS | Terraforming zur Erschließung bewohnbarer Gebiete |
| G-047 | MUSS | Eigene hochwertige Effekte, Animationen und Sounds |
| G-048 | MUSS | Prozedurale Welten mit Seed-Eingabe |
| G-049 | MUSS | Konfigurierbare Welt- und Spieleinstellungen |
| G-050 | MUSS | Einzigartige Persönlichkeit jeder Kreatur mit Vorlieben, Ängsten, Eigenheiten und Erinnerungen |
| G-051 | MUSS | Lebenslauf und Generationen: Kindheit bis Alter, Familie, Stammbaum, Lernen von Eltern |
| G-052 | MUSS | Acht ausbaufähige Kreaturengebäude mit Gestalt nach Gesinnung und Kultur |
| G-053 | MUSS | Körperliche und geistige Entwicklung aus Erbgut, Kost, Übung, Erholung und Beziehung |
| G-054 | MUSS | Völker unterscheiden sich in Kultur und Spielweise, nicht nur im Bild |
| G-055 | MUSS | Humor und Geschichten aus dem Zusammenspiel der Systeme, ohne schnelle Wiederholung |
| G-056 | MUSS | Lebende Chroniken der Welt und jeder Kreatur mit Folgen in der Welt |
| G-057 | MUSS | Wettbewerbe und Turniere der Kreaturen, auch ohne Kampfregel und im Mehrspielermodus |
| G-058 | MUSS | Automatische Tests bei jedem Push, Langzeitläufe, Netz mit Verzögerung, Linux |
| G-059 | MUSS | Spielbare Solo-Kampagne |
| G-060 | MUSS | Eigenes Studio mit Editoren für Welten, Bauten, Kreaturen, Völker, Kampagne, Wunder, Begebenheiten, Chronik, Sprachen und Balance, das echte Inhalte lädt, prüft und speichert |
| G-061 | MUSS | Simulationslabor auf der echten Simulation, wiederholbar, mit Auswertung und Vergleich |
| G-062 | MUSS | Zentrale Verwaltung aller Inhalte mit Suche, Verwendung, Fassung und Herkunft |
| G-063 | SOLL | Vorbereitung auf Erweiterungen durch Spieler: Paketformat, Prüfung, Rechte; keine öffentliche Plattform ohne Freigabe |

Details und vorläufige Designvorschläge: [Kapitel 14](14-gameplay-expansion.md), zu G-050 bis G-058 [Kapitel 20](20-living-world.md), zu G-060 bis G-063 [Kapitel 21](21-atelier.md).

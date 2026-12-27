# 10 · Roadmap, Risiken und Qualität

## Phasen
**P0 – Design Foundation:** Vision, Spielpfeiler, Constraints, Architekturentscheidungsprotokolle, Risikoregister, Terminologie, Art-Bible und Namensfindung. Anforderungen in testbare Akzeptanzkriterien zerlegen.

**P1 – Technical Proof:** Godot-Qualitätsnachweis gemäß Architekturkapitel (200 Bewohner, Fellkreatur, Vegetation, Wasser, Wetter, Wurfphysik, Zerstörung, Gesinnung, Multiplayer und 10k+ abstrakte Agenten); fließender Kamera-Zoom, greifbare Hand, realistisches Dorf, erste animierte Kreatur, KI-Entscheidungsdebugger, Performanceprofil auf Zielhardware.

**P2 – Vertical Slice:** Ein kleines Dorf mit autonomem Alltag, eine erziehbare Kreatur mit genetisch unterschiedlichen Exemplaren, Belohnung/Beobachtung, 2–3 Wunder, erster humorvoller Systemmoment, Save/Load, einfache Konfliktsituation, hochwertige Präsentation.

**P3 – Simulation Foundation:** Bürger-/Familien-/Kulturentwicklung, Umwelt, Lebensphasen, stabile Genom-/Stammbäume, dynamische Wunderkombinationen, stabile Produktionsketten, Delegation.

**P4 – Multiplayer Foundation:** Autoritativer Server, Koop, Synchronisation von Hand/Wundern/Kreaturen, Persistenz, Sicherheitsregeln und Linux/Windows-Server.

**P5 – Content Expansion:** Kampagne, unterschiedliche Kulturen/Biome/Arten, Diplomatie und Krieg, Kreatureninteraktion, Berater, Lore, Quests und Szenarien.

**P6 – Advanced Vision:** Pantheon-Hub, komplexere intergenerationelle Zucht, tiefere Zeit-/Gravitationswunder, weitreichende Weltsimulation nach Nachweis von Spaß und Performance.

**P7 – Alpha/Beta/Release:** Lokalisierung, Zugänglichkeit, Balancing, QA, Lasttests, Dokumentationsaudit, Installation, Crash-Recovery.

## Qualitätsschranken
- Hand muss präzise, intuitiv und spaßig sein.
- Kreaturenhandlungen müssen testbar, beobachtbar, teilweise überraschend, aber nicht willkürlich sein.
- Bürger müssen Alltag ohne dauernden Spielerbefehl überstehen.
- Saves reproduzieren Genom, Erinnerungen, Beziehungen und Weltzustand.
- Multiplayer zeigt keine unberechtigte Zustandsänderung und keinen dauerhaften Desync.
- Grafikqualität und Performance werden auf konkreter Hardware gemessen, nicht behauptet.
- Alle Spielertexte lokalisierbar und wichtige Funktionen ohne Mausgeste erreichbar.
- Kein mechanischer Meilenstein ohne aktualisierte Tests, SDK und Dokumentation.

## Hauptrisiken
AAA-Assetmenge; hochdetaillierte Welt plus Tausende Bürger; große vernetzte Physik; kreative Freiheit plus missverständliches Hand-Input; langfristiges biologisches Agentenverhalten; Netzwerk-Reproduzierbarkeit; Inhaltsmenge für Story/Kulturen; Performance auf 6GB VRAM. Gegenmittel: kleine Vertical Slice, iterative Benchmarks, Simulation-LOD, deterministische Tests, modulare Priorisierung.

## Priorisierung
Kernspielgefühl (Hand, Dorf, Kreatur) vor Pantheon und großen Spezialwundern. Ambition beibehalten, aber über nachweisbar funktionierende Schritte liefern.

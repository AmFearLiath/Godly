# OH MY GODS!

> **Offizieller Spieltitel:** Oh My Gods! · **Repository:** AmFearLiath/OhMyGods · **Projektstatus:** spielbarer Entwicklungsstand 0.1.0 (Zweig `entwicklung`), siehe [Stand der Umsetzung](documents/14-status.md). **Godly** war der frühere Arbeitstitel.

Ein eigenständiges, humorvolles, visuell herausragendes 3D-Götterspiel im Geist von **Black & White 2**, kombiniert mit tiefgreifender genetischer Lebenssimulation, Lernverhalten und Kreaturenzucht, inspiriert von **Creatures 2**.

## Name & Identität

**Oh My Gods!** ist der vom Projektgründer am 27. Dezember 2026 gewählte Spieltitel. Der Name steht für göttliche Freiheit, völlig unberechenbare Kreaturen und humorvolles Chaos in einer lebendigen Welt. Ein möglicher Claim: **„Unlimited power. Questionable decisions.“** (vorläufig und nicht beschlossen). Die Verfügbarkeit des Titels für kommerzielle Nutzung, Marken und Domains wurde noch nicht rechtlich geprüft.

## Vision

Der Spieler ist ein junger Gott mit einer göttlichen Hand, einer anfangs unerfahrenen Kreatur, wenigen Gläubigen und einer lebendigen Welt. Er kann Menschen direkt beeinflussen, Wunder wirken, Städte gründen, Kriege führen, eigene Kreaturen erziehen, züchten und weiterentwickeln. Individuelle Geschichten entstehen aus dem Zusammenspiel von Biologie, KI, Bevölkerung, Physik und Spielerentscheidungen. Die Welt soll auch ohne Spielerbefehle glaubwürdig leben.

**Drei gleichberechtigte Säulen:** God Simulation · Artificial Life · Living Civilization. Keine darf zum bloßen Minispiel degradiert werden.

## Zentrale Produktversprechen

- Die unmittelbar greifbare, intuitive Spielbarkeit und die göttliche Hand sind das Herzstück. Kein Menü-dominiertes Strategiespiel.
- Ein lebendiges, charaktervolles Wesen als emotionaler Spielpartner, mit Genom, Körper, Bedürfnissen, Erfahrung, Lernen und Weitergabe von Eigenschaften.
- Eine autonome, nachvollziehbare Bevölkerung, die Erinnerungen, Beziehungen, Kultur und Geschichten entwickelt.
- Erstklassige realistische Fantasygrafik, hochwertige Animationen, eindrucksvolle Effekte und dennoch skalierbare Grafik.
- Humor vor allem durch glaubwürdige, emergente Situationen, mit situativen Beraterdialogen.
- Solo und Multiplayer von Anfang an konzeptionell und technisch vorgesehen.
- Modularität, Framework-first, vollständige Lokalisierbarkeit, leistungsfähige Editoren und eigene Dedicated Server.

## Spielen und Entwickeln

Nötig ist Godot 4.8. Die nativen Bibliotheken für Windows und Linux liegen bei.

- **Spielen:** `spielen.cmd`. Liegt Godot woanders, vorher `set GODOT=<Pfad>` setzen.
- **Eigener Server:** `server.cmd port=27420 pass=geheim`
- **Bedienung:** Linke Maustaste greift und wirft, auf freiem Boden zieht sie die Welt. Rechte Maustaste dreht, das Mausrad zoomt. Tasten 1 bis 6 wählen Wunder, der Hammer öffnet die Bauleiste, „Land“ die Landformung, U baut Zerstörtes wieder auf, Leertaste hält an, F läuft schneller, F10 öffnet die Entwicklerwerkzeuge.
- **Prüfen:** `sh tools/pruefen.sh`, `sh tools/test.sh`, `sh tools/netztest.sh`

## Dokumentation

| Dokument | Inhalt |
|---|---|
| [00 – Produktvision](documents/00-vision.md) | Identität, Erfahrung, Prinzipien, Zielgruppen, Inspirationsgrenzen |
| [01 – Gameplay & Steuerung](documents/01-gameplay.md) | Göttliche Hand, Spielschleifen, Kamera, Interaktionen |
| [02 – Kreaturen & Genetik](documents/02-creatures.md) | Organismus, Gehirn, Erziehung, Zucht, Mutationen |
| [03 – Bevölkerung & Zivilisation](documents/03-civilization.md) | Bürger, Gesellschaft, Wirtschaft, Stadtbau, Religion |
| [04 – Welt & Wunder](documents/04-world-miracles.md) | Ökosystem, Terrain, Wetter, Zauber, Physik |
| [05 – Konflikte & Fortschritt](documents/05-progression-conflict.md) | Kampagne, Forschung, Kriege, Moral, Diplomatie |
| [06 – Multiplayer](documents/06-multiplayer.md) | Server, Koop, PvP, Pantheon, Kreaturenzucht |
| [07 – Präsentation](documents/07-presentation.md) | Grafik, Audio, Humor, Berater, UX, Accessibility |
| [08 – Architektur](documents/08-architecture.md) | Framework, Systeme, Server, Daten, Performance |
| [09 – Developer Tools](documents/09-tooling.md) | Editoren, SDK, API, Lokalisierung, Dokumentation |
| [10 – Roadmap & Qualität](documents/10-roadmap.md) | Meilensteine, Tests, Risiken, Abnahmekriterien |
| [11 – Namensfindung](documents/11-naming.md) | Arbeitstitel und Namensideen |
| [12 – Anforderungskatalog](documents/12-requirements.md) | Priorität und Verbindlichkeit aller Anforderungen |
| [13 – KI & Ethik](documents/13-ai-ethics.md) | Nachvollziehbare KI, Persistenz, Datenschutz, Spielerschutz |
| [14 – Erweiterte Spielmechanik](documents/14-gameplay-expansion.md) | Stätten, Zerstörung, Fortschritt, Kreaturenaufgaben, Seed-Welten |
| [14 – Stand der Umsetzung](documents/14-status.md) | Was läuft, was fehlt, Bewertung, bekannte Schwächen |
| [15 – Entscheidungen](documents/15-decisions.md) | Architekturentscheidungen und Widersprüche |
| [16 – SDK](documents/16-sdk.md) | Module schreiben, Schnittstellen, Werkzeuge, eigener Server |
| [17 – Tests & Leistung](documents/17-tests-performance.md) | Testreihen und Messwerte |
| [18 – Entwicklungsplan](documents/18-plan.md) | Nächste Aufgaben, offene Entscheidungen, Risiken |
| [19 – Gestaltungsregeln](documents/19-art-bible.md) | Zielbild und Abstand dazu |
| [20 – Kreaturen, Völker und Chroniken](documents/20-living-world.md) | Bestand und Plan der großen Erweiterung |
| [21 – Der achte Tag](documents/21-atelier.md) | Studio, Simulationslabor, Editoren, Bauweise und Phasen |
| [Zusammenarbeit am Studio](documents/atelier/README.md) | Zuständigkeiten, Verträge, Geminis Auftrag, Tafel, Übergabe |
| [Präsentation](documents/presentation/README.md) | Titel, Intro, Menü, Dorf und Bewohner: Gestaltung, Werkstatt, Bilder |
| [Lizenzen](LIZENZEN.md) | Herkunft aller fremden Bestandteile |

## Arbeitsregeln

1. **Framework first:** Vor einer neuen Spielmechanik zuerst nötige Framework-Funktionalität, API, SDK, Dokumentation und Tests entwickeln bzw. aktualisieren.
2. **Kein bloßes Vorzeigen:** UI, Mechaniken und Editoren müssen real und vollständig funktionieren; Demos oder Platzhalter sind als solche zu kennzeichnen.
3. **Zentrale, kontinuierlich gepflegte Dokumentation:** Entscheidungen, Anforderungen und Implementierungen dokumentieren; keine stillschweigenden Kürzungen.
4. **Multilingual von Anfang an:** Alle sichtbaren Texte und Dialoge werden über übersetzbare Ressourcen verwaltet.
5. **Editoren und Admin-/Developer-Oberflächen** werden parallel zu den Systemen gepflegt; bei Überladung Layout neu gestalten statt zusätzliche Bedienelemente anzuhäufen.
6. **Entscheidungen transparent:** Verbindliche Produktziele von optionalen Ideen, technischen Kandidaten und offenen Fragen unterscheiden.
7. **Eigenständige IP:** Inspirationsquellen sind funktionale Referenzen, keine Erlaubnis zur Übernahme geschützter Inhalte, Figuren, Grafiken, Musik oder konkreter Implementierungen.

**Stand:** 27. Dezember 2026. **Umfang:** Die Kapitel 00 bis 13 beschreiben das Ziel, nicht den Stand. Was umgesetzt und geprüft ist, steht in Kapitel 14.

## Verbindliche Ergänzung – 27.12.2026
Die gesamte Anwendung einschließlich aller Tools ist immer multilingual. Die göttliche Hand kann grundsätzlich sämtliche physischen Weltobjekte greifen, bewegen, werfen und zerstören; Bäume können ausgerissen, umgepflanzt oder zu Material verarbeitet werden, Steine bewegt oder verwertet werden. Einschläge können Gebäude beschädigen und zerstören. Die gesamte UI und Welt verändern ihr Aussehen dynamisch entsprechend der guten, bösen oder gemischten Spielweise. Details in den Gameplay-, Welt-, Präsentations- und Anforderungskapiteln.

## Engine-Entscheidung
Godot 4.x ist die gewählte initiale Engine. Typisiertes GDScript und C++/GDExtension bilden die hybride Grundlage; Forward+ und Jolt sind bevorzugte Kandidaten. Unreal bleibt ausschließlich eine Rückfalloption bei nachgewiesenen, nicht sinnvoll lösbaren technischen Grenzen. Der AAA-Anspruch bleibt unverändert.

## Erweiterte Gameplay-Spezifikation
[14 – Göttliche Stätten, Zerstörung, Fortschritt, Kreaturenaufgaben und Seed-Welten](documents/14-gameplay-expansion.md)

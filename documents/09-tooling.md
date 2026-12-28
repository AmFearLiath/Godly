# 09 · Developer Tools, Editoren, SDK und Administration

Dieses Kapitel beschreibt das Ziel. Wie es gebaut wird, steht in [Kapitel 21](21-atelier.md): das Studio „Der achte Tag“ und das Labor „Die Glaskugel“.

## Verpflichtender Entwicklungsstandard
Framework first. Jede neue Fähigkeit erweitert nötigenfalls zuerst Core/Contracts, SDK, Doku, Editor und Tests. Tooling ist Teil des Produkts, kein nachträglicher Luxus. Änderungen an Datenformaten haben Migration und Validierung. Admin-/Editoroberflächen immer aufgeräumt, intuitiv und nach wachsendem Umfang reorganisieren.

## Editorlandschaft
- **Welteditor:** Höhen, Biome, Wasser, Wege, Vegetation, Spawn und Klimazonen.
- **Siedlungs-/Gebäudeeditor:** Gebäude, Bauphasen, Architektursets, Straßen, Distrikte, Monumente, Schäden.
- **Kreatureneditor:** Artenmorphologie, Materialien, Skelette, Animationen, Wachstum, Sprache/Laute.
- **Genomeditor:** Gene, Vererbungsregeln, Mutationsräume, Verteilung, Zuchtstammbaum.
- **Gehirn-/Verhaltenseditor:** Bedürfnisse, Sensorik, Utility-Gewichte, Lernregeln, Erinnerung, Debug-Visualisierung.
- **Wundereditor:** Wirkungskomponenten, Reichweite, Kosten, Kombinationsregeln, Effekte und Sicherheitslimits.
- **Quest-/Kampagneneditor:** Aufgaben, Trigger, Verzweigungen, Belohnungen, Tutorials.
- **Event-/Humoreditor:** Weltgeschichten, kulturelle Reaktionen, situative Kommentare, Dialogvariationen.
- **KI-Gott-/Diplomatieeditor:** Glaubensmodelle, Strategien, Fraktionen, Beziehungen.
- **Multiplayer-/Servermanager:** Rechte, Welten, Rollen, PvP, Backup, Moderation, Konfiguration.
- **Lokalisierungs-/Audiomanager:** Sprachdateien, Validierung, Sprecherzuordnung, Untertitel.
- **Profiler/Simulation Lab:** GPU/CPU, Framezeit, Agentenanzahl, Fernsimulation, Seed, Netzwerk, Replay.

## SDK/API
Versionierte, dokumentierte Programmierschnittstellen und Events; eigenständige Module können optional andere Mods erweitern. Explizite Pflicht-/Optionalabhängigkeiten, Capability Registry, Versionierung, Aktivierung/Deaktivierung, Sicherheitsrechte. Beispielprojekte, Entwicklerhandbuch und Testtools. Bestehende Basisfunktionen nicht in Plugins duplizieren.

## Content-Pipeline
Blender-Import, Materialprofile, LOD, Morph Targets, Animation/Retargeting, Revisionskontrolle für große Assets, Assetmetadaten und Validierung. Testassets als temporär markieren; keine unbeabsichtigte Übernahme fremder IP.

## Dokumentationspflicht
Für jede Funktion: Ziel, Anwendungsfälle, öffentliche Contracts, Datenformat, UI-Verhalten, Fehlerfälle, Sicherheitsfragen, Performance, Tests, Änderungsverlauf. Alle Kommentare/Methoden/Bausteine bei Refactoring erhalten oder begründet ersetzen.

## Lokalisierung als verpflichtendes Definition-of-Done-Kriterium
Immer alles multilingual: Spiel, UI, Adminbereich, sämtliche Developer-Tools, Editoren, SDK-Beispiele mit sichtbaren Texten, Plugins und dynamische Inhalte. Zentraler Lokalisierungsdienst, externe einfach übersetzbare Sprachressourcen, stabile Schlüssel, automatisierte Prüfung fehlender Schlüssel und Sprachwechseltests. Keine neue Funktion ohne vollständige Lokalisierungsintegration.

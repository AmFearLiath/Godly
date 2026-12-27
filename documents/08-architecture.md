# 08 · Architektur und technische Ausrichtung

## Status Engine
**Godot 4.x ist die gewählte initiale Engine (Entscheidung des Projektgründers).** Unreal Engine bleibt ausschließlich eine Rückfalloption bei nachgewiesenen, nicht sinnvoll lösbaren Grenzen. Godot MIT-Lizenz ohne Engine-Umsatzbeteiligung ist ein Entscheidungsgrund; Drittanbieter-Lizenzen separat prüfen. Typisiertes GDScript für Gameplay, UI und Editoren; C++/GDExtension für performancekritische Simulation, Genetik, KI und Zerstörung nach Profiling. Forward+, Jolt Physics, Blender, Terrain3D als zu prüfender Kandidat, MultiMesh/Instancing, LOD/Streaming, eigene Wasser- und Fellshader (Hair Cards/Shell Fur), strukturelle Zerstörung und datenorientierte Bevölkerungssimulation. Native Erweiterungen modular und plattformübergreifend bauen. Technischer Qualitätsnachweis: realistisches Dorf mit 200 Bewohnern, hochwertige animierte Fellkreatur, Tausende Pflanzen/Bäume, Fluss/Wasserfall, Tageszeiten/Wetter, Hand mit Wurfphysik, Gebäudezerstörung, fließende Gesinnungstransformation von Welt/UI, Zwei-Spieler-Netzwerktest sowie Benchmark mit 10k+ abstrakten Simulationsagenten. Vorläufige Ziele auf RTX 3060 Laptop (6 GB VRAM, 32 GB RAM): 1080p optimiert 60 FPS, hoch mindestens 30 FPS; leistungsstarker Gaming-PC 1440p Ultra 60 FPS. Zielwerte sind nicht gemessen; konkrete Hardwareprofile und Framezeiten dokumentieren. Keine Absenkung des AAA-Anspruchs ohne Freigabe.

## Framework first – harte Regel
Jede Mechanik zuerst als Frameworkfähigkeit konzipieren, danach API, SDK, Editor-/Adminwerkzeuge, Dokumentation und Tests anpassen, erst dann im Gameplay verwenden. Module dürfen keine undokumentierten direkten Fremdmodul-Interna aufrufen. Versionierte Contracts, Dependency-Grenzen, Eventbus und austauschbare Implementierungen.

## Schichten
1. **Core:** Zeit, World ID, Entitäten, Events, Konfiguration, Speicherstände, Fehlerprotokoll, Berechtigungen.
2. **World:** Terrain, Wetter, Biome, Ökologie, Nav/Pathfinding, Physik-/Effektschnittstellen.
3. **Artificial Life:** Genom, Physiologie, Bedürfnisse, Lernmodelle, Gedächtnis, Entscheidungslogik, Animation.
4. **Civilization:** Bürger, Haushalte, Bedürfnisse, Siedlungen, Wirtschaft, Religion, Diplomatie, Kriegsführung.
5. **God Gameplay:** Hand, Gesten, Wunder, Glauben, moralische Dimensionen, Quest- und Progressionssystem.
6. **Network:** Replikation, Sessions, Dedicated Server, Migration, Anti-Cheat, Moderation.
7. **Presentation:** Grafik, Audio, UI, Kamera, Accessibility, Lokalisierung.
8. **Tools:** Runtime Inspector, Editorplattform, Profiler, Generatoren, Content Validation, SDK.

## Kommunikation und Daten
Typisierte Events mit dokumentiertem Schema; keine ungeprüfte zyklische Abhängigkeit. Entitäten haben stabile IDs. Saves enthalten versionierte Schemata, PRNG-Seeds, Genotyp/Phänotyp, Gedächtnisstände, relevante Welt-/Bevölkerungszustände. Multiplayer Server ist Quelle der Wahrheit für konfliktträchtige Daten. Rollback/Autosave und Vorwärtsmigration testen.

## KI-Engineering
Lernmodell als sauber testbare Komponente. Getrennte „Wahrnehmung“, „Weltmodell“, „Bedürfnisse“, „Absichten“, „Entscheidung“, „Aktion“, „Konsequenz“ und „Lernen“. Ein Debugger kann Ursache einer Handlung darstellen. Keine Pflicht für externe LLM-APIs; offlinefähige Kernerfahrung erhalten. Test mit reproduzierbaren Simulationen, Seeds, Regressionen und langlaufenden Agententests.

## Skalierung
Simulations-LOD: aktive Detailagenten nahe Kamera / relevanten Ereignissen, abstrahierte Fernagenten und Fernbezirke. Separate Budgets für Rendering, Physik, KI, Audio, Netzwerk und Save-Operationen. Async-Prozesse ohne Rennbedingungen; große Welten streamen. Zielhardware und Mindesthardware erst nach Prototyp definieren; Testgerät: RTX 3060 Laptop mit 6 GB VRAM und 32 GB RAM. Hochqualitätsmodus darf wesentlich stärkere GPU benötigen, aber skalierbare Modi sind Pflicht.

## Qualität & Sicherheit
Unit-, Integrations-, Last-, deterministische Replays-, Save-/Migration-, Netzwerk- und UX-Tests. CI für Build/Lint/Test/Content Validation. Security für Server-RPC, Genomimport, Modding und Remote-Content. Strukturierte Logs, Diagnostics, opt-in Telemetrie statt Zwang.

## IP
Eigenständige Assets, Lore, UI, Audio und Quellcode, keine Übernahme aus Black & White oder Creatures. Lizenz-/Copyright-Header und später eine projektbezogene LICENSE.md erst nach ausdrücklicher Lizenzentscheidung finalisieren; proprietäre Standardannahme nicht versehentlich als Open Source bezeichnen.

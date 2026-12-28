# 21 · Der achte Tag: Studio und Simulationslabor

Am siebten Tag ruhte Gott. Am achten merkte er, was er alles nachbessern muss. So heißt unser Studio.

| Im Auftrag | Bei uns | Englisch | Technisch |
|---|---|---|---|
| Worldsmith Studio | **Der achte Tag** | The Eighth Day | Ordner `game/atelier`, Startparameter `atelier`, Textschlüssel `atelier.…` |
| Creature & World Lab | **Die Glaskugel** | The Crystal Ball | Modul `atelier_lab`, Textschlüssel `atelier_lab.…` |

Untertitel der Glaskugel: „Sie rät nicht, sie rechnet.“ Die Namen stehen nur in den Sprachdateien, Ordner und Bezeichner bleiben neutral. Ein anderer Name kostet deshalb zwei Zeilen. Marken und Domains sind nicht geprüft, das ist vor einer Veröffentlichung nötig.

**Stand 28. Dezember 2026:** Der Anschluss im Framework steht und ist getestet. Editoren und Labor gibt es noch nicht, sie entstehen nach [Geminis Auftrag](atelier/auftrag-gemini.md).

## Wozu

- Inhalte entstehen, ohne JSON von Hand zu schreiben, und sind sofort im Spiel.
- Fehler fallen beim Speichern auf, nicht beim Spielen.
- Balance beruht auf Messungen an der echten Simulation.
- Claude und Astra werden entlastet: Claude bei Prüfung und Balance, Astra beim Einordnen und Ansehen ihrer Modelle.
- Später können Spieler einzelne Werkzeuge bekommen. Eine öffentliche Plattform oder ein Marktplatz entsteht erst nach ausdrücklicher Freigabe des Projektgründers.

## Drei im Team

| | Verantwortet |
|---|---|
| **Claude** | Technische Gesamtleitung, Architektur, Framework und SDK, Spielmechanik, Simulation, Netz, Spielstände, Prüfung und Übernahme aller Beiträge |
| **Astra** | Gestaltung und Spielgefühl: Modelle, Materialien, Bewegung, Shader, Effekte, Klang, Oberfläche des Spiels, Inszenierung |
| **Gemini** | Studio und Labor: Editoren, Inhaltsverwaltung, Prüfregeln, Auswertung, Vorbereitung für Erweiterungen |

Kreative Entscheidungen trifft der Projektgründer. Wem welche Dateien gehören und wie übergeben wird, regelt [atelier/README.md](atelier/README.md).

## Bauweise

**Eine Engine, eine Simulation.** Das Studio liegt im selben Godot-Projekt und besteht aus gewöhnlichen Modulen in `game/atelier/<name>/`. Der Kern lädt diesen Ordner nur mit dem Startparameter `atelier`. Im Spiel und auf dem Server kostet es nichts.

```
Start: res://atelier/bench/bench.tscn -- atelier without=hud,shell,book,alerts,advisors,hand,quests,campaign
        │
        ├─ Kern Omg und alle Spielmodule      unverändert, dieselbe Simulation
        ├─ Omg.content                        eine Quelle für alle Inhalte (Vertrag V-02)
        └─ game/atelier/
             bench/        Fenster, Navigation, Rückgängig, Suche, Prüfliste
             parts/        gemeinsame Bausteine: Liste, Formular, Vorschau, Textfeld je Sprache
             words/        Sprachen            library/   Bibliothek aller Inhalte
             worlds/ works/ creatures/ folks/  Editoren der Phase 2
             campaign/ miracles/ events/ chronicle/   Phase 3
             lab/          Die Glaskugel       balance/   Balance
             tests/        Testreihen
```

Verworfen wurden:

- **Eigenes Godot-Projekt:** Es müsste Module, Modelle und native Bibliothek doppelt führen und liefe auseinander.
- **Erweiterung des Godot-Editors:** Sie hängt am Editor und lässt sich Spielern nie geben.
- **Ausbau des Entwicklerfensters (F10):** Es ist für schnelle Eingriffe im laufenden Spiel da und bleibt das. Was das Studio besser kann, wandert später dorthin.

**Echte Vorschau.** Am 28.12.2026 ausprobiert: Ein `SubViewport` teilt sich mit dem Hauptfenster die Welt (`view.world_3d = get_tree().root.find_world_3d()`), das Hauptfenster zeichnet selbst nichts Räumliches (`root.disable_3d = true`). Die ganze Insel samt Bewohnern läuft so im Teilfenster, gemessen mit rund 155 Bildern je Sekunde bei kleiner Fläche und 80 Bewohnern. Die Welt braucht dabei `"fog": false`, sonst liegt die verdeckte Karte über allem.

**Entwürfe statt Dateien.** Eine Änderung landet zuerst als Entwurf in `Omg.content`. Die Spielmodule lesen dort und zeigen sie sofort, die Datei bleibt unberührt. Erst „Speichern“ prüft, sichert die alte Fassung und schreibt. So gibt es Vorschau, Rückgängig und Vergleich, ohne dass ein Editor eigene Sonderwege braucht.

**Das Labor rechnet nebenan.** Der Kern kennt genau eine laufende Welt. Versuche laufen deshalb in eigenen Prozessen ohne Bild, höchstens vier zugleich, jeder mit eigenem Datenordner. Beschleunigt wird nur, indem dieselben Takte schneller aufeinanderfolgen; die Schrittweite von 0,1 s ändert sich nie.

Gemessen auf dem Entwicklungsrechner, während andere Tests liefen, ein Prozess, erzeugte Insel:

| Bewohner | Takte je Sekunde | ein Spieltag | ein Jahr (8 Tage) | hundert Jahre |
|---|---|---|---|---|
| 80 | 719 | 6,7 s | 53 s | 1,5 Std. |
| 200 | 602 | 8 s | 64 s | 1,8 Std. |
| 400 | 402 | 12 s | 96 s | 2,7 Std. |

Jahrzehnte sind also in Minuten da, Jahrhunderte brauchen eine Nacht. Lässt ein Versuch Module weg, um schneller zu sein, steht das im Ergebnis und groß in der Auswertung.

## Was es schon gibt und was fehlt

| Editor | Vorhanden, wird benutzt | Es fehlt | Gesperrt durch Code |
|---|---|---|---|
| **Welten** | Generator (`OmgWorldgen`, Fassung 3), 38 Einstellungen, 4 Voreinstellungen, Vorschau im Hintergrund, Code `OMG1-…`, Seite „Neue Welt“ | Orte setzen, Dörfer, Wege, Ereignisorte, Erreichbarkeit prüfen, eigene Karten speichern | nur Karte `genesis` oder erzeugt; Dorfausstattung steht in `worlds.gd _towns()` |
| **Bauten** | 47 Stätten in `works.json`, 8 mit Stufen, Tragwerk, Schaden, Brand, Vorschaubilder (`plans/thumbs.gd`) | Teile sichtbar setzen, Stufen und Gesinnungen vergleichen, Schaden proben | Grundrisse je `form` und Baustile (`STYLES`) im Code; Wirkungen `does` brauchen eine Funktion |
| **Kreaturen** | 37 Gene auf 8 Chromosomen, 2 Arten, 59 Handlungen, Wesen, Körper, Genomeditor im Entwicklerfenster | Arten vergleichen, Vererbung durchrechnen, Lernen beobachten | Werte für Wesen, Körper, Kost und Lernen sind Konstanten; Art-Abfragen in `choice.gd`, `brood.gd`, `morsel.gd`, `regalia.gd`, `life.gd` |
| **Völker** | `folks.json` mit Baustil, Namen, Vorlieben, Eigenheit; 2 Völker | Berufe, Speisen, Bräuche, Aberglaube, Musik als Daten | drittes Volk an mehreren Stellen gesperrt, höchstens 64 Familiennamen je Volk |
| **Kampagne, Aufgaben** | 6 Kapitel, 16 Aufgaben, Prolog als Kamerafahrt, Tests auf Erreichbarkeit | Ablauf als Graph, Lösbarkeit durchspielen, Zwischenszenen | Startwirkungen, Ziele und Bedingungen als `match` in `quests.gd` |
| **Wunder** | Wunderwerkstatt, 16 Bausteine, 7 Verbindungen, Code `OMGW1-…` | Vorschau in echter Welt, Vergleich von Preis und Wirkung | nichts, Bausteine sind anmeldbar |
| **Begebenheiten** | 12 Begebenheiten, 7 Fundarten, 75 Ereignisse mit Schema | Schritte als Graph, Häufigkeit messen | Wirkungen und Bedingungen in `tales.gd` |
| **Chronik** | 33 Ereignisarten, Sagen, Denkmäler, Feste | Vom Ereignis zur Legende verfolgen, Übertreibung vorspielen | Grenzwerte als Konstanten |
| **Sprachen** | 2550 Texte je Sprache, Platzhalter, Mehrzahl, Prüfung im Test | Bearbeiten, Suchen, Längen, Export, neue Sprachen | nichts |
| **Balance** | 19 Weltregeln, Werte in `ascent`, `faith`, `deeds`, `land`, `plans` | Gruppen, Vergleich mit Messungen, Rücknahme | viele Werte sind Konstanten im Code |
| **Glaskugel** | `Omg.sim_step()` ohne Bild, fester Startwert, `sim_cost` je Modul, Prüfsummen | alles andere | keine einheitlichen Messwerte der Module |
| **Bibliothek** | 190 MB Modelle, Bilder, Klänge; Herkunft als Tabelle in `LIZENZEN.md` | Suche, Verwendung, Herkunft je Datei, Ungenutztes finden | rund 35 Ladestellen lesen ihre Dateien einzeln |

**Der wichtigste Befund** ist die letzte Zeile. Ohne gemeinsame Inhaltsschicht müsste jeder Editor seinen eigenen Weg gehen. Sie kommt deshalb zuerst.

## Editoren

Jeder Editor kann vier Dinge, sonst gilt er nicht als fertig: echte Inhalte **laden**, **bearbeiten**, **prüfen** und **speichern**, sodass das Spiel sie ohne weiteren Handgriff benutzt.

### Welten
Erzeugt und verändert Inseln über den vorhandenen Generator. Gelände, Wasser, Wald, Vorkommen, Lebensräume, Startpunkte, Dörfer, Rivalen, besondere Orte, Straßen, Ereignisgebiete, Nebel und Regeln. Prüft Erreichbarkeit mit `people.route`. Gespeichert wird entweder ein Rezept (Startwert, Fassung, Einstellungen, Änderungen) oder eine feste Karte wie `genesis`. **Rezepte sind der Normalfall:** wenige Kilobyte statt vieler Megabyte, und alte Fassungen bleiben nachbaubar.

### Bauten
Beschreibung, Bauteile, Grundriss, Kosten, Bedarf, Personal, Wirkung, Stufen, Fassungen je Volk und Gesinnung. Die Vorschau baut mit `structures.raise`, beschädigt mit `strike`, brennt mit `ignite` und lässt die Bewohner reparieren. Ansicht als Tafel: Stufe × Gesinnung × Schaden. Die acht Kreaturengebäude werden vollständig unterstützt (`works/stages.json`).

### Kreaturen
Art, Körper, Fell, Wachstum, Kraft und Fett, Bedürfnisse, Gene, Chromosomen, Dominanz, Mutation, Vererbung, Wesen, Ängste, Lernen, Beziehungen, Lebensphasen. Ein Wurfrechner zeigt, was aus zwei Eltern werden kann, gerechnet mit `OmgGenome`, nicht nachgebaut.

### Völker
Namen, Kleidung, Baustile je Gesinnung, Berufe, Speisen, Bräuche, Feste, Aberglaube, Musik, Verhältnis zu Natur und Kreaturen, Reaktion auf Wunder, Eigenheiten zum Schmunzeln.

### Kampagne und Aufgaben
Kapitel als Karte, Aufgaben als Graph mit Bedingungen, Entscheidungen, guten, neutralen und bösen Wegen, Belohnungen, Beratern, Kamerafahrten, Klang und Ausgang. Die bestehenden sechs Kapitel müssen sich verlustfrei laden und speichern lassen. Findet unlösbare Aufgaben, fehlende Voraussetzungen, unerreichbare Zustände und fehlende Texte, zuerst durch Lesen, dann durch Durchspielen in der Glaskugel.

### Wunder
Die vorhandene Werkstatt (`miracles/forge.gd`, `blocks.gd`) in groß, mit Vorschau in einer echten Welt. Es entsteht kein zweites Wundersystem.

### Begebenheiten
Geschichten, Funde und Weltereignisse mit Bedingungen, Wahrscheinlichkeit, Sperrfristen, Entscheidungen und Folgen. Zeigt, wie oft etwas in hundert Tagen wirklich vorkommt.

### Chronik
Ereignisarten, Gewicht, Sagen, Stufen der Übertreibung, Denkmäler, Feste, Lebensläufe, Bilder. Eine Zeitleiste verfolgt eine Geschichte vom Ereignis bis zur Legende.

### Sprachen
Suchen, vergleichen, übersetzen, Lücken, kaputte Platzhalter, ungenutzte Schlüssel, Länge im echten Bauteil, Mehrzahl, Austausch als CSV, neue Sprachen. **Vorgezogen in Phase 1**, weil jeder andere Editor Texte anlegt und prüft.

### Balance
Alle Spielwerte in Gruppen, daneben die gemessene Wirkung aus der Glaskugel. Jede Änderung ist benannt, begründet und rücknehmbar.

## Die Glaskugel

| Bereich | Versuche |
|---|---|
| Kreaturen | ein Tier oder viele, Wesen, Erziehung, Kost, Training, Lernen, Freundschaft, Vererbung, Mutation, Generationen, Stammbäume |
| Welt | Jahre und Jahrhunderte, Bevölkerung, Vorräte, Handel, Wanderung, Jahreszeiten, Wild, Kultur, Götterstreit, Gesinnung, Sagen |
| Auswertung | Diagramme, Zeitleisten, Vergleich zweier Versuche, Auffälligkeiten, Engpässe, Stillstand, Rückschritte zwischen zwei Ständen, Tempo, Bericht zum Weitergeben |

Jeder Versuch nennt Startwert, Einstellungen, Stand des Repositorys, Prüfsumme der Inhalte und Fassung des Generators. Wer dieselben Angaben startet, bekommt dasselbe Ergebnis. Der Test `start` in `game/atelier/tests` wacht darüber.

## Bibliothek der Inhalte

Findet, zeigt und verknüpft Modelle, Materialien, Bilder, Bewegungen, Shader, Klänge, Bauten, Kreaturen, Völker, Welten, Kapitel, Wunder, Begebenheiten und Sprachdateien: Suche, Vorschau, Verwendung, Fassung, Herkunft und Lizenz, Fehlendes und Ungenutztes.

**Das Studio löscht nichts von selbst** und schreibt nur, was jemand ausdrücklich speichert. „Ungenutzt“ ist ein Hinweis, keine Aufforderung: Viele Namen setzt der Code zur Laufzeit zusammen, etwa `<teil>_light`.

## Vorbereitung auf Erweiterungen

Fremde Pakete enthalten **nur Daten**: JSON, PNG, WebP, JPG, OGG, WAV, GLB. Skripte, Shader und Godot-Dateien (`.gd`, `.tscn`, `.tres`, `.res`) werden abgewiesen, weil sie Code mitbringen können. Paketformat, Prüfung, Abhängigkeiten, Fassungen, Rechte und das Verhalten im Netz stehen in [Vertrag V-07](atelier/vertraege.md). Gebaut wird nur, was das Studio selbst zum Austausch braucht.

Der heutige Ordner `mods/` lädt GDScript mit vollen Rechten. Das bleibt für eigene Erweiterungen, ist aber kein Weg für fremde.

## Reihenfolge

| Phase | Inhalt | Warum so |
|---|---|---|
| **1 · Fundament** | Inhaltsschicht, Studiofenster, gemeinsame Bausteine, Sprachen, Bibliothek, Rechenkern der Glaskugel | Sprachen und Rechenkern sind vorgezogen: das eine braucht jeder Editor, das andere hilft Claude ab dem ersten Tag bei Balance und Prüfung |
| **2 · Schöpfung** | Welten, Bauten, Kreaturen, Völker | |
| **3 · Schicksal** | Wunder, Begebenheiten, Kampagne und Aufgaben, Chronik | Wunder zuerst, dort steht das meiste schon |
| **4 · Glaskugel** | Kreaturen- und Weltversuche, Auswertung, Balance, Rückschrittprüfung | |
| **5 · Reife** | Bedienung, Handbuch, Tempo, Langzeitläufe, Schnittstellen für Pakete | |

Eine Phase endet mit Claudes Abnahme. Die Arbeit am Spiel wartet nie auf das Studio: Fehlt etwas, wird es wie bisher von Hand geschrieben.

## Risiken

| Risiko | Gegenmittel |
|---|---|
| Drei schreiben gleichzeitig dieselben Dateien | feste Zuständigkeit, `write` verweigert, wenn sich die Datei seit dem Laden geändert hat |
| Studio formatiert von Hand gepflegte Dateien um | ein gemeinsames Format, einmaliger Umbau durch Claude, danach nur noch kleine Unterschiede |
| Editoren wachsen schneller als ihre Qualität | höchstens zwei Pakete zugleich in Arbeit, Abnahme je Paket |
| Labor misst etwas anderes als das Spiel | nur echte Takte, weggelassene Module werden ausgewiesen |
| Werte im Code sind fürs Studio unsichtbar | Vertrag V-08, Claude überführt sie nach Dringlichkeit |

# Oh My Gods! · Titel, Intro und Menü

**Aktuell:** [Auftrag Runde 12 · Zwei Völker, die man mit geschlossenen Augen erkennt](auftrag-astra.md) · [Vormerkung für Runde 13 · Kleine Vorfälle](vormerkung-astra-13.md)

[Runde 11 · Familien, Abschied und das Sternbild der Ahnen](astra.md) · [Auftrag](auftrag-astra-11.md) · [Porträts und Tuschezeichnungen](bildauftrag-11.md)

[Runde 10 · Göttersaal, Kreaturenhöfe und Sternenpfad](astra-10.md) · [Kapitelbilder](bildauftrag-10.md)

[Runde 9 · Mondholz, Dornen und Grollmars Thron](astra-9.md)

[Runde 8 · Das Nebelvolk](astra-8.md) · [Drei Völker](voelker.md)

[Runde 7 · Göttliche Tafeln und Ringelschweif](astra-7.md) · [Brumms Körperbau](tafel7-brumm.jpg) · [Ernte](tafel7-schnitt.jpg)

[Runde 6 · Wildnis, Winter und Gesichter](astra-6.md) · [Drei Kreaturen zur Wahl](astra-6.md#die-zweite-kreatur)

[Runde 5 · Leben im Tal](astra-5.md) · [Wildtiere einbinden](fauna.md)

[Runde 4 · Hand und Tier als Team, Hinweise im Tal](astra-4.md) · [Runde 3 · Brumm und der erste Winter](astra-3.md)

[Runde 2 · Leben ins Dorf mit Handwerk, Gespannen, Entdeckungen und Stätten](astra-2.md)

[Runde 1 · Porträts, Siegel, Talbühne, Gesinnungsstufen und Wunder](astra-1.md) · [Größenvergleich am Dorfbrunnen](groessen.jpg)

**Spielbare Fassung vom 27. Dezember 2026** · Godot 4.8 · Branch `feature/presentation-framework` · Basis `26c1ee7`.

[Aktuelle Figuren, Häuser und Leistung](markt.md) · [Spielwelt, HUD und Intro](dorf.md) · [Menü in Godot](menu.jpg) · [Introablauf](intro.jpg) · [Prüfbericht](tests.md) · [Werkstatt](studio.jpg) · [Bildquelle](imagegen.md) · [Nächster Auftrag](auftrag-astra.md)

> **Übernommen am 27.12.2026:** Diese Arbeit ist Teil des Hauptspiels (Zweig `entwicklung`) und startet mit `spielen.cmd`. Die Hinweise zur Integration weiter unten beschreiben den Stand davor. „Neue Partie“ enthält inzwischen den echten Inselgenerator mit Vorschau.

## Ausprobieren

Im Präsentations-Worktree startet `titel.cmd` das Intro. Die Vorschau trennt Spielstände und Einstellungen über `OMG_DATA` in `proben/titel`. Mit `titel.cmd dorf` direkt in eine Partie unter `proben/dorf`, mit `titel.cmd menu` direkt ins Menü, mit `titel.cmd studio` in die Titelwerkstatt, mit `titel.cmd export` zur Logofamilie. Godot lässt sich über die bestehende Variable `GODOT` auswählen. Beim ersten Start nach einem frischen Checkout die Importe abwarten. Der normale Spielstart über `spielen.cmd` verwendet weiterhin das reguläre Profil.

Die Hand taucht erst zur Intervention auf. Die Titelansicht hält das gesamte Siegel frei. Die Kamera geht für den Streich näher an die linke Seite und öffnet beim Rückzug den Blick auf das Tal. Ein Tastendruck, Klick oder Controllerknopf überspringt die Szene. Die Einstellung „Intro beim Start zeigen“ gilt für den normalen Start. „Intro ansehen“ wiederholt sie.

## Art Bible und Markenführung

Ergänzt [Kapitel 19](../19-art-bible.md) und [Kapitel 07](../07-presentation.md). Die Freigabe durch den Projektgründer steht aus. Die lokalen Entwürfe bleiben außerhalb des Repositorys.

- **Komposition**. Das Zentrum gehört der Marke und der nächsten Handlung. Links führen Blüten, Federkiele und Wasserfälle zum Tempel. Rechts wiederholen die Zacken der Festung die Silhouette der Flughaut. Der Fluss verbindet die Seiten. In der Mitte keine weiteren Informationsleisten platzieren.
- **Materialien**. Reliefbuchstaben mit polierten Flächen, dunkler Fassung und warmen Reflexen. Das Flechtband endet in einem blauen Stein. Den Kristall als Achsenabschluss und die Raute als Fokuszeichen verwenden. Der goldene Lichtkranz bleibt dem Logo und Pip vorbehalten.
- **Figuren**. Pip und Grimm bleiben die pelzigen Originalfiguren aus dem Spiel. Die Handlung trägt den Witz. Bei einer Reaktion zuerst Blick und Haltung lesen lassen, dann den nächsten Untertitel einsetzen. Der helle Flügel gehört links ins Bild.
- **Logo**. Ab 320 px das Master-Siegel nehmen. Unter 320 px das Emblem oder den kompakten Ring einsetzen, für 16–64 px das G-Signet. Rundum mindestens eine halbe Kristallhöhe zusätzlichen Abstand lassen. Nie stauchen, spiegeln oder Übersetzungen in die Wortmarke setzen.
- **Formate**. `seal_export.tscn` rendert transparent nach `ausgabe/seal-<Zeit>/`. Master, Divine, Mortal, Infernal, Emblem und Wortmarke liegen mit 2048, 1024 und 512 px Breite vor. Master und Mortal verwenden dieselbe neutrale Mischung. Der kompakte Ring liegt in 1024 bis 32 px vor. Das G-Signet liefert PNGs und eine ICO-Datei mit sieben Größen. Für Discord die quadratische Variante mit Rand, für Serverliste und Taskleiste das kleine G verwenden. Der Export entbindet nicht von der Abnahme der jeweiligen Plattformmaske.
- **Herstellung**. Aus dem Projektordner `F:\_blender\blender.exe --background --factory-startup --python-exit-code 1 --python art/seal.py` ausführen und Godot neu importieren. Eigene Konturen und Reliefkörper. Der Export gruppiert Materialflächen unter `Seal*`. Beim Umbau die Zuordnung in `OmgLogo.PARTS` mitführen. `seal.gdshader` verwendet die Reihenfolge als Materialindex. Das alte Skript `art/logo.py` erzeugt die frühere Fassung.

## UI Style Guide und Komponenten

Die Shell übernimmt Fokus, Übersetzung und Signale der nativen Godot-Controls. `Regalia` ergänzt deren Darstellung. Der zentrale Dienst `OmgStyle` bleibt für Spiel und HUD zuständig.

| Baustein | Verwendung | Details |
|---|---|---|
| `Regalia.decorate(button, key)` | Hauptnavigation, Sprache, Pause | Text von OmgLoc, Symbol aus dem Schlüssel, Beschlag hinter dem Text. 18–27 px Inter Fett, dunkle Kontur. Hover übernimmt Fokus. Fokus bekommt Seitenrauten, stärkere Kante und Akzentlicht. Druck dunkelt die Fläche ab. |
| `Regalia.panel(panel)` | Dialoge, Untertitel, Werkstatt | Nachtschwarz #101320, Gold #F6C465, Schrift #FFF3D4, Fokus #73DEFF. Innenabstand 32 × 23. Pflichtfelder und Hinweise mit lesbarem Text erläutern. |
| `_open_page`, `_row`, `_scroll` | Welt, Netzwerk, Einstellungen, Laden, Credits | Seiten ersetzen die Navigationsliste. Zurück und Esc geben den Fokus an den Auslöser zurück. Lange Inhalte scrollen vertikal. Beim Sprachwechsel Einstellungen neu aufbauen. |
| `_subtitle` | Gespräche, Ladefehler | Name und Text getrennt. Im Film unten mittig, im Menü beim Sprecher. Die letzte Zeile bleibt bis zum Ablauf ihrer Zeit oder zum nächsten Einsatz sichtbar. |
| `_fade_to` | Wechsel ins Spiel, Laden, Rückkehr | Abdunkeln, lokalisierter Ladehinweis, Weltwechsel und Aufblenden. Es gibt keine erfundene Fortschrittszahl. |

Das Layout rechnet mit einer 1920 × 1080 großen Referenzfläche und Godots expandierender Canvas. Die Liste beginnt bei 43,3 Prozent der Höhe, ihre Schaltflächen teilen sich die verfügbare Fläche. Bis zu acht Einträge erscheinen abhängig von Spielständen und Netzwerkmodul. Titel und Layout bleiben bei wechselnder Gesinnung an denselben Positionen. Die Version stammt aus den Projekteinstellungen. Der Sprachschalter nutzt die registrierten Sprachen.

**Barrierefreiheit**. `access/text` skaliert 85–140 Prozent. `access/reduced_motion` unterbindet Kamerabogen, Zoom, Partikel, Vogelflug, Menügespräche und Auswurfrotation. Figurenposen, Blinzeln und einzelne Materialeffekte bleiben aktiv. Es gibt Untertitel auf Deutsch und Englisch. Die Lokalisierung liegt in `game/modules/shell/locale`. Nur tatsächlich angeschlossene Funktionen anzeigen. Ein Welteneditor, Mods und ein öffentlicher Serverbrowser sind hier noch nicht verfügbar.

## Schnittstellen für Claude

1. **Lebenszyklus**. Das bestehende Clientmodul `shell` besitzt in `intro` und `menu` eine lokale `theatre.gd`-Kamera. Es läuft dabei keine Genesis-Simulation. Module müssen eine leere `Omg.world` vertragen. Die Spielkamera entsteht wie bisher in `world_begin`. Die Shell verwirft die Titelkamera beim Einstieg. Bei Rückkehr endet die Partie nach der regulären Sicherung. Im Netzwerk bleibt die Verantwortung für Spielstände beim Host. F10 setzt wie bisher eine laufende Welt voraus.
2. **Gesinnung**. Einzige Quelle bleibt `Omg.look`. Shader lesen `omg_divine` und `omg_infernal`. Rahmen und Fokus lesen `metal` und `glow`. Die Werkstatt darf nur im separaten Prozess die Vorschaugewichte setzen. Es gibt keine zusätzliche Moralberechnung. Nach einem Neustart wird kein Spielstand heimlich zur Farbwahl geladen.
3. **Welt**. `_create_world` übergibt den optionalen 32-Bit-Startwert an `play(params)`. Zahlen gehen modulo 2³² ein, Text über Godots String-Hash. Leer bedeutet Zufallswert vom Kern. Bewohner, Bauten, Pflanzen, Wetter und Kreaturen lesen den Startwert. Terrain lädt weiterhin die feste Genesis-Karte. Für eine zukünftige Vorschau wird ein nebenwirkungsfreier Aufruf des echten Generators mit Startwert und validierten Weltparametern benötigt. Er muss dieselbe Version und dieselben Ergebnisse wie der Spielstart liefern. Dafür fehlt noch die Schnittstelle.
4. **HUD**. Während einer Partie bleibt `hud` Eigentümer von Aufgaben, Ressourcen, Kontextkarten und Fähigkeiten. Die Shell schaltet es über `shown` um. Neue Detailansichten brauchen stabile IDs, lesbare Modulzustände und Änderungen über `Omg.actions`. Bei der Integration insbesondere Claudes Änderungen ab `0dad2f6` an Taste B und dem Hilfetext für Landformung erhalten. Kein Merge durchgeführt.
5. **Audio**. `OmgIntro` verwendet `fx.ui` und `fx.music`, die Titelkamera den Ambient-Bus. Optional pro Sprachcode `game/modules/shell/voice/<code>/1.ogg` bis `9.ogg` ablegen. Die Dauer steuert die Sprechbewegung. Die nächste Zeile folgt der Zeitleiste. Nur redaktionell und rechtlich geprüfte Aufnahmen einsetzen. Die derzeitige Fassung hat keine Sprachaufnahmen und keine Phonemspur.

## Cinematic und Werkstatt

| Zeit | Aktion |
|---|---|
| 0–3 s | Gong, Wolken, Goldreflexe, Siegel erscheint |
| 3–18,2 s | Pip und Grimm fliegen ein und streiten um die schönere Hälfte |
| 18,2–23,8 s | Halo polieren, Grimm schleicht zur Blumenseite |
| 23,8–32 s | Feuer breitet sich aus, Rauch, Ausrede, Empörung |
| 32–35,4 s | Göttliche Hand und zwei Schnipser |
| 35,4–38,4 s | Titelakzent und Musikwechsel |
| ab 38,4 s | Kamerabogen und Menüaufbau in 2,65 Sekunden |

Die Titelwerkstatt arbeitet direkt mit denselben Meshes, Gesten, Shadern und Zeitmarken. Der Zeitregler rekonstruiert den Ablauf in Zehntelsekunden. „Abspielen“ setzt an der Marke an. Der Regler ist eine Stellprobe, da Blinzeln, Fell, Feuer und Körperbewegungen in Echtzeit weiterlaufen. Die Profilknöpfe schreiben und lesen die Vorschaugewichte und die beiden Mortal-Farben in `title-preview.json` im Datenordner. Die Datei enthält weder die Spielkonfiguration noch eine vollständige Theme-Definition. Für reproduzierbare Freigaben stets den regulären Ablauf prüfen.

## Herkunft und offene Arbeit

- Skripte, Shader, G-Signet und Blender-Siegel entstanden für dieses Projekt. Neue Landschaft mit dem integrierten OpenAI-Bildwerkzeug. Herkunft und Prompt stehen in [imagegen.md](imagegen.md). Keine lokalen Konzeptbilder einchecken.
- Weiterverwendet werden die vorhandenen Figuren, Hand, Materialien, Inter-Schriften und Tondateien des Repositories. Dazu zählen `home.ogg`, `menu.ogg`, `amb_water.ogg`, Gong, Hover, Tick, Whoosh, Slam und Bell. Siehe [Lizenzverzeichnis](../../LIZENZEN.md). Keine zusätzlichen Stimmprofile oder Audioaufnahmen. Vor Vertrieb Herkunft, Namensrechte und Freigabe des Brandings prüfen.
- Der Hintergrund ist eine projizierte Landschaft mit animierten Wasser-, Rauch- und Lavabereichen. Die Kamera, Figuren, Flügel, Schriftkörper, Blumen, Vögel und Partikel laufen in Echtzeit. Für die volle Zielqualität fehlen begehbare Terrassen, eigenständig agierende Siedlungen im Menü und weitere Kreaturenszenen.
- Weitere Aufgaben sind Sprecher-Casting und eigene Musik, vollständige HUD- und Komponentenüberarbeitung, umfangreichere Studios, Barrierefreiheitsprüfung mit Spielern sowie später die Bedienoberflächen zu weiteren Spielsystemen. Bestehende Spielmechanik und Simulationsdaten bleiben in Claudes Zuständigkeit.

# Prüfung der Titelpräsentation · 27. Dezember 2026

Windows, Godot 4.8 stable 6b1d9928d, Vulkan Forward+, NVIDIA GeForce RTX 3060 Laptop GPU. Blender 4.2.3 LTS für den Siegelbau. Testdaten lagen pro Lauf in einem separaten Ordner.

## Sichtprüfung

- [Vorher](before.jpg) und [neue Menüansicht](menu.jpg). Im ersten Aufbau verdeckte die Hand Teile der oberen Zeile, die Landschaft konkurrierte mit der hellen Schrift. Jetzt erscheint die Hand während der Intervention. Auf der neuen Aufnahme stehen die Texte vor einer dunklen Fläche. Die Aufnahme des alten Ablaufs zeigt auch die Kamerafahrt und die Spielwelt.
- [Neun Bilder aus dem Intro](intro.jpg). Der Durchlauf zeigt besonders den Kameraschwenk, die Feuerfront auf der Blumenseite und die zwei Schnipser. Die Aufnahme entstand vor dem letzten zusätzlichen Glanzlicht und der kleinen Flamme an Grimms Hand. [Werkstatt nach dem Effektpass](studio.jpg).
- [Menü in 21 zu 9](ultrawide.jpg). Logoproportionen und Menübreite bleiben stabil. Das Panorama füllt die verfügbare Breite aus, wodurch die Landschaft auf sehr breiten Monitoren breiter wirkt.
- [Divine](divine.jpg), [gemischt](mixed.jpg), [Infernal](infernal.jpg) mit englischer Oberfläche, reduzierter Bewegung und 140 Prozent Textgröße. [Neue Partie](new.jpg) mit Startwert und Hinweis auf die gleichbleibende Insel.
- [Spielablauf](loop.jpg). Der Zwischenstand durchlief Menü, Zufallswert, neue Partie, Pause, Rückkehr mit automatischer Sicherung und Fortsetzen. Beide protokollierten Weltstarts hatten den Startwert 2381772506. Die Aufnahmen stammen aus dem Spiel. Die JPEG-Kopien sind für die Dokumentation komprimiert.

## Technische Prüfungen

| Prüfung | Ergebnis |
|---|---|
| Godot `res://tools/pruefen.tscn` | 0 fehlerhafte Skripte |
| `res://tests/runner.tscn -- suite=texts` | 3 Tests, 265 Prüfungen, 623 Texte je Sprache, 47 Beraterzeilen |
| `res://tools/title_review.tscn` | REVIEW OK, vier korrekte Rendergrößen, Menügrenzen, Dialoge, Sprachwechsel, 140 Prozent, Skip bei reduzierter Bewegung, drei Mischungen, keine laufende Welt im Menü |
| `res://tools/title_studio.tscn -- probe=1` | Profil gespeichert und gelesen, Mischwert wiederhergestellt, Flügel umgeschaltet, 25,4 s angesteuert, Aufnahme und Rückkehr |
| `res://tools/seal_export.tscn` | 31 PNG-Dateien und ein ICO. Master, Schriftzug, Ring und G in Stichproben angesehen |

## Messungen

Letzter randloser Lauf. Die Prüfung wartet nach jeder Änderung 0,6 s und misst dann 60 Abstände zwischen abgeschlossenen Renderbildern. Das Menü begrenzt auf 60 FPS und im Hintergrund auf 15 FPS. Das Messwerkzeug setzt `out` und verwendet dadurch die Vordergrundgrenze. Die kurze Stichprobe kann rechnerisch leicht über dem Limit liegen. Der GPU-Wert ist Godots Zähler für genutzten Videospeicher des Prozesses.

| Geprüftes Renderziel | FPS | 95. Perzentil der Bildzeit | GPU-Speicher | Zeichenaufrufe |
|---|---:|---:|---:|---:|
| 1920 × 1080 | 61,5 | 30,73 ms | 273,4 MiB | 205 |
| 2560 × 1440 | 60,9 | 30,02 ms | 445,9 MiB | 205 |
| 3840 × 2160 | 61,4 | 28,11 ms | 864,9 MiB | 205 |
| 3440 × 1440 | 60,5 | 29,89 ms | 573,4 MiB | 205 |

Ein früherer vollständiger Durchlauf lag bei 17,1–17,7 ms im 95. Perzentil. Der schwankende Bildabstand erfordert einen längeren Test unter kontrollierter Last. Keine Zusage für durchgängige 60 FPS, GPU-Auslastung oder andere Rechner. Im Fenstermodus begrenzte Windows einen Lauf auf 1920 × 1009. Der Test erkannte die Abweichung und verwarf den Lauf. Beim Beenden meldete Godot zeitweise eine gehaltene OGG-Ressource. Nach explizitem Stoppen und längerer Wartezeit lief die letzte Prüfung ohne Meldung durch.

## Wiederholen

In PowerShell im Präsentations-Worktree mit importiertem Projekt ausführen. Für jeden Lauf einen frischen Ordner wählen.

```powershell
$env:OMG_DATA = Join-Path (Get-Location) ("proben/review-" + [guid]::NewGuid())
$engine = 'F:\Projects\_engine\Godot_v4.8-stable_win64_console.exe'
& $engine --path game --headless res://tools/pruefen.tscn
& $engine --path game --headless res://tests/runner.tscn -- suite=texts
& $engine --path game --windowed --borderless --position 0,0 --audio-driver Dummy res://tools/title_review.tscn -- lang=de out=1
& $engine --path game --windowed --audio-driver Dummy res://tools/title_studio.tscn -- probe=1
```

Die automatisierten Grafikläufe verwendeten den Dummy-Audiotreiber. Hörtest, Controller-Hardware, Multiplayerverbindung, längerfristiges Speicherverhalten und subjektive Freigabe durch den Gründer sind offen. Die Netzwerk- und Simulationssuiten wurden in diesem Durchgang nicht ausgeführt.

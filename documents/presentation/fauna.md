# Tiere im Tal

Die Simulation kann `res://modules/fx/fauna.gd` für Hirsch (`deer`), Reh (`doe`), Kitz (`fawn`) und Wolf (`wolf`) verwenden. Je Art eine Instanz unter einem Node3D mit Einheitstransformation. Das Netz schaut nach −Z. Der Ursprung liegt zwischen den Füßen. Die Tiergrößen sind bereits in Metern angelegt.

```gdscript
const Fauna := preload("res://modules/fx/fauna.gd")
var herd := Fauna.new()

func make_herd() -> void:
    add_child(herd)
    herd.setup("deer", 50)

func show_deer(at: Transform3D) -> void:
    herd.pose(0, at, Fauna.WALK, 0.28, 1.0, 0.96)
    herd.multimesh.visible_instance_count = 1
```

`pose` erhält Index, Lage, Bewegung, Phasenversatz in Umläufen, Tempo und Helligkeit. Phasenversatz je Tier festhalten. Bei Tempo null ist die Phase ein Standbild. Für Schritte mit fester Wegstrecke kann die Simulation den zurückgelegten Weg als Phase vorgeben. Schrittweite beim Gehen rund 0,93 Schulterhöhen je Umlauf, beim Rennen 2,45. Die letzte sichtbare Nummer plus eins in `visible_instance_count` schreiben. Es gibt keine eigene Spielregel und keinen Eintrag im Spielstand.

| Konstante | Bewegung im GLB | Länge in Sekunden |
|---|---|---:|
| IDLE | idle | 3,2 |
| WALK | walk | 1,02 |
| RUN | run | 0,59 |
| EAT | eat | 2,8 |
| LIE | lie | 3,6 |
| HOWL | howl, nur Wolf | 2,3 |
| SNAP | snap, nur Wolf | 0,64 |
| DEAD | dead, starre Seitenlage | 1,0 |
| ALERT | alert, aufgerichteter Kopf und Ohren | 1,0 |
| HELD | held, lose Beine in der Hand | 0,86 |

Die letzten drei Indizes 7, 8 und 9 gelten für alle vier Wildmodelle. Bei den Hirschartigen belegen Kopien der Ruhebewegung die beiden Plätze für die Wolfsbewegungen. Das Kitz hat dieselbe Ausgangshöhe wie die Hirschkuh. Die Simulation skaliert beide nach dem Alter. Die Todespose enthält bereits die Drehung. Nur noch Neigung zum Gelände und Blickrichtung außen setzen.

Zum Neubauen mit Python und NumPy `python art/fauna.py` ausführen, anschließend Godot mit `--headless --path game --import` und dann mit `--headless --path game -s res://tools/fauna_bake.gd`. Die acht GLB-Quellen enthalten die vollständigen Clips. Die fertigen .res-Dateien enthalten je ein Netz, ein Material und eine Bewegungstextur. Das Spiel benötigt keinen AnimationPlayer je Tier. Die Rudel werfen Schatten. Das einfache Beispiel verwendet die Voreinstellung ohne Schatten.

`res://tools/fauna_review.tscn` mit eigenem `OMG_DATA` prüft die Haltungen. Mit `-- bench=1` wechselt der Test achtmal zwischen leerer Bühne und 50 Tieren. Die folgenden Messwerte stammen aus Runde 5 mit drei Wildmodellen. In 1920 × 1080 mit Vulkan Forward+ auf einer RTX 3060 Laptop lagen die GPU-Mediane der je 400 gemessenen Bilder bei 0,771 und 0,869 ms. Das sind 0,098 ms Mehrzeit bei drei zusätzlichen Zeichenaufrufen. Der Vergleich misst die Darstellung mit laufender Animation, ohne Wegfindung und Simulation.

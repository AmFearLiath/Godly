# 19 · Gestaltungsregeln

Abgeleitet aus den vier Konzeptbildern und dem Logoentwurf des Projektgründers. Die Bilder selbst liegen nur lokal vor und sind nicht im Repository. Ergänzt Kapitel 07.

## Zielbild

Realistische Fantasy mit Wärme und Humor: glaubwürdige Oberflächen, übergroße Wesen mit ausdrucksstarken Gesichtern, kleine Menschen mit klaren Gesten. Wasserfälle, Terrassen, Fachwerk und Ruinen staffeln das Bild in die Tiefe.

| Element | Regel |
|---|---|
| Hand | menschlich, kräftig, leuchtende Zeichen auf dem Handrücken; greift Bäume samt Wurzelballen |
| Kreatur | haushoch, dichtes langes Fell, gebogene Hörner, leuchtende Fellzeichnung, freundliches bis verschlagenes Gesicht |
| Guter Berater | weiß, flauschig, Federflügel, Heiligenschein, goldener Schmuck |
| Böser Berater | dunkel, ledrige rote Flügel, Hörner, spitzes Grinsen |
| Menschen | grobe Stoffe, Leder, Umhänge; Haltung zeigt Staunen, Furcht oder Freude |
| Gebäude | Fachwerk auf Steinsockel, Schindel und Stroh, Banner mit dem Zeichen des Gottes |
| Zerstörung | Balken, Steine und Staub fliegen einzeln, nie als eine Explosion |

## Drei Erscheinungen

| | Göttlich | Irdisch | Höllisch |
|---|---|---|---|
| Licht | goldener Morgen | klarer Tag | glutroter Abend |
| Akzent | `#ffc861` | `#6cb8ff` | `#ff4a2a` |
| Pflanzen | üppig, Blüten, Violett | natürlich | karg, rotes Laub |
| Bauten | heller Marmor, Gold | Fachwerk | schwarzer Stein, Glut |
| Oberfläche | runde Ecken, helles Papier | leicht gerundet, Pergament | scharfe Kanten, dunkler Stein |

Die Werte stehen in `game/framework/appearance.json` und mischen sich fließend. Text muss in jeder Mischung lesbar bleiben, die Nacht ebenso.

## Abstand zum Zielbild

Das Spiel bleibt stilisierter als die Vorlagen, der Abstand ist aber kleiner geworden. Beurteilt an Vergleichsbildern (Vorlage, vorher, nachher) vom 27. Dezember 2026.

### Erledigt, mit Restabstand

| Punkt | Was jetzt da ist | Was noch fehlt |
|---|---|---|
| Kreatur | wächst auf Hausgröße (Rücken auf Firsthöhe, Hörner bei 15 m), langes strähniges Fell, leuchtende Zeichnung an Flanke, Schulter und Stirn, glühende Krallen, Brauen, Lefzen und Pupillen mit mehr Ausdruck | Strähnen wirken unter 10 m Abstand wie Bänder, Schnauze zu glatt, Zunge und Lachen der Vorlage fehlen im Alltag |
| Felsen und Böden | Bruchflächen, Abrieb an Kanten, Flechten, Moos auf der Oberseite, Geröll am Hangfuß, Kies im Bach, nasse Ufer und Laufspuren | große Felswände wiederholen sich, keine Überhänge und Terrassen, keine Pfützen |
| Wurzelballen | Erdteller mit Grasnarbe, dicken und feinen Wurzeln, rieselnder Erde und Loch im Boden | Rinde der Bäume zu dunkel und grob |
| Häuser | Feldsteinsockel, Eckquader, Türstufen, Banner mit dem Zeichen des Gottes, Efeu, Blumenkästen, Vorräte, Laufspuren und abgeplatzter Putz | überall dieselben Grundformen, keine Anbauten, Erker und Schornsteinrauch |
| Vordergrund | Farnwedel und lose Steine zwischen dem Gras | blühende Stauden, Ranken und Äste, die ins Bild ragen |

### Offen, nach Wirkung geordnet

1. **Wenig Mittelgrund.** Burg, Viadukt und Ruine stehen seit Astras Runde 5 am Horizont; es fehlen Terrassen, Brücken und Türme dazwischen.
2. **Menschen aus der Nähe einfach.** Gesichter sind in manchem Licht falsch gefärbt, Haare und Umhänge brauchen mehr Form.
3. **Nutztiere nur als Bild.** Schaf, Rind, Hund und Katze sind seit Astras Runde 5 da, Hirsche und Wölfe leben wirklich; Hühner fehlen.
4. **Licht zu gleichmäßig.** Den Vorlagen geben Dunst, Gegenlicht und tiefe Schatten Stimmung.
5. **Laub zu flächig.** Kronen bestehen aus wenigen großen Blättern.

## Regeln für Zierrat

Zierrat ist nur Bild. Er hängt am Bauteil (`game/modules/structures/trim.gd`), fällt mit ihm und steht weder im Bauplan noch im Spielstand oder im Netz. Sein Zufall kommt aus dem Startwert des Hauses, nie aus dem der Simulation. Dasselbe gilt für Wurzelballen und Bodennarbe (`game/modules/flora/clod.gd`).

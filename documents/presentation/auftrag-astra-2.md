# Auftrag an Astra, Runde 2: Leben ins Dorf (erledigt)

Stand 27. Dezember 2026. Runde 1 ist übernommen und mit dem Spielstand zusammen geprüft: alle 15 Testreihen, Netztest, echte Wunderketten im Bild, auf „hoch“ 64 bis 88 Bilder je Sekunde, bei Wundern höchstens 19 ms für ein Bild. Der [erste Auftrag](auftrag-astra-1.md) bleibt als Nachschlagewerk erhalten; was dort offen war, steht hier neu geordnet.

Reihenfolge nach Wirkung beim Spielen. Lieber einen Abschnitt ganz fertig als alle halb.

## 0 · Kurze Korrekturen zuerst

Aufgefallen beim gemeinsamen Spieltest:

- **Pip ist grau geworden.** Vorher war er weiß und flauschig, siehe `pip-vorher.jpg`; so soll er wieder wirken, mit dem neuen, besseren Gesicht. Die Ringe um die Augen wirken wie eine Brille.
- **Feuerschalen und Lagerfeuer** zeigen aus der Entfernung eine einzelne, haushohe Kerzenflamme. Gewünscht ist ein kleines, unruhiges Feuer mit Glut (`fx.gd` `_flame`, `_update_fires`).
- **Der Abend** (etwa 19 Uhr) legt einen orangen Schleier über alles, Häuser und Leute verlieren Kontrast. Warmes Licht ja, aber lesbar.
- **Der Stern** in der Aufgabentafel verschwindet auf Pergament (`hud/goals.gd`, feste Farbe).
- **Der weiße Brunnen** auf dem Dorfplatz überstrahlt in der Vormittagssonne und verliert seine Zeichnung.

## 1 · Bewohner, die wirklich arbeiten (Hauptteil dieser Runde)

Vorhanden sind 16 allgemeine Bewegungen; Bauer, Steinmetz und Handwerker sehen beim Arbeiten fast gleich aus, und niemand trägt etwas. Die Simulation liefert jetzt alles Nötige, daran ist nichts mehr zu ändern:

**Neue Bewegungen.** Wer in `assets/crowd/clips.json` einen dieser Namen einträgt (über `CLIPS` in `tools/crowd_bake.gd`, `sh tools/bewohner.sh`), sieht ihn sofort im Spiel. Fehlt er, läuft die allgemeine Bewegung weiter. Höchstens 32 Bewegungen insgesamt.

| Name | Wer, wann | Ersatz heute |
|---|---|---|
| `work-farmer` | Bauer auf dem Feld: hacken, säen, mähen | Ernten |
| `work-mason` | Steinmetz im Bruch: Spitzhacke | Hämmern |
| `work-crafter` | Handwerker am Amboss oder an der Werkbank | Hämmern |
| `work-priest` | Priester predigt mit erhobenen Armen | Beten |
| `work-guard` | Wache übt mit dem Speer | Holzhacken |
| `carry-food`, `carry-wood`, `carry-stone` | trägt Korb, Balken auf der Schulter, Stein vor dem Bauch; Schrittbewegung | Gehen |
| `draw-water` | schöpft am Brunnen | Ernten |
| `strike` | schlägt im Kampf zu | Holzhacken |
| `panic-run` | flieht mit erhobenen Armen | Laufen |

**Lasten und Werkzeug.** Im Shader der Bewohner (`crowd.gdshader`) steht jetzt `load`: 0 leer, 1 Nahrung, 2 Holz, 3 Stein. Die Sachen gehören ins selbe Netz, wie Umhang und Fibel der Priester, und werden nach `load`, `job` und Bewegung ein- und ausgeblendet. Keine zusätzlichen Zeichenaufrufe je Person.

**Dazu:** weichere Übergänge beim Losgehen und Anhalten, Kinder mit eigener Haltung, Alte gebeugt. Eine Person trägt in der Hand eines Gottes heute eine starre Pose; sie darf zappeln (`settlement.gd` `figure`, Bewegung 13).

## 2 · Reisende und Entdeckungen

Neu im Spiel, bisher nur mit vorhandenen Teilen dargestellt:

- **Händlerkarren** (`modules/journeys`, `_make`): Zugtier, drehende Räder, Ladung je Ware (`cargo[0]`: 0 Nahrung, 1 Holz, 2 Stein).
- **Boot der Siedler:** fährt übers Meer zum Hafen und wieder ab. Rohmodell `decor/boat.glb`; gewünscht sind ein besseres Modell, Bugwelle und Leute an Bord. Ansehen mit den Schritten `sail:0.5,look:boot:34:0.6:0.3`.
- **Kundschafter** (`modules/discovery`): Rucksack, Stab, nachts eine Laterne.
- **Funde auf der Insel** (`modules/finds`) sind spielbar. Gebraucht werden bessere Modelle für ein altes Heiligtum, ein Schiffswrack, einen Riesenknochen, eine überwucherte Statue, eine Schatztruhe (zu und offen) und ein Lager von Wegelagerern. Namen: `ruin_shrine`, `wreck`, `bones`, `ancient`, `hoard`, `hoard_open`, `bandits`, jeweils in `assets/models/decor/`. Meine Rohfassungen liegen dort, du ersetzt sie unter demselben Namen. `sh tools/bild.sh ablauf probe plan="play,cmd:find,wait:2,look:fund-wreck:26:0.6:0.55,shot"` zeigt sie im Spiel; weitere Ziele: `fund-shrine`, `fund-hoard`, `fund-bandits`, `fund-bones`, `fund-idol`.
- **Wegelagerer** (`modules/finds/gang.gd`) sitzen jetzt als Leute am Lagerfeuer, schleichen ins Dorf und rennen mit Beute zurück. Sie tragen noch die rote Kleidung der Krieger (Beruf 8 im Shader `crowd`); gewünscht sind Kapuzen, geflickte Sachen und Knüppel. Ansehen mit `zug:0.5,look:zug:13:0.6:0.4`, Heimweg mit `zug:1.5`.
- **Eigene Wunder** (`modules/miracles/forge.gd`): Spieler wählen Farbe und Zeichen selbst. Effekte sollten sich deshalb über `tint` einfärben lassen. Das Fenster zeigt `werkstatt:Probe`.
- **Wolken über unbekanntem Land** (`shaders/veil.gdshader`): am Rand plastischer, beim Aufreißen ein schöner Moment, bei böser Gesinnung dunkel und rötlich. Sie dürfen nicht teurer werden.

## 3 · Gebäude

- **Göttliche und höllische Fassung** der Stätten: heller Marmor mit Gold, schwarzer Stein mit Glut. Am besten über `omg_divine` und `omg_infernal` im Material, damit der Wandel fließt.
- **Die 40 Rohmodelle** aus `art/staetten.py` ersetzen. Zuerst, was man oft sieht: Brunnen, Marktstand, Schmiede, Backofen, Mühle, Altar. Dateinamen und Abmessungen behalten.
- **Bauphasen** mit Gerüst und Balkenstapel, **Schadensstufen** mit Rissen, Ruß und fehlenden Schindeln.
- **Leben am Haus:** Rauch aus Schornsteinen, drehende Mühlenflügel, wehende Wäsche.
- **Felder** mit Frucht in vier Stufen. Reine Anzeige: Stufe aus Weltzeit und Feldnummer ableiten.

## 4 · Kreatur

- **Gesicht:** Lachen, Staunen, schlechtes Gewissen, Zähnefletschen, Zunge, Blinzeln.
- **Zauber:** Bei `practice` und `spell_water`, `spell_nature`, `spell_fire`, `spell_storm` zeigen Maul, Pranken und Fell das Element.
- **Eigene Bewegung je Handlung** nach `modules/life/acts.json`; zuerst fressen, schlafen, tanzen, kämpfen. Hochheben geht jetzt (Umschalt und Klick): In der Luft baumeln die Beine (`puppet.gd`, `air` und `kick`), Haltung, Mimik und Fell im Wind fehlen noch. Ansehen mit `bring:village+95+50,look:creature:22:0.6:0.3,lift`.
- **Fell** nass, verrußt und glänzend, weniger bandartig aus der Nähe.
- **Weitere Arten** nur als Entwurfsbilder; die Zahl der Arten entscheidet der Projektgründer.

## 5 · Landschaft und Reste aus Runde 1

- Uferschaum, Gischt am Wasserfall, nasse Wege bei Regen, Tropfen auf Dächern.
- Wald- und Nahrungswunder: Bäume wachsen sichtbar, Körbe und Garben fallen, die Festtafel ist gedeckt.
- Tiere als Kulisse wie die Hühner: Schafe, Hunde, Vögel, Rehe am Waldrand.
- Türme, Brücken und Ruinen im Hintergrund, vier Jahreszeiten.
- Oberfläche: Auftritt beim Überschreiten einer Schwelle, Klänge je Gesinnung.

## Spielregeln für die Zusammenarbeit

1. **Ausgangspunkt** ist der neueste Stand von `origin/entwicklung`. Bitte einen neuen Zweig anlegen, zum Beispiel `feature/leben-im-dorf`. Kleine, in sich geschlossene Commits.
2. **Dein Bereich:** `modules/fx`, `modules/hud`, `modules/shell`, `modules/sky`, `settlement/crowd.gd`, `settlement/portraits.gd`, `life/puppet.gd`, `structures/trim.gd`, `structures/joinery.gd`, `assets`, `shaders`, `art`, `tools/crowd_bake.gd`. Claude ändert dort nur das Nötigste.
3. **Claudes Bereich:** alles, was rechnet oder gespeichert wird, also `native/`, Dörfer, Glaube, Wunderwirkung, Kreaturenverhalten, Reisen, Entdeckungen, Netz und die Texte dazu. Fehlt ein Ereignis oder ein Wert, bitte im Zweig vermerken.
4. **Effekte sind nur Bild:** kein Einfluss auf die Simulation, kein Eintrag im Spielstand, kein Zufall aus der Simulation.
5. **Leistung:** Auf „hoch“ läuft das Dorf aus 85 m mit rund 67, die Kreatur aus 16 m mit 64 Bildern je Sekunde. Dort ist höchstens eine Millisekunde frei. Messen mit `sh tools/leistung.sh stufen=2` und `sh tools/leistung.sh wunder=1`, ohne andere Programme daneben.
6. **Sehen:** `sh tools/bild.sh ablauf probe plan="play,look:village:12:0.4:0.25,shot"`. Weitere Schritte: `cast:lightning:village:0.2`, `cart:60` mit Ziel `karren`, `scout:dorf1:0.5` mit Ziel `kundschafter`, `cmd:alignment -1`. Modelle zeigt `sh tools/bild.sh studio probe body=teile of=bath,helix`.
7. **Prüfen:** `sh tools/pruefen.sh` und `sh tools/test.sh`. „Bewegung reduzieren“ beachten, alte Spielstände müssen laden.
8. **Herkunft** jedes neuen Bilds, Klangs und Modells in `LIZENZEN.md` eintragen, KI-erzeugte ausdrücklich.
9. **Übergabe** wie in Runde 1 in [astra.md](astra.md), das war vorbildlich: was fertig ist, was offen bleibt, Messwerte.

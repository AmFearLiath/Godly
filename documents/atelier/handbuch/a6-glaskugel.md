# A6 · Rechenkern der Glaskugel

„Die Glaskugel“ rechnet echte Spielwelten ohne Bild im Hintergrund durch – mit exakt denselben Modulen, derselben Schrittweite von 0,1 s (4800 Takte je Spieltag) und denselben Handlungen wie im Spiel.

## Aufruf

```sh
sh tools/atelier_lab.sh <auftrag.json> [ordner]
```

Für jeden Startwert (`seeds`) im Auftrag startet das Skript einen eigenen Godot-Prozess ohne Bild (höchstens vier zugleich), jeder mit eigenem Datenordner `OMG_DATA`. Schlägt ein einzelner Lauf fehl, laufen alle übrigen ungestört zu Ende. Ohne Zielordner entstehen die Ergebnisse in `<OMG_DATA>/<name>_<zeit>/`.

Nützliche Umgebungsvariablen:

- `SEEDS="77"` – führt nur die genannten Startwerte aus (z. B. für schnelle Stichproben).
- `JOBS=2` – begrenzt parallele Prozesse (1 bis 4, Standard 4).
- `T=600` – Zeitgrenze je Lauf in Sekunden (Standard 600).

## Aufbau eines Auftrags

```json
{
	"name": "winter_80",
	"question": "Übersteht ein Dorf mit 80 Bewohnern drei Winter?",
	"world": {"map": "random", "people": 80, "year": 8},
	"more": {"hour": 9},
	"seeds": [77, 78, 79],
	"days": 24,
	"every": 0.5,
	"gauges": ["people.count", "people.own", "stock.food", "stock.wood"],
	"events": ["hardship", "chronicle"],
	"do": [{"day": 3, "action": "weather", "args": {"kind": "storm"}}],
	"stop": [{"gauge": "people.own", "below": 1}],
	"without": []
}
```

- `world` und `more` gehen immer durch `Omg.mod("worlds").params(world, more)`.
- `do` löst geplante Handlungen zum angegebenen Tag (`day`) oder Takt (`tick`) über `Omg.actions.request` aus.
- `stop` beendet einen Lauf vorzeitig, sobald ein Messwert `below`, `above`, `at_most`, `at_least` oder `equals` erfüllt.
- `without` lässt für schnelle Vorläufe einzelne Module weg. Sobald `without` nicht leer ist oder eine Spielregel gelockert wurde, setzt der Rechenkern `"real": false` („vereinfacht“).

## Ergebnisdateien (`.jsonl`)

Je Startwert entsteht eine Datei `<name>_<seed>.jsonl` mit drei Zeilenarten:

1. **Kopfzeile:** Auftrag, Startwert, Git-Commit, `dirty`, Inhaltsprüfsumme (`Omg.content.digest()`), Generator-Fassung, API-Fassung, `without`, `real` und Startzeit.
2. **Verlauf:** Messzeilen `{"t", "day", "g": {…}}` in Abständen von `every` Tagen sowie abonnierte Ereignisse `{"t", "day", "e", "a": {…}}`.
3. **Fußzeile:** erledigte Takte und Spieltage, Rechendauer in Sekunden, Takte je Sekunde (`tps`), Kosten je Modul in Mikrosekunden (`cost_us` und `cost_avg_us`), SHA-256-Prüfsumme über `Omg.saves.snapshot().modules` (`state_digest`) sowie ggf. der Auslöser aus `stop`.

## Mitgelieferte Aufträge (`game/atelier/lab/jobs/`)

| Datei | Frage |
|---|---|
| `winter_80.json` | Übersteht ein Dorf mit 80 Bewohnern drei Winter? |
| `winter_200.json` | Hält eine große Siedlung mit 200 Bewohnern drei Jahre ohne Hungersnot durch? |
| `creature_growth.json` | Wie entwickeln sich Körper, Bindung, Gesundheit und Moral der Kreatur über zwei volle Jahre ohne Eingriff? |
| `storm_shock.json` | Wie schnell erholt sich ein Dorf von einem gerufenen Sturm am dritten Tag? |
| `rival_pressure.json` | Wie verteilen sich Dörfer, Glaubenskraft und Wildtiere auf einer dichten Insel mit Rivalen über zwei Jahre? |

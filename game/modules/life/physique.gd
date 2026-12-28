class_name OmgPhysique
extends RefCounted
## Der Körper folgt der Haltung: Wer über den Hunger hinaus frisst, wird rund, wer darbt, wird dürr,
## und wer Bäume und Steine schleppt, bekommt Muskeln, mit Fleisch und Fisch im Bauch schneller. Alles davon sieht man, und alles hat Folgen.
##
## `fat` reicht von -1 (nur noch Haut und Knochen) über 0 bis 1 (kugelrund), `might` von 0 bis 1.

const DAY := 480.0                      ## Sekunden je Tag
const STUFF := 0.42                     ## Zunahme für eine ganze Mahlzeit, die niemand brauchte
const BURN := 0.12                      ## Abnahme je Tag ohne Zutun
const WORK_OFF := 0.45                  ## Abnahme je Tag in vollem Lauf
const WASTE := 1.0                      ## Abnahme je Tag bei leerem Bauch
const MEND := 0.6                       ## so schnell erholt sich ein satter dürrer Körper je Tag
const SLACK := 0.05                     ## Anteil der Muskeln, der je Tag ohne Übung schwindet
const HUNGRY := 0.62                    ## ab hier zehrt der Hunger am Körper
## Übungswert einer geglückten Handlung. Schleppen zählt am meisten, siehe auch `train` in acts.json.
const EFFORT := {"train": 0.04, "heave": 0.045, "bring_wood": 0.035, "bring_stone": 0.045, "play": 0.02, "play_yard": 0.012, "build": 0.02, "smash": 0.025, "chase": 0.015, "hunt": 0.015, "fight": 0.015}
## Was geschickt macht. Natürliches Leben zählt wie jedes Trainingsgelände, dort geht es nur schneller.
const GRACE := {"hunt": 0.03, "chase": 0.025, "romp": 0.02, "dance": 0.012, "play": 0.015, "play_yard": 0.02, "tease": 0.01, "bathe": 0.008}
const ENDURE := 0.55                    ## Zuwachs an Ausdauer je Tag in vollem Lauf

const ROUND := 0.45                     ## ab hier gilt sie als rund, darunter als dürr, darüber als muskulös
const LEAN := -0.4
const STRONG := 0.4
const SLIM := -0.24                     ## Ziel des Pflegeplans „schlank“: drahtig, aber gesund


## Stoffwechsel über die Zeit. Liefert "fat", "thin" oder "", wenn gerade eine Schwelle fiel.
static func tick(c: OmgCreature, dt: float) -> String:
	var was := c.fat
	var hunger: float = c.mind.need.hunger
	var day := dt / DAY
	if hunger > HUNGRY:
		c.fat -= day * WASTE * (hunger - HUNGRY) / (1.0 - HUNGRY) * c.mind.genes.metabolism
		c.might = maxf(c.might - day * 0.2 * (hunger - HUNGRY) / (1.0 - HUNGRY), 0.0)
	else:
		# Mit dem Pflegeplan „schlank“ bleibt es drahtig statt mittelschwer.
		var aim := SLIM if c.plan == "slim" else 0.0
		if c.fat < aim:
			c.fat = minf(c.fat + day * MEND * (1.0 - hunger / HUNGRY), aim)
		elif c.fat <= 0.0:
			c.fat = maxf(c.fat - day * BURN, aim)
	if c.fat > 0.0:
		c.fat = maxf(c.fat - day * (BURN + WORK_OFF * clampf(c.speed / (3.6 * c.gait()), 0.0, 1.0)), 0.0)
		c.mind.need.fatigue = minf(c.mind.need.fatigue + dt * 0.0009 * c.fat * clampf(c.speed, 0.0, 1.0), 1.0)
	c.fat = clampf(c.fat, -1.0, 1.0)
	c.might = clampf(c.might * (1.0 - SLACK * day), 0.0, 1.0)
	var run := clampf(c.speed / (3.6 * c.gait()), 0.0, 1.0)
	c.wind = clampf(c.wind * (1.0 - SLACK * day) + day * ENDURE * maxf(run - 0.3, 0.0) * (1.0 - c.wind), 0.0, 1.0)
	c.poise = c.poise * (1.0 - 0.5 * SLACK * day)
	# Wer Ausdauer hat, wird beim Laufen kaum noch müde.
	if run > 0.3:
		c.mind.need.fatigue = maxf(c.mind.need.fatigue - dt * 0.0011 * c.wind, 0.0)
	c.fuel = maxf(c.fuel - day, 0.0)
	if was > LEAN and c.fat <= LEAN:
		return "thin"
	return ""


## Eine Mahlzeit: Was über den Hunger hinausging, setzt an. `size_` und `eased` in Hungeranteilen,
## `rich` sagt, wie stark die Kost ansetzt, `fuel` füllt den Baustoff für Muskeln.
static func meal(c: OmgCreature, size_: float, eased: float, rich := 1.0, fuel := 0.0) -> String:
	var was := c.fat
	var spare := clampf(size_ - eased, 0.0, 1.0) * rich * OmgDiet.spare(c)
	c.fuel = maxf(c.fuel, fuel)
	c.fat = clampf(c.fat + spare * STUFF * (1.0 - 0.35 * maxf(c.fat, 0.0)), -1.0, 1.0)
	return "fat" if was < ROUND and c.fat >= ROUND else ""


## Übung mit Bäumen, Steinen und Spielzeug. `load_` gewichtet, was es trug.
static func train(c: OmgCreature, act: String, load_ := 1.0) -> String:
	var was := c.might
	c.might = clampf(c.might + float(EFFORT.get(act, 0.0)) * load_ * (1.0 + 0.6 * c.fuel) * (1.0 - c.might), 0.0, 1.0)
	c.poise = minf(c.poise + float(GRACE.get(act, 0.0)) * (1.0 - c.poise), 1.0)
	return "strong" if was < STRONG and c.might >= STRONG else ""


# ---------------------------------------------------------------- Folgen

## Tempo: Speck bremst, Entkräftung auch. Wer drahtig ist, läuft am schnellsten, Muskeln helfen ein wenig.
static func pace(c: OmgCreature) -> float:
	return (1.0 - 0.24 * maxf(c.fat, 0.0) - 0.3 * maxf(-c.fat - 0.35, 0.0) + 0.3 * clampf(-c.fat, 0.0, 0.25) * float(c.fat > LEAN)) * (1.0 + 0.08 * c.might + 0.07 * c.wind) * (1.0 - 0.16 * OmgKin.frail(c))


## Wirkung auf die Welt: Masse hilft beim Schieben, Entkräftung nimmt die Kraft.
static func weight(c: OmgCreature) -> float:
	return 1.0 + 0.12 * maxf(c.fat, 0.0) - 0.40 * maxf(-c.fat - 0.25, 0.0)


## Speck hält warm, wer dürr ist, friert.
static func chill(c: OmgCreature) -> float:
	return 1.0 - 0.45 * maxf(c.fat, 0.0) + 0.5 * maxf(-c.fat, 0.0)


## Wort für die Infokarte.
static func word(c: OmgCreature) -> String:
	var frame := "fat" if c.fat >= ROUND else ("plump" if c.fat > 0.2 else ("thin" if c.fat <= LEAN else ("lean" if c.fat < -0.15 else "")))
	if c.might >= STRONG:
		return "strong_" + frame if frame in ["fat", "thin"] else "strong"
	return frame if frame != "" else "fit"

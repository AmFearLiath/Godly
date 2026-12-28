extends OmgTest
## Gerufenes Wetter: Preis, Dauer, Wirkung auf Felder, Volk, Überfälle, und dass es im Spielstand steht.

var _m: OmgModule
var _sky: OmgModule
var _town: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 7, "people": 120, "hour": 9.0})
	_m = Omg.mod("miracles")
	_sky = Omg.mod("sky")
	_town = Omg.mod("settlement")


func after() -> void:
	Omg.end_world()


func test_calling_costs_and_holds() -> void:
	_m.power = 200.0
	for k in _m.WEATHER:
		_m.power = 200.0
		ok(Omg.actions.request("weather", {"kind": k}), "%s lässt sich rufen" % k)
		eq(_sky.weather, k, "%s herrscht" % k)
		near(_m.power, 200.0 - _m.weather_cost(k), 0.01, "%s kostet seinen Preis" % k)
	_m.call_weather("rain")
	simulate(60.0)
	ok(_sky.rain > 0.7, "nach einer Minute regnet es: %.2f" % _sky.rain)
	simulate(_m.HOLD - 65.0)
	eq(_sky.weather, "rain", "es hält bis kurz vor Schluss")
	eq(_sky.called, "rain", "und gilt als gerufen")
	simulate(6.0)
	eq(_sky.called, "", "danach entscheidet die Natur")
	_m.power = 5.0
	var was: String = _sky.weather
	ok(not _m.call_weather("storm"), "ohne Kraft kein Gewitter")
	eq(_sky.weather, was, "das Wetter bleibt")
	near(_m.power, 5.0, 0.01, "und es kostet nichts")
	_m.power = 200.0
	_m.call_weather("clear")
	_m.power = 0.0
	ok(_m.call_weather(""), "zurück zur Natur geht immer")
	eq(_sky.held(), 0.0, "nichts wird mehr gehalten")


func test_nonsense_is_refused() -> void:
	var check: Callable = Omg.actions.table.weather.check
	for w: Variant in ["blood", 3, null]:
		ok(not check.call({"kind": w}, 0), "abgelehnt: %s" % str(w))
	ok(check.call({"kind": ""}, 0) and check.call({"kind": "fog"}, 0), "Gültiges geht durch")


func test_rain_ripens_fields_and_people_react() -> void:
	var grown := {}
	var love := {}
	var state := Omg.saves.snapshot()
	for k in ["clear", "rain", "storm"]:
		Omg.saves.restore(state)
		_m.power = 200.0
		for f in _town.fields:
			f.ripe = 0.1
		_m.call_weather(k)
		_m.storms.clear()
		simulate(40.0)
		grown[k] = _town.fields.reduce(func(s: float, f: Dictionary) -> float: return s + f.ripe, 0.0)
		love[k] = _town.people.summary(0)
	ok(grown.rain > grown.clear * 1.02, "Regen lässt Felder reifen: %.3f gegen %.3f" % [grown.rain, grown.clear])
	ok(love.clear[1] > love.storm[1], "Sonne macht froher als Gewitter: %.3f gegen %.3f" % [love.clear[1], love.storm[1]])


func test_a_called_storm_strikes() -> void:
	_m.power = 200.0
	var a := Omg.mod("alignment")
	var before_: float = a.axes.mercy
	_m.call_weather("storm")
	eq(_m.storms.size(), 1, "Blitze stehen bereit")
	ok(a.axes.mercy < before_, "wer es ruft, gilt als weniger gnädig")
	simulate(40.0)
	eq(_m.storms.size(), 0, "und schlagen ein")


func test_fog_keeps_raiders_away() -> void:
	var faith := Omg.mod("faith")
	_m.power = 200.0
	_m.call_weather("fog")
	simulate(40.0)
	ok(_sky.fog > 0.9, "dichter Nebel: %.2f" % _sky.fog)
	ok(Omg.mod("wild").acts._foggy(), "kein Rudel findet das Dorf")
	faith.wake()
	ok(not faith._raid(), "im Nebel beginnt kein Überfall")


func test_weather_is_saved() -> void:
	_m.power = 200.0
	_m.call_weather("fog")
	simulate(20.0)
	var s := _sky.save_state()
	var fog: float = _sky.fog
	_sky.set_weather("clear", true)
	eq(_sky.fog, 0.0, "klarer Himmel")
	_sky.load_state(s)
	eq(_sky.called, "fog", "der Ruf ist zurück")
	near(_sky.fog, fog, 0.0001, "samt Dichte")
	# Alte Spielstände kennen weder Nebel noch Ruf.
	s.erase("called")
	s.now.resize(4)
	_sky.load_state(s)
	eq([_sky.fog, _sky.called], [0.0, ""], "alte Stände laden")

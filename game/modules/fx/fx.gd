extends OmgModule
## Teilchen, Klänge und Musik. Spielmodule melden nur, was geschah; hier wird es sicht- und hörbar.

const VOICES := 20
const FIRES := 14
## Art: Anzahl, Lebenszeit, Tempo, Größe, Farbe Anfang, Farbe Ende, Schwere, leuchtend, Streuung in Grad, Bremse
const BURSTS := {
	"dust": [26, 1.9, 3.2, 1.5, Color(0.62, 0.52, 0.4, 0.5), Color(0.7, 0.62, 0.52, 0.0), -0.3, false, 80.0, 2.5],
	"rubble": [30, 2.6, 4.5, 2.2, Color(0.66, 0.63, 0.58, 0.6), Color(0.75, 0.73, 0.7, 0.0), -0.4, false, 85.0, 2.8],
	"splinters": [26, 1.3, 7.5, 0.16, Color(0.45, 0.27, 0.13, 1.0), Color(0.36, 0.22, 0.12, 0.8), 12.0, false, 75.0, 0.4],
	"chips": [22, 1.3, 7.0, 0.2, Color(0.55, 0.53, 0.5, 1.0), Color(0.5, 0.48, 0.46, 0.8), 14.0, false, 75.0, 0.4],
	"leaves": [30, 2.6, 4.0, 0.3, Color(0.32, 0.5, 0.16, 1.0), Color(0.42, 0.42, 0.14, 0.7), 2.2, false, 90.0, 1.6],
	"earth": [24, 1.4, 6.0, 0.4, Color(0.3, 0.2, 0.12, 1.0), Color(0.34, 0.24, 0.15, 0.0), 11.0, false, 55.0, 0.6],
	"splash": [40, 1.3, 8.0, 0.5, Color(0.86, 0.95, 1.0, 0.85), Color(0.8, 0.92, 1.0, 0.0), 11.0, false, 32.0, 0.6],
	"spark": [34, 1.0, 9.0, 0.12, Color(4.0, 2.2, 0.7, 1.0), Color(2.0, 0.5, 0.1, 0.0), 7.0, true, 90.0, 0.8],
	"magic": [40, 1.8, 3.0, 0.22, Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0), -1.6, true, 120.0, 1.8],
	"heal": [44, 2.2, 2.4, 0.24, Color(1.6, 2.6, 1.2, 1.0), Color(1.2, 2.2, 1.4, 0.0), -2.0, true, 60.0, 1.2],
	"blast": [46, 1.1, 11.0, 2.6, Color(4.0, 1.9, 0.55, 0.95), Color(0.5, 0.18, 0.1, 0.0), -2.0, true, 100.0, 3.4],
	"smoke": [24, 3.8, 4.0, 3.0, Color(0.16, 0.14, 0.13, 0.75), Color(0.3, 0.28, 0.27, 0.0), -2.2, false, 60.0, 2.0],
}

var heritage: Dictionary = {}  ## Fellzeichnung und Hornlänge der in dieser Welt Verstorbenen
var _grove: Node3D
var _root: Node3D
var _feasts: Dictionary={}
var _next_lair:=.0
var _dust: MultiMeshInstance3D
var _seals: OmgSeals
var _walkers: Node
var _flocks: Array[Node3D] = []
var _cache: Dictionary = {}
var _surfaces := {}
var _dot: Texture2D
var _puff: Texture2D
var _voices: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []
var _track := ""
var _motif: AudioStreamPlayer
var _loops: Dictionary = {}
var _fires: Array = []
var _plinths := {}
var _names: Dictionary = {}
var _ext: Dictionary = {}               ## Klang -> Dateiendung
var _sounds: Dictionary = {}
var _sound_rng := RandomNumberGenerator.new()
var _last: Dictionary = {}
var _time := 0.0
var _steps := 0.0


func setup() -> void:
	for b in ["Music", "Effects", "Ambient"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for v in [["audio/master", 0.8, "Master"], ["audio/music", 0.55, "Music"], ["audio/effects", 0.8, "Effects"], ["audio/ambient", 0.6, "Ambient"]]:
		Omg.config.define(v[0], v[1], {"min": 0.0, "max": 1.0, "label": "settings." + v[0].replace("/", "."), "group": "audio"})
		_volume(v[2], Omg.config.get_value(v[0]))
	Omg.config.changed.connect(func(key: String, value: Variant) -> void:
		var bus: String = {"audio/master": "Master", "audio/music": "Music", "audio/effects": "Effects", "audio/ambient": "Ambient"}.get(key, "")
		if bus != "":
			_volume(bus, value))
	for f in ResourceLoader.list_directory("res://assets/sfx"):
		if f.get_extension() in ["ogg", "wav"]:
			var base := f.get_basename()
			_ext[base] = f.get_extension()
			var kind := base.rsplit("_", true, 1)[0] if base[-1].is_valid_int() else base
			_names.get_or_add(kind, []).append(base)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_flat.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_music.append(p)
	_dot = _soft(0.0)
	_puff = _soft(0.45)


func start() -> void:
	Omg.config.changed.connect(func(key: String, _value: Variant) -> void:
		if key=="access/reduced_motion":
			for flock in _flocks:
				flock.update_motion())
	var ev := Omg.events
	if Omg.mod("life"):
		ev.on("creature_died",_depart)
		ev.on("creature_paired",_pair)
	ev.on("land_shaped",_shaped)
	ev.on("work_used",_used)
	ev.on("work_grow",func(e: Dictionary) -> void:
		if _seals: play("myth_timber",e.pos,.95,-10.))
	ev.on("contest",func(e: Dictionary) -> void:
		if _seals:
			if e.won: _seals.mark(e.pos,10.,Color("ffd873"),7,.46)
			_audience(e.pos))
	ev.on("building_done",func(e: Dictionary)->void:
		if _seals and e.kind in ["manor","bridge","store","temple","workshop","house","cottage","arena","den","beastschool","training"]:
			play("myth_timber",e.pos,.95,-10.))
	for name in ["converted","pilgrims","family_walk"]:
		ev.on(name,_town_wave.bind(name))
	if Omg.mod("chronicle"): ev.on("holiday",_holiday)
	ev.on("feast",func(e: Dictionary) -> void:
		if _seals:
			_seals.mark(e.pos,12.,Color("ffd873"),7,.39)
			var town: Dictionary=Omg.mod("settlement").town(e.town)
			if not is_instance_valid(_feasts.get(e.town)):
				_feasts[e.town]=festival(e.pos,town.get("folk","vale")=="mist","feast"))
	# Bis zur Integration der verbundenen Wunder bleibt der Hörer inaktiv.
	ev.on("combo",func(e: Dictionary) -> void:
		if _seals:
			_seals.combo(e))
	if Omg.mod("touch"):
		Omg.mod("touch").dropped.connect(_thrown)
	if Omg.mod("miracles") != null:
		ev.on("miracle",func(e: Dictionary) -> void:
			if is_instance_valid(_seals):
				_seals.illuminate(e)
			if e.kind=="fireball" and Omg.mod("life"):
				for creature: OmgCreature in Omg.mod("life").list.values():
					if creature.node and creature.pos.distance_squared_to(e.pos)<144.:
						creature.node.acting.ash = .92
			for flock in _flocks:
				flock.startle(e.pos))
	if Omg.mod("hand") != null:
		ev.on("hand_grab", func(e: Dictionary) -> void:
			play("pick", e.pos, 0.9)
			if e.type == "plant":
				burst("earth", e.pos, 1.6)
				burst("leaves", e.pos + Vector3.UP * 3.0, 1.3))
		ev.on("hand_throw", func(e: Dictionary) -> void: play("whoosh", e.pos, clampf(1.3 - e.speed * 0.008, 0.6, 1.3)))
	if Omg.mod("life") != null:
		ev.on("order_refused",func(e: Dictionary) -> void: _answer(e.id,false,e.why))
		ev.on("order_done",func(e: Dictionary) -> void: _answer(e.id,true))
		ev.on("creature_act", func(e: Dictionary) -> void:
			if e.act in ["ask_meal","eat_cattle"]:
				var hero: OmgCreature = Omg.mod("life").list.get(e.id)
				if hero and hero.node: hero.node.acting.satisfied(e.act)
			if e.act=="chase":
				play("brummruf",e.pos,.91,-1.5)
			elif e.act in ["scare", "smash"]:
				play("roar", e.pos, 0.8, 6.0)
			elif e.act in ["dance", "greet", "play", "ask_meal"]:
				play("growl", e.pos, 1.5)
			elif e.act == "eat_tree":
				burst("leaves", e.pos + Vector3.UP * 2.0, 1.4)
			elif e.act == "eat_fish":
				burst("splash", e.pos, 0.9)
			elif e.act == "eat_cattle":
				play("roar", e.pos, 1.2, 2.0)
				burst("dust", e.pos, 1.0)
			elif e.act == "heave":
				burst("dust", e.pos, 0.8))
		ev.on("creature_reward", func(e: Dictionary) -> void:
			var c: OmgCreature = Omg.mod("life").list.get(e.id)
			if c != null and e.amount < 0.0:
				var world := _root
				get_tree().create_timer(preload("res://modules/fx/bond.gd").IMPACT).timeout.connect(func() -> void:
					if is_instance_valid(world) and world==_root:
						play("hurt", c.pos, .7)
						play("slam", c.pos, 1.2))
			elif c != null and _ready_for("purr", 0.9):
				play("growl", c.pos, 1.7)
				burst("heal", c.pos + Vector3.UP * 2.6 * c.made, 0.5))


func _depart(e: Dictionary) -> void:
	if not _grove: return
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.get(e.id)
	if not c: return
	heritage[e.id] = Vector2(c.genome.get_("pattern"),c.genome.get_("horn"))
	_grove.depart(c,life.book[e.id])
	_theme("myth_kinfarewell",e.pos)


func _pair(e: Dictionary) -> void:
	_theme("myth_pair",e.pos)


## Kurze Motive laufen über den Musikregler und behalten ihre Tonhöhe.
func _theme(key: String,pos: Vector3) -> void:
	if not _grove or not _names.has(key): return
	var eye := get_viewport().get_camera_3d()
	if eye and eye.global_position.distance_to(pos) > 160.0: return
	if not _motif:
		_motif = AudioStreamPlayer.new()
		_motif.bus = "Music"
		_root.add_child(_motif)
	if _motif.playing and (key == "myth_pair" or _motif.stream == _sound(key)): return
	_motif.stream = _sample(key)
	_motif.volume_db = -6.5
	_motif.play()


func young_or_tired(key: String,pos: Vector3) -> void:
	if _grove and _ready_for(key,7.0):
		play(key,pos,1.0,-7.0)


func _answer(id: int, done: bool, why := "") -> void:
	var c: OmgCreature = Omg.mod("life").list.get(id)
	if c!=null and c.node!=null:
		c.node.acting.answer(done,why)


func _shaped(e: Dictionary) -> void:
	if not _seals or Omg.config.get_value("access/reduced_motion") or not _ready_for("soil",.15):
		return
	if e.tool=="pond":
		burst("splash",e.pos,.75)
	else:
		burst("dust",e.pos,.69)
		if e.tool not in ["smooth","sand","road"]:
			burst("leaves" if e.tool=="meadow" else "earth",e.pos+Vector3.UP*.15,.64)


func _used(e: Dictionary) -> void:
	if not _seals:
		return
	match e.use:
		"offer": _seals.mark(e.pos,4.,Color("ffd563"),6,.42)
		"force": _seals.mark(e.pos,5.,Color("ff471c"),5,.48)
		"ask": _seals.mark(e.pos,5.,Color("a58ada"),3,.38)
		"awe": _seals.mark(e.pos,9.,Color("74baff"),6,.34)
		"show":
			_seals.mark(e.pos,8.,Color("f9a136"),7,.45)
			_audience(e.pos)


func _audience(pos: Vector3) -> void:
	play("myth_stands",pos,1.,-7.)
	play("myth_children",pos,1.,-13.)


func _town_wave(e: Dictionary, what: String) -> void:
	var towns := Omg.mod("settlement")
	if not _seals or not towns:
		return
	var town: Dictionary = towns.town(e.town)
	if not town.is_empty():
		if what=="converted":
			_seals.mark(town.center,61.,Color("ff612a") if e.god==1 else Color("ffcd51"),1,.29)
		else:
			if what=="family_walk":
				if _walkers: _walkers.follow(e,town)
				return
			_seals.mark(town.center,16.,Color("c4e7ff"),7,.43)


func _thrown(_who: int, thing: OmgThing, speed: float) -> void:
	if not _seals or speed<=6. or not is_instance_valid(thing) or Omg.config.get_value("access/reduced_motion"):
		return
	var fire := thing.kind=="fireball"
	var trail := _particles("spark" if fire else "magic")
	trail.one_shot = false
	trail.local_coords = false
	trail.explosiveness = 0.
	trail.lifetime = .56 if fire else .27
	trail.amount = 58 if fire else 21
	trail.visibility_aabb = AABB(-Vector3.ONE*52.,Vector3.ONE*104.)
	var m := trail.process_material as ParticleProcessMaterial
	m.initial_velocity_min = .32
	m.initial_velocity_max = 2.
	m.emission_sphere_radius = .38 if fire else .1
	m.color = Color.WHITE if fire else Omg.look.color("glow")
	if fire:
		# Die Glut sitzt dicht hinter dem Kern und kühlt bis zum Schweifende ab.
		var q := trail.draw_pass_1 as QuadMesh
		q.size = Vector2.ONE*1.35
		m.gravity = Vector3(.28,1.8,0.)
		m.scale_min = .6
		m.scale_max = 1.24
		var curve := Curve.new()
		curve.add_point(Vector2(0.,1.))
		curve.add_point(Vector2(.62,.44))
		curve.add_point(Vector2(1.,.04))
		var scale_tex := CurveTexture.new()
		scale_tex.curve = curve
		m.scale_curve = scale_tex
		var ramp := m.color_ramp as GradientTexture1D
		ramp.gradient.offsets = PackedFloat32Array([0.,.26,.71,1.])
		ramp.gradient.colors = PackedColorArray([Color(1.64,.63,.04,.84),Color(1.3,.19,.02,.69),Color(.82,.044,.014,.61),Color(.25,.02,.02,0.)])
	thing.add_child(trail)
	trail.emitting = true
	var t := trail.create_tween()
	t.tween_interval(2.4 if fire else .49)
	t.tween_callback(trail.set_emitting.bind(false))
	t.tween_interval(trail.lifetime)
	t.tween_callback(trail.queue_free)


func world_begin(_p: Dictionary) -> void:
	_root = Node3D.new()
	_root.name = "Fx"
	add_child(_root)
	if Omg.mod("terrain") != null and DisplayServer.get_name() != "headless":
		preload("res://modules/fx/bolt.gd").prepare()
		preload("res://modules/fx/downpour.gd").prepare()
		_seals = OmgSeals.new()
		_root.add_child(_seals)
		if Omg.mod("life"):
			_grove = preload("res://modules/fx/grove.gd").new()
			_root.add_child(_grove)
		_walkers=preload("res://modules/fx/wayfarers.gd").new()
		_root.add_child(_walkers)
		_root.add_child(preload("res://modules/fx/homestead.gd").new(_material(false,false)))
		_root.add_child(preload("res://modules/fx/watch.gd").new())
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.unit_size = 22.0
		p.max_distance = 900.0
		p.attenuation_filter_cutoff_hz = 9000.0
		_root.add_child(p)
		_voices.append(p)
	for i in FIRES:
		_fires.append(_flame())
	for l in ["amb_day", "amb_night", "amb_water", "rain_loop"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambient"
		p.stream = _sound(l)
		p.stream.loop = true
		p.volume_db = -60.0
		_root.add_child(p)
		p.play()
		_loops[l] = p
	var t := Omg.mod("things")
	if t != null and not t.hit.is_connected(_on_hit):
		t.hit.connect(_on_hit)
		t.splash.connect(func(x: OmgThing, at: Vector3, speed: float) -> void:
			burst("splash", at, clampf(pow(x.mass, 0.33) * 0.18, 0.4, 3.5))
			play("splash", at, clampf(1.4 - pow(x.mass, 0.3) * 0.04, 0.6, 1.4), clampf(speed * 0.4, 0.0, 6.0)))
	var b := Omg.mod("structures")
	if b != null and not b.broke.is_connected(_on_broke):
		b.broke.connect(_on_broke)
		b.finished.connect(func(id: int) -> void:
			play("done", b.list[id].at.origin)
			burst("magic", b.list[id].at.origin + Vector3.UP * 2.0, 3.0))


func world_ready() -> void:
	if _seals:
		_market.call_deferred(_root)
		_warm.call_deferred(_root)


## Erstes Binden der neuen Renderpipelines in die Ladephase legen. Die
## unsichtbaren Probestücke erzeugen weder Ereignisse noch Spielobjekte.
func _warm(world: Node3D) -> void:
	if not is_instance_valid(world) or world!=_root or not Omg.mod("miracles"):
		return
	var rain := preload("res://modules/fx/downpour.gd").new(3.)
	var flash := preload("res://modules/fx/bolt.gd").new()
	# Kleine Ogg-Dateien auch nach dem Ende einer Stimme im Speicher halten.
	# Besonders die Einschläge sollen keine Datei im Physiktakt laden.
	for group in _names.values():
		for sound in group:
			if not _sounds.has(sound): _sound(sound)
	_seals.prepare_signs()
	var seal := MeshInstance3D.new()
	seal.mesh = _seals._mesh
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seal.set_instance_shader_parameter("age",1.)
	var at: Vector3 = Omg.mod("terrain").place("village")
	rain.set_instance_shader_parameter("opacity",0.)
	flash.set_instance_shader_parameter("pulse",0.)
	# Ein Einsturz löst in einem Takt viele Treffer aus. Emitter und Materialien
	# schon beim Laden anlegen, statt sie im ersten Treffer zu erzeugen.
	for kind in BURSTS:
		var pool: Array = []
		for i in (5 if kind in ["dust","rubble","chips","splinters","spark","magic","smoke"] else 2):
			var emitter := _particles(kind)
			world.add_child(emitter)
			pool.append(emitter)
			# Ein ruhender Emitter belegt noch keine Pipeline. Pro Material
			# einmal transparent zeichnen und anschließend normal wiederverwenden.
			if i==0:
				emitter.position = at+Vector3.UP*2.
				emitter.process_material.color = Color.TRANSPARENT
				emitter.restart()
		_cache[kind] = pool
	var fibers := MultiMeshInstance3D.new()
	fibers.multimesh = _seals._swarm
	fibers.set_instance_shader_parameter("age",0.)
	fibers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Die erste Nahrung erzeugt einzelne Beerensträucher. Beim Kartenaufbau
	# erscheinen die Pflanzen hingegen in Gruppen mit einer anderen Pipeline.
	var probes := [rain,flash,fibers,seal]
	var flora := Omg.mod("flora")
	if flora:
		var berry: int = flora.kinds.find("berry")
		if berry>=0:
			for lod in 3:
				var bush: Mesh = flora.mesh(berry,lod)
				if not bush: continue
				var sample := MeshInstance3D.new()
				sample.mesh = bush
				sample.scale = Vector3.ONE*.005
				probes.append(sample)
	# Einschläge lösen Wand- und Dachteile aus den Instanzgruppen. Auch die
	# Einzelvariante ihrer Materialien und Schatten beim Laden einmal zeichnen.
	var structures := Omg.mod("structures")
	if structures:
		for kind in ["timber_wall","timber_slope","timber_window","timber_door","stone_wall","timber_found","decor_barrel"]:
			var part: Mesh = structures._meshes.get(kind)
			if not part: continue
			var sample := MeshInstance3D.new()
			sample.mesh = part
			sample.scale = Vector3.ONE*.005
			probes.append(sample)
	flash._lamp.light_energy = .001
	for probe in probes:
		probe.position = at+Vector3.UP*2.
		world.add_child(probe)
	await RenderingServer.frame_post_draw
	if is_instance_valid(world) and world==_root:
		for probe in probes: probe.queue_free()


func _market(world: Node3D) -> void:
	if not is_instance_valid(world) or world!=_root:
		return
	OmgMaterials.named("bark").set_shader_parameter("bark",true)
	if Omg.mod("things") and Omg.mod("life"): world.add_child(preload("res://modules/fx/brood.gd").new())
	if Omg.mod("structures") and Omg.mod("life"): world.add_child(preload("res://modules/fx/fodder.gd").new())
	world.add_child(preload("res://modules/fx/tracks.gd").new())
	world.add_child(preload("res://modules/fx/shoal.gd").new())
	world.add_child(preload("res://modules/fx/fireflies.gd").new())
	var climb := preload("res://modules/fx/climb.gd").new()
	climb.name = "Climb"
	world.add_child(climb)
	world.add_child(preload("res://modules/fx/bluff.gd").new())
	var town := Omg.mod("settlement")
	if town and not town.towns.is_empty():
		world.add_child(preload("res://modules/fx/standards.gd").new())
		world.add_child(preload("res://modules/fx/eyrie.gd").new())
		world.add_child(preload("res://modules/fx/square.gd").new())
		world.add_child(preload("res://modules/fx/verge.gd").new())
		world.add_child(preload("res://modules/fx/lamplight.gd").new())
		if Omg.mod("faith"):
			world.add_child(preload("res://modules/fx/blackhand.gd").new())
			world.add_child(preload("res://modules/fx/accord.gd").new())
		var ridge := preload("res://modules/fx/horizon.gd").new()
		_root.add_child(ridge)
		ridge.raise_at(town.towns[0].center)
		var hills := preload("res://modules/fx/hillside.gd").new()
		_root.add_child(hills)
		hills.populate()
		for t in town.towns:
			var flock := preload("res://modules/fx/hens.gd").new()
			_root.add_child(flock)
			flock.populate(t.center,Omg.mod("terrain"))
			if not flock.is_queued_for_deletion():
				_flocks.append(flock)
			var pasture := preload("res://modules/fx/meadow.gd").new()
			_root.add_child(pasture)
			pasture.populate(t.center)
			_flocks.append(pasture)
		var play := preload("res://modules/fx/play.gd").new()
		world.add_child(play)
		play.populate(town.towns[0].center)


func _holiday(e: Dictionary) -> void:
	if not _seals or is_instance_valid(_feasts.get(e.town)): return
	var town: Dictionary=Omg.mod("settlement").town(e.town)
	var mist: bool=town.get("folk","vale")=="mist"
	var build:=Omg.mod("structures")
	if not build: return
	if e.tone>=0:
		for id in build.near(e.pos,9.):
			var b: Object=build.list[id]
			if b.done and b.town==e.town and b.kind=="plaza" and b.at.origin.distance_to(e.pos)<8.:
				_feasts[e.town]=festival(b.at.origin,mist,"well")
				festival(b.at*Vector3(0,0,-5),mist,"music")
				return
	_feasts[e.town]=festival(e.pos,mist,"ward" if e.tone<0 else "feast")


func festival(at: Vector3,mist: bool,mode: String,flat:=false) -> Node3D:
	if not _seals or not Omg.mod("structures"): return null
	var group:=preload("res://modules/fx/fair.gd").new()
	_root.add_child(group)
	group.begin(at,mist,mode,flat)
	if mode in ["wash","brush"]:
		play("myth_"+("bath" if mode=="wash" else "brush"),at,1.,-6.)
	return group


func cave_dust(lair: Node3D) -> MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var puff:=QuadMesh.new()
	puff.size=Vector2.ONE*.119
	mm.mesh=puff
	mm.instance_count=39
	for j in mm.instance_count:
		mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3(2.42*cos(j*2.41),.065,1.3+1.6*sin(j*2.18))))
	var dust:=MultiMeshInstance3D.new()
	dust.multimesh=mm
	dust.custom_aabb=AABB(Vector3(-3,-.25,-1),Vector3(6,5,5))
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.visibility_range_end=160.
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://modules/fx/dust.gdshader")
	glow.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	dust.material_override=glow
	lair.add_child(dust)
	return dust


func world_end() -> void:
	_motif = null
	_grove = null
	heritage.clear()
	_feasts.clear()
	_next_lair=.0
	_dust=null
	_flocks.clear()
	_cache.clear()
	_surfaces.clear()
	_voices.clear()
	_fires.clear()
	_plinths.clear()
	_loops.clear()
	_seals = null
	_walkers = null
	_root.queue_free()
	_root = null


func _volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


func _ready_for(key: String, gap: float) -> bool:
	if _time - float(_last.get(key, -99.0)) < gap:
		return false
	_last[key] = _time
	return true


# ---------------------------------------------------------------- Klang

func _sound(file: String) -> AudioStream:
	if not _sounds.has(file):
		_sounds[file] = load("res://assets/sfx/%s.%s" % [file, _ext[file]])
	return _sounds[file]


func _sample(kind: String) -> AudioStream:
	var names: Array = _names[kind]
	return _sound(names[_sound_rng.randi_range(0,names.size()-1)])


## Klang am Ort. `kind` ohne Nummer wählt eine zufällige Aufnahme.
func play(kind: String, at: Vector3, pitch := 1.0, gain := 0.0) -> void:
	if _voices.is_empty() or not _names.has(kind) or not _ready_for("s" + kind, 0.05):
		return
	var v: AudioStreamPlayer3D = _voices.pop_front()
	_voices.append(v)
	v.stream = _sample(kind)
	v.position = at
	v.pitch_scale = clampf(pitch * _sound_rng.randf_range(0.93, 1.07), 0.3, 3.0)
	v.volume_db = gain
	v.play()


## Klang ohne Ort, für Oberfläche und Meldungen.
func ui(kind: String, gain := -6.0) -> void:
	if not _names.has(kind):
		return
	var v: AudioStreamPlayer = _flat.pop_front()
	_flat.append(v)
	v.stream = _sample(kind)
	v.volume_db = gain
	v.play()


## Weicher Wechsel des Musikstücks.
## Hält alle Klänge an; vor dem Beenden nötig, sonst bleibt der Ton im Speicher hängen.
func silence() -> void:
	for p in find_children("*", "AudioStreamPlayer", true, false) + find_children("*", "AudioStreamPlayer3D", true, false):
		p.stop()
		p.stream = null
	_track = ""


func music(track: String) -> void:
	if track == _track:
		return
	_track = track
	_music.reverse()
	if track != "":
		_music[0].stream = load("res://assets/music/%s.ogg" % track)
		_music[0].stream.loop = true
		_music[0].volume_db = -40.0
		_music[0].play()


# ---------------------------------------------------------------- Teilchen

func _soft(rough: float) -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.frequency = 0.05
	n.fractal_octaves = 4
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			if rough > 0.0:
				a = clampf(a * (1.0 + n.get_noise_2d(x, y) * 1.6) - rough * d * 0.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _material(glow: bool, solid: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot if glow or solid else _puff
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	if solid:
		m.albedo_texture = null
	else:
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.8
	return m


func _particles(kind: String) -> GPUParticles3D:
	var b: Array = BURSTS[kind]
	var p := GPUParticles3D.new()
	p.amount = b[0]
	p.lifetime = b[1]
	p.one_shot = true
	p.explosiveness = 0.92
	p.emitting = false
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.6
	m.direction = Vector3.UP
	m.spread = b[8]
	m.initial_velocity_min = b[2] * 0.35
	m.initial_velocity_max = b[2]
	m.gravity = Vector3(0, -b[6], 0)
	m.damping_min = b[9] * 0.6
	m.damping_max = b[9]
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	var g := Gradient.new()
	g.set_color(0, b[4])
	g.set_color(1, b[5])
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	ramp.use_hdr = true
	m.color_ramp = ramp
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * b[3]
	if kind in ["splinters", "chips"]:
		q.size = Vector2(b[3] * (2.6 if kind == "splinters" else 1.0), b[3])
	var solid := kind in ["splinters","chips"]
	var key := 2 if solid else int(b[7])
	if not _surfaces.has(key):
		_surfaces[key] = _material(b[7],solid)
	q.material = _surfaces[key]
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Einmaliger Ausbruch. Teilchenknoten werden wiederverwendet.
func burst(kind: String, at: Vector3, scale := 1.0, tint := Color.WHITE) -> void:
	if _root == null or not is_instance_valid(_root):
		return
	if kind == "magic" and _grove and _grove.replaces_flash(at): return
	var pool: Array = _cache.get_or_add(kind, [])
	var p: GPUParticles3D
	if not pool.is_empty() and (pool.size()>=5 or not pool[0].emitting):
		p = pool.pop_front()
	else:
		p = _particles(kind)
		_root.add_child(p)
	pool.append(p)
	_cache[kind] = pool
	p.global_position = at
	p.scale = Vector3.ONE * scale
	(p.process_material as ParticleProcessMaterial).color = tint
	p.restart()


func _flame() -> Node3D:
	var n := Node3D.new()
	_root.add_child(n)
	for k in 2:
		var p := GPUParticles3D.new()
		p.amount = 36 if k == 0 else 16
		p.lifetime = 1.0 if k == 0 else 4.0
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 26, 16))
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = .54 if k==0 else .87
		m.direction = Vector3.UP
		m.spread = 14.0
		m.initial_velocity_min = 1.6
		m.initial_velocity_max = 3.6
		m.gravity = Vector3(0.4, 2.2, 0.2)
		m.angle_min = -24. if k==0 else -180.
		m.angle_max = 24. if k==0 else 180.
		m.scale_min = 0.7
		m.scale_max = 1.5
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.55, 1.0])
		g.colors = PackedColorArray([Color(3.2, 1.7, 0.5, 0), Color(3.4, 1.5, 0.35, 0.8), Color(1.9, 0.45, 0.08, 0.6), Color(0.5, 0.06, 0.02, 0)] if k == 0 else [Color(0.1, 0.09, 0.08, 0), Color(0.12, 0.11, 0.1, 0.5), Color(0.22, 0.21, 0.2, 0.3), Color(0.35, 0.34, 0.33, 0)])
		var ramp := GradientTexture1D.new()
		ramp.gradient = g
		ramp.use_hdr = true
		m.color_ramp = ramp
		p.process_material = m
		var q := QuadMesh.new()
		q.size = Vector2(.88,2.4) if k==0 else Vector2.ONE*3.4
		q.material = _material(k == 0, false)
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		n.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.omni_range = 16.0
	l.light_energy = 0.0
	n.add_child(l)
	return n


# ---------------------------------------------------------------- Anlässe

func _on_hit(t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if energy < 0.15:
		return
	var s := clampf(pow(energy, 0.3) * 0.7, 0.3, 4.0)
	if energy > 0.8 and _ready_for("dust", 0.04):
		burst("dust", at, s)
	var stone: bool = t.kind == "plant" and t.data.kind.begins_with("rock") or t.kind == "piece" and t.data.style in ["stone", "marble"]
	play("slam" if energy > 25.0 else ("thud" if stone or t.kind == "person" else "planks"), at, clampf(1.25 - s * 0.12, 0.6, 1.3), clampf(linear_to_db(s * 0.5), -16.0, 5.0))
	if energy > 60.0:
		Omg.mod("camera").shake(clampf(energy / 900.0, 0.05, 0.6))


func _on_broke(_id: int, at: Vector3, material: String, count: int) -> void:
	var s := clampf(0.7 + count * 0.12, 0.7, 2.8)
	burst("rubble" if material == "stone" else "dust", at, s)
	burst("chips" if material == "stone" else "splinters", at, clampf(s, 0.8, 1.6))
	play("rockbreak" if material == "stone" else "woodbreak", at, 1.0, 2.0)
	if count > 5:
		if _seals and not Omg.config.get_value("access/reduced_motion") and _ready_for("wall",.33):
			for i in 3:
				var p := at+Vector3(cos(i*2.094),0.,sin(i*2.094))*s
				p.y = Omg.mod("terrain").height(p.x,p.z)+.28
				burst("dust",p,s*.72)
		play("rubble" if material == "stone" else "planks", at, 0.9, 3.0)


func _process(delta: float) -> void:
	_time += delta
	for i in 2:
		var goal := (-11.0 if _motif and _motif.playing else -3.0) if i == 0 and _track != "" else -60.0
		_music[i].volume_db = move_toward(_music[i].volume_db, goal, delta * (18.0 if i == 0 else 14.0))
		if _music[i].playing and _music[i].volume_db <= -59.0:
			_music[i].stop()
	if _root == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sky := Omg.mod("sky")
	if _seals and _time>=_next_lair:
		_next_lair=_time+.72
		var life:=Omg.mod("life")
		if is_instance_valid(_dust):
			_dust.material_override.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
		elif life and is_instance_valid(life._lair):
			_dust=cave_dust(life._lair)
	var high: float = cam.global_position.y - Omg.mod("terrain").height(cam.global_position.x, cam.global_position.z)
	var near := clampf(1.0 - high / 420.0, 0.1, 1.0)
	var night: float = sky.night if sky != null else 0.0
	var rain: float = sky.rain if sky != null else 0.0
	for l in [["amb_day", (1.0 - night) * near * (1.0 - rain * 0.7)], ["amb_night", night * near], ["rain_loop", rain*(1.-sky.snow_cover) if sky else rain], ["amb_water", _water(cam.global_position) * near * near * 0.3]]:
		_loops[l[0]].volume_db = lerpf(_loops[l[0]].volume_db, linear_to_db(maxf(l[1], 0.001)), 1.0 - exp(-delta * 2.0))
	_steps -= delta
	if _steps <= 0.0:
		_steps = 0.4
		_update_fires(cam.global_position)


func _water(p: Vector3) -> float:
	var best := 1e9
	var river: Array = Omg.mod("terrain").info.river
	for i in range(0, river.size(), 4):
		best = minf(best, Vector3(river[i][0], river[i][2], river[i][1]).distance_to(p))
	var share := clampf(1.0 - best / 110.0, 0.0, 1.0)
	return share * share


## Verteilt die Flammenknoten auf die nächsten Brände.
## Tempelstufen können über dem Gelände liegen. Nur die Zeichnung der
## Schale und ihr Licht anheben. Ziel, Physik und Fundamente bleiben gleich.
func _bowl(build: OmgModule, b: Object) -> Vector3:
	var part: Object = b.pieces[0]
	if not part.draw: return b.at.origin
	var saved: Array = _plinths.get(b.id,[])
	if not saved.is_empty() and saved[0]==part.draw and saved[1]==build.list.size() and (saved[2]==null or saved[2].whole):
		return saved[3]
	var point: Vector3 = b.at.origin
	var base: Object
	for id in build.near(point,1.):
		var other: Object = build.list[id]
		if not other.done or other.kind!="temple": continue
		for p in other.pieces:
			if not p.whole or not p.type.ends_with("_found"): continue
			var local: Vector3 = p.xf.affine_inverse()*point
			var box: AABB = build.box(p.type)
			if not Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.06).has_point(Vector2(local.x,local.z)): continue
			var top: float = p.xf.origin.y+box.end.y
			if top>point.y:
				point.y = top
				base = p
	var xf: Transform3D = part.xf
	xf.origin = point
	build.draw.set_xform(part.draw,xf)
	_plinths[b.id] = [part.draw,build.list.size(),base,point]
	return point


func _update_fires(eye: Vector3) -> void:
	var spots: Array = []
	var flora := Omg.mod("flora")
	if flora != null:
		for id in flora.fires:
			spots.append([flora.pos[id] + Vector3.UP * flora.size[id] * 3.0, 1.6])
	var build := Omg.mod("structures")
	if build != null:
		for id in build.list:
			var b: Object = build.list[id]
			if b.fire > 0.05:
				for k in 1 + int(b.fire * 2.5):
					var q: Object = b.pieces[(k * 17 + 5) % b.pieces.size()]
					if q.whole:
						spots.append([q.xf.origin + Vector3.UP * 0.14, 0.8 + b.fire])
			elif b.kind in ["brazier", "campfire"] and b.done:
				# Das sichtbare Feuer sitzt direkt auf den Kohlen des Modells.
				# Nur in der Nähe braucht es ein kleines Licht.
				var at: Vector3 = _bowl(build,b) if b.kind=="brazier" else b.at.origin
				if at.distance_squared_to(eye)<42.*42.:
					spots.append([at+Vector3.UP*(1.09 if b.kind=="brazier" else .45),.28])
	var things := Omg.mod("things")
	if things != null:
		for t in things.list:
			if is_instance_valid(t) and t.burning > 0.0:
				spots.append([t.global_position, 1.0])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(eye) < b[0].distance_squared_to(eye))
	for i in FIRES:
		var n: Node3D = _fires[i]
		var on := i < spots.size()
		if on:
			n.global_position = spots[i][0]
			n.scale = Vector3.ONE * spots[i][1]
		var bonfire: bool = on and spots[i][1]<.5
		n.get_child(0).emitting = on and not bonfire
		n.get_child(1).emitting = on and not bonfire
		var lamp: OmniLight3D = n.get_child(2)
		lamp.omni_range = 3.2 if bonfire else 16.
		lamp.light_energy = (.68 if bonfire else 2.6*spots[i][1]) if on else 0.

extends OmgModule
## Entwicklerwerkzeuge (F10): Konsole, Inspektoren und Editoren. Weitere Tafeln und
## Befehle melden Module über `Omg.tools` an; hier stehen nur die allgemeinen.

var layer: CanvasLayer
var root: PanelContainer
var tabs: TabContainer
var _live: Array = []                   ## [Control, Callable, Abstand, Rest]
var _out: RichTextLabel


func setup() -> void:
	var t := Omg.tools
	for p in [["console", "core"], ["events", "core"], ["speed", "core"], ["modules", "core"], ["language", "core"], ["world", "world"], ["people", "life"], ["creature", "life"], ["alignment", "world"], ["advisors", "story"], ["yards", "life"], ["chronicle", "story"], ["customs", "story"], ["mishaps", "story"]]:
		t.add_panel(p[0], "devtools." + p[0], "devtools.group." + p[1], Callable(self, "_build_" + p[0]))
	t.add_command("help", "devtools.help", func(_a: Array) -> String:
		var names: Array = t.commands.keys()
		names.sort()
		return "\n".join(PackedStringArray(names.map(func(n: String) -> String: return "%s  %s" % [n.rpad(10), OmgLoc.t(t.commands[n].help)]))))
	t.add_command("time", "devtools.cmd.time", func(a: Array) -> String:
		if a.size() > 0:
			Omg.mod("sky").hour = clampf(float(a[0]), 0.0, 23.99)
		return "%.1f" % Omg.mod("sky").hour, true)
	t.add_command("speed", "devtools.cmd.speed", func(a: Array) -> String:
		if a.size() > 0:
			Omg.speed = clampf(float(a[0]), 0.0, 20.0)
		return str(Omg.speed), true)
	t.add_command("weather", "devtools.cmd.weather", func(a: Array) -> String:
		if a.size() > 0:
			Omg.mod("sky").set_weather(str(a[0]))
		return Omg.mod("sky").weather, true)
	t.add_command("build", "devtools.cmd.build", func(a: Array) -> String:
		var b := Omg.mod("structures")
		if a.is_empty() or not b.info.has(a[0]):
			return " ".join(PackedStringArray(b.info.keys()))
		return "#%d" % b.raise(str(a[0]), _centre(), 0.0, {"style": str(a[1]) if a.size() > 1 else "timber", "done": true}), true)
	t.add_command("plant", "devtools.cmd.plant", func(a: Array) -> String:
		var f := Omg.mod("flora")
		if a.is_empty() or not f.info.has(a[0]):
			return " ".join(PackedStringArray(f.info.keys()))
		return "#%d" % f.plant(str(a[0]), _centre(), 1.0, 1.0), true)
	t.add_command("go", "devtools.cmd.go", func(a: Array) -> String:
		var at: Vector3 = Omg.mod("terrain").place(str(a[0]) if a.size() > 0 else "village")
		Omg.mod("camera").fly(at, 90.0)
		return str(at))
	t.add_command("power", "devtools.cmd.power", func(a: Array) -> String:
		var m := Omg.mod("miracles")
		if a.size() > 0:
			m.power = clampf(float(a[0]), 0.0, m.limit())
		return "%.0f" % m.power, true)
	t.add_command("days", "devtools.cmd.days", func(a: Array) -> String:
		var n := clampi(int(a[0]) if a.size() > 0 else 1, 1, 30)
		var t0 := Time.get_ticks_msec()
		for i in int(n * 720.0 * Omg.SIM_HZ):
			Omg.sim_step()
		return "%d ms" % (Time.get_ticks_msec() - t0), true)


func _centre() -> Vector3:
	var cam := Omg.mod("camera")
	return cam.focus if cam != null else Omg.mod("terrain").place("village")


func world_end() -> void:
	if root != null and root.visible:
		toggle()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode == KEY_F10 and not Omg.world.is_empty():
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if not Omg.authority:
		Omg.events.send("notice", {"key": "core.command.host", "args": {}, "tone": "bad"})
		return
	if root != null and root.visible:
		root.visible = false
		_live.clear()
		tabs.queue_free()
		if Omg.mod("hand") != null and Omg.mod("hand").enabled:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		return
	if layer == null:
		layer = CanvasLayer.new()
		layer.layer = 30
		add_child(layer)
		root = PanelContainer.new()
		root.theme = OmgStyle.get_theme()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.anchor_left = 0.60
		root.anchor_bottom = 0.98
		root.offset_top = 8
		root.offset_right = -8
		layer.add_child(root)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	root.visible = true
	tabs = TabContainer.new()
	tabs.clip_tabs = true
	root.add_child(tabs)
	for id in Omg.tools.panels:
		var p: Dictionary = Omg.tools.panels[id]
		var m := MarginContainer.new()
		m.name = id
		m.add_theme_constant_override("margin_top", 10)
		tabs.add_child(m)
		tabs.set_tab_title(tabs.get_tab_count() - 1, OmgLoc.t(p.title))
		m.add_child(p.build.call())


func _process(delta: float) -> void:
	if root == null or not root.visible:
		return
	for l in _live:
		if is_instance_valid(l[0]) and l[0].is_visible_in_tree():
			l[3] -= delta
			if l[3] <= 0.0:
				l[3] = l[2]
				l[1].call()


# ---------------------------------------------------------------- Bausteine

func _text() -> RichTextLabel:
	var t := RichTextLabel.new()
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.selection_enabled = true
	t.add_theme_font_size_override("normal_font_size", 15)
	return t


func _watch(node: Control, fn: Callable, every := 0.5) -> void:
	_live.append([node, fn, every, 0.0])


func _box() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	return v


func _scroll(inner: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inner)
	return s


func _pair(key: String, field: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := OmgStyle.label(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(field)
	return h


func _slider(from: float, to: float, value: float, fn: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = (to - from) / 200.0
	s.value = value
	s.custom_minimum_size = Vector2(240, 22)
	s.value_changed.connect(fn)
	return s


func _pick(names: Array, title: Callable, fn: Callable) -> OptionButton:
	var o := OptionButton.new()
	for n in names:
		o.add_item(title.call(n))
	o.item_selected.connect(func(i: int) -> void: fn.call(names[i]))
	return o


# ---------------------------------------------------------------- Tafeln

func _build_console() -> Control:
	var v := _box()
	_out = _text()
	_out.scroll_following = true
	for l in Omg.log.lines.slice(-40):
		_out.append_text("[%s] %s\n" % [l.source, l.text])
	v.add_child(_out)
	var e := LineEdit.new()
	OmgLoc.bind(e, "placeholder_text", "devtools.console.hint")
	e.text_submitted.connect(func(t: String) -> void:
		_out.append_text("> %s\n%s\n" % [t, Omg.tools.run(t)])
		e.clear()
		e.grab_focus.call_deferred())
	v.add_child(e)
	return v


func _build_events() -> Control:
	var t := _text()
	_watch(t, func() -> void:
		t.clear()
		for i in range(Omg.events.history.size() - 1, maxi(Omg.events.history.size() - 60, 0) - 1, -1):
			var h: Dictionary = Omg.events.history[i]
			t.append_text("%.1f  [b]%s[/b]  %s\n" % [h.ms / 1000.0, h.event, str(h.data).left(140).replace("[", "(")]))
	return t


func _build_speed() -> Control:
	var t := _text()
	_watch(t, func() -> void:
		var r := RenderingServer
		var out := "FPS %d   CPU %.1f ms   GPU %.1f ms\n" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, r.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())]
		r.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		out += "Draw calls %d   Primitives %.2f M   VRAM %.0f MB   RAM %.0f MB\n\n" % [r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, r.get_rendering_info(r.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0]
		for k in Omg.sim_cost:
			out += "%s %.2f ms\n" % [k.rpad(14), Omg.sim_cost[k] / 1000.0]
		t.text = out)
	return t


func _build_modules() -> Control:
	var t := _text()
	for m in Omg.modules.ordered():
		var d: Dictionary = m.manifest
		t.append_text("[b]%s[/b] %s   %s\n" % [m.id(), d.version, OmgLoc.t(m.id() + ".name") if Omg.loc.has(m.id() + ".name") else ""])
		if not d.get("requires", {}).is_empty():
			t.append_text("    → %s\n" % ", ".join(PackedStringArray(d.requires.keys())))
	for p in Omg.modules.problems:
		t.append_text("! %s\n" % str(p))
	return t


## Vergleicht alle Sprachen: fehlende Schlüssel, abweichende Platzhalter, gleiche Texte.
static func audit() -> Dictionary:
	var tables: Dictionary = Omg.loc.tables
	var all: Dictionary = {}
	for l in tables:
		for k in tables[l]:
			all[k] = true
	var out := {"count": all.size(), "missing": [], "holes": [], "same": []}
	var find := RegEx.create_from_string("\\{[a-z_0-9]+\\}")
	for k in all:
		var marks: Dictionary = {}
		var texts: Dictionary = {}
		for l in tables:
			if not tables[l].has(k):
				out.missing.append([l, k])
				continue
			var m: Array = find.search_all(str(tables[l][k])).map(func(x: RegExMatch) -> String: return x.get_string())
			m.sort()
			marks[str(m)] = true
			texts[str(tables[l][k])] = true
		if marks.size() > 1:
			out.holes.append(k)
		if texts.size() == 1 and tables.size() > 1:
			out.same.append(k)
	return out


func _build_language() -> Control:
	var t := _text()
	var a := audit()
	if a.missing.is_empty() and a.holes.is_empty():
		t.append_text(OmgLoc.t("devtools.lang.ok", {"n": a.count}) + "\n\n")
	for m in a.missing:
		t.append_text(OmgLoc.t("devtools.lang.missing", {"lang": m[0], "key": m[1]}) + "\n")
	for k in a.holes:
		t.append_text(OmgLoc.t("devtools.lang.holes", {"key": k}) + "\n")
	for k in Omg.loc.missing:
		t.append_text(OmgLoc.t("devtools.lang.runtime", {"key": k}) + "\n")
	t.append_text("\n" + OmgLoc.t("devtools.lang.same", {"n": a.same.size()}) + "\n" + ", ".join(PackedStringArray(a.same)))
	return t


func _build_world() -> Control:
	var v := _box()
	var sky := Omg.mod("sky")
	if sky != null:
		v.add_child(_pair("devtools.hour", _slider(0.0, 23.9, sky.hour, func(x: float) -> void: sky.hour = x)))
		v.add_child(_pair("devtools.season", _pick(sky.SEASONS, func(n: String) -> String: return OmgLoc.t("year." + n), func(n: String) -> void: Omg.tools.run("season %d" % sky.SEASONS.find(n)))))
		v.add_child(_pair("devtools.weather", _pick(sky.KINDS.keys(), func(n: String) -> String: return n, func(n: String) -> void: sky.set_weather(n))))
	v.add_child(_pair("devtools.pace", _slider(0.0, 10.0, Omg.speed, func(x: float) -> void: Omg.speed = x)))
	var build := Omg.mod("structures")
	if build != null:
		var want := {"kind": build.info.keys()[0], "style": "timber"}
		v.add_child(_pair("devtools.building", _pick(build.info.keys(), func(n: String) -> String: return OmgLoc.t("structures.kind." + n), func(n: String) -> void: want.kind = n)))
		v.add_child(_pair("devtools.style", _pick(["timber", "wood", "mist", "stone", "marble"], func(n: String) -> String: return n, func(n: String) -> void: want.style = n)))
		v.add_child(OmgStyle.button("devtools.place", func() -> void: Omg.tools.run("build %s %s" % [want.kind, want.style])))
	var flora := Omg.mod("flora")
	if flora != null:
		var what := {"kind": flora.info.keys()[0]}
		v.add_child(_pair("devtools.plant", _pick(flora.info.keys(), func(n: String) -> String: return OmgLoc.t("flora.kind." + n), func(n: String) -> void: what.kind = n)))
		v.add_child(OmgStyle.button("devtools.place", func() -> void: Omg.tools.run("plant " + what.kind)))
	if Omg.mod("wild") != null:
		var herd := {"kind": "deer"}
		v.add_child(_pair("devtools.beasts", _pick(["deer", "wolf"], func(n: String) -> String: return OmgLoc.t("wild.kind." + n), func(n: String) -> void: herd.kind = n)))
		v.add_child(OmgStyle.button("devtools.place", func() -> void: Omg.tools.run("wild %s 6" % herd.kind)))
		v.add_child(OmgStyle.button("devtools.raid", func() -> void: Omg.tools.run("wild raid")))
	return _scroll(v)


func _build_people() -> Control:
	var v := _box()
	var town := Omg.mod("settlement")
	if town == null:
		return v
	var find := LineEdit.new()
	OmgLoc.bind(find, "placeholder_text", "devtools.search")
	v.add_child(find)
	var list := ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	var info := _text()
	info.custom_minimum_size.y = 260
	info.size_flags_vertical = Control.SIZE_FILL
	v.add_child(info)
	var chosen := {"id": 0}
	var fill := func(t: String) -> void:
		list.clear()
		for id in range(1, town.people.count() * 3 + 50):
			if list.item_count >= 200:
				break
			if town.person(id).is_empty():
				continue
			var n: String = town.full_name(id)
			if t == "" or n.to_lower().contains(t.to_lower()):
				list.set_item_metadata(list.add_item(n), id)
	fill.call("")
	find.text_changed.connect(fill)
	list.item_selected.connect(func(i: int) -> void: chosen.id = list.get_item_metadata(i))
	v.add_child(OmgStyle.button("devtools.goto", func() -> void:
		if chosen.id > 0 and not town.person(chosen.id).is_empty():
			Omg.mod("camera").fly(town.person(chosen.id).pos, 18.0)))
	_watch(info, func() -> void:
		var p: Dictionary = town.person(chosen.id) if chosen.id > 0 else {}
		var out := ""
		for k in p:
			if k == "job" or k == "act":
				out += "%s: %s\n" % [k, OmgLoc.t("settlement.%s.%d" % [k, p[k]])]
			elif p[k] is float:
				out += "%s: %.2f\n" % [k, p[k]]
			elif p[k] is PackedFloat32Array:
				out += "%s: %s\n" % [k, ", ".join(PackedStringArray(Array(p[k]).map(func(x: float) -> String: return "%.2f" % x)))]
			else:
				out += "%s: %s\n" % [k, p[k]]
		info.text = out, 0.4)
	return v


func _build_creature() -> Control:
	var v := _box()
	var life := Omg.mod("life")
	if life == null or life.list.is_empty():
		return v
	var ids: Array = life.list.keys()
	var now := {"id": ids[0]}
	var genes := GridContainer.new()
	genes.columns = 3
	genes.add_theme_constant_override("h_separation", 14)
	var fill := func() -> void:
		for c in genes.get_children():
			c.queue_free()
		var c: OmgCreature = life.list[now.id]
		var old := OmgStyle.label("devtools.age", "Small")
		genes.add_child(old)
		var years := OmgStyle.label("", "Small")
		years.text = "%.1f  (%.1f)" % [c.age, c.size()]
		genes.add_child(_slider(0.05, 30.0, c.age, func(x: float) -> void:
			c.age = x
			life.refit(c)
			years.text = "%.1f  (%.1f)" % [x, c.size()]))
		genes.add_child(years)
		genes.add_child(OmgStyle.label("devtools.lived", "Small"))
		var span := OmgStyle.label("", "Small")
		var told := func() -> void: span.text = "%.1f / %.1f, %s" % [OmgKin.years(c), OmgKin.span(c) / OmgKin.year(), OmgLoc.t("life.stage." + OmgKin.stage(c))]
		told.call()
		genes.add_child(_slider(0.0, OmgKin.YEARS * 2.0, OmgKin.years(c), func(x: float) -> void:
			c.lived = x * OmgKin.year()
			told.call()))
		genes.add_child(span)
		for e: Array in [["fat", -1.0], ["might", 0.0], ["wind", 0.0], ["poise", 0.0]]:
			genes.add_child(OmgStyle.label("devtools.body." + e[0], "Small"))
			var shown := OmgStyle.label("", "Small")
			shown.text = "%.2f" % c.get(e[0])
			genes.add_child(_slider(e[1], 1.0, c.get(e[0]), func(x: float) -> void:
				c.set(e[0], x)
				shown.text = "%.2f" % x))
			genes.add_child(shown)
		for g in OmgGenome.order:
			var t: Dictionary = OmgGenome.table[g]
			var i: int = OmgGenome.order.find(g)
			var l := OmgStyle.label("life.gene." + g, "Small")
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			genes.add_child(l)
			var n := OmgStyle.label("", "Small")
			n.text = "%.2f / %.2f" % [c.genome.get_(g), c.genome.hidden(g)]
			genes.add_child(_slider(t.min, t.max, c.genome.get_(g), func(x: float) -> void:
				for s in 2:
					c.genome.value[s][i] = x
				n.text = "%.2f / %.2f" % [x, x]
				if c.node != null:
					c.node.dress(c.genome)))
			genes.add_child(n)
	v.add_child(_pick(ids, func(id: int) -> String: return life.list[id].name, func(id: int) -> void:
		now.id = id
		fill.call()))
	var mind := _text()
	mind.custom_minimum_size.y = 300
	mind.size_flags_vertical = Control.SIZE_FILL
	v.add_child(mind)
	_watch(mind, func() -> void:
		var c: OmgCreature = life.list.get(now.id)
		if c == null:
			return
		var out := "%s   %s   %.0f %%\n" % [OmgLoc.t("life.act." + c.act) if c.act != "" else "–", c.phase, c.health * 100.0]
		for part in [c.mind.need, c.mind.mood]:
			for k in part:
				out += "%s %.2f   " % [k, part[k]]
			out += "\n"
		var s := c.soul
		out += "[b]%s[/b]  %s / %s / %s / %s  %.1f h\n" % [OmgLoc.t("devtools.soul"), s.snack, s.yuck, s.fun, s.collects, s.hour]
		for part in [s.ways, s.dread]:
			for k in part:
				out += "%s %.2f   " % [k, part[k]]
		out += "\n"
		for k in s.friends:
			out += "%s %.2f   " % [s.friends[k][1], s.friends[k][0]]
		out += "\n"
		out += "[b]%s[/b]\n" % OmgLoc.t("devtools.reasons")
		for e in life.explain(now.id, 4):
			out += "%.2f %s: %s\n" % [e.total, e.act, ", ".join(PackedStringArray(e.why))]
		mind.text = out, 0.4)
	mind.bbcode_enabled = true
	var row := HBoxContainer.new()
	row.add_child(OmgStyle.button("devtools.praise", func() -> void: life.praise(now.id, 0.6)))
	row.add_child(OmgStyle.button("devtools.punish", func() -> void: life.praise(now.id, -0.6)))
	row.add_child(OmgStyle.button("devtools.child", func() -> void:
		if ids.size() > 1:
			life.breed(ids[0], ids[1])))
	v.add_child(row)
	row = HBoxContainer.new()
	row.add_child(OmgStyle.button("devtools.know", func() -> void:
		var c: OmgCreature = life.list.get(now.id)
		if c != null:
			for w: String in ["snack", "yuck", "fun", "collects", "hour"] + c.soul.dread.keys().map(func(d: String) -> String: return "dread_" + d) + OmgSoul.WAYS.filter(func(w: String) -> bool: return c.soul.ways[w] > 0.5):
				life.soul.reveal(c, w)))
	row.add_child(OmgStyle.button("devtools.offend", func() -> void:
		if life.list.has(now.id):
			life.soul.offend(life.list[now.id], "unfair")))
	v.add_child(row)
	# Lebenslauf: Regel der Welt, Zusammenbruch, Abschied und eine Beispielfamilie.
	row = HBoxContainer.new()
	row.add_child(OmgStyle.button("devtools.spent", func() -> void:
		if life.list.has(now.id):
			life.kin.collapse(life.list[now.id], "wound")))
	row.add_child(OmgStyle.button("devtools.rested", func() -> void:
		if life.list.has(now.id):
			life.kin.soothe(life.list[now.id], 99.0)))
	row.add_child(OmgStyle.button("devtools.farewell", func() -> void:
		if life.list.has(now.id):
			life.kin.depart(life.list[now.id], "age")))
	row.add_child(OmgStyle.button("devtools.cub", func() -> void:
		var c: OmgCreature = life.list.get(now.id)
		if c != null:
			var o: Dictionary = {"age": 0.1, "mother": c.id if c.female else c.mate, "father": c.mate if c.female else c.id}
			var other: OmgCreature = life.list.get(c.mate)
			life.create(OmgGenome.child(c.genome, other.genome if other != null else OmgGenome.wild(OmgRng.new(Time.get_ticks_usec()), c.genome.kind), OmgRng.new(Time.get_ticks_usec())), c.pos + Vector3(4, 0, 2), o)))
	v.add_child(row)
	row = HBoxContainer.new()
	row.add_child(OmgStyle.label("worlds.mortality", "Small"))
	for i in 3:
		row.add_child(OmgStyle.button("worlds.mortality." + ["eternal", "weary", "mortal"][i], func() -> void: Omg.actions.request("rule", {"key": "mortality", "value": i})))
	v.add_child(row)
	row = HBoxContainer.new()
	for kind: String in OmgGenome.species:
		var b := OmgStyle.button("", func() -> void: life.create(OmgGenome.wild(OmgRng.new(Time.get_ticks_usec()), kind), _centre(), {"name": OmgGenome.species[kind].name}))
		b.text = OmgLoc.t("devtools.wild", {"kind": OmgLoc.t("life.species." + kind)})
		row.add_child(b)
	v.add_child(row)
	v.add_child(OmgStyle.label("devtools.gene.head", "Strong"))
	v.add_child(OmgStyle.label("devtools.gene.note", "Small"))
	fill.call()
	v.add_child(_scroll(genes))
	return v


## Kreaturengebäude: Stufen setzen, Gestalt wechseln, Wettkampf ausrufen.
func _build_yards() -> Control:
	var v := _box()
	var works := Omg.mod("works")
	if works == null:
		return v
	var build := Omg.mod("structures")
	var of := func(kind: String) -> int:
		for id in build.list:
			if build.list[id].kind == kind:
				return id
		return 0
	for k: String in works.info:
		if not works.info[k].has("stages"):
			continue
		var row := HBoxContainer.new()
		for n in [1, 2, 3]:
			var b := OmgStyle.button("", func() -> void: Omg.tools.run("stage %d %s" % [n, k]))
			b.text = str(n)
			row.add_child(b)
		for lean in [["devtools.lean.light", 1], ["devtools.lean.dark", 2]]:
			row.add_child(OmgStyle.button(lean[0], func() -> void:
				if of.call(k) > 0:
					build.dress(of.call(k), lean[1])))
		v.add_child(_pair("structures.kind." + k, row))
	v.add_child(OmgStyle.button("works.use.tourney", func() -> void:
		if of.call("arena") > 0:
			works.use(of.call("arena"), "tourney")))
	var state := _text()
	state.custom_minimum_size.y = 260
	v.add_child(state)
	_watch(state, func() -> void:
		var out := ""
		for id in build.list:
			var b: Object = build.list[id]
			if works.info.get(b.kind, {}).has("stages"):
				out += "%s #%d  %d / %d  %.0f %%  %s\n" % [OmgLoc.t("structures.kind." + b.kind), id, build.grade(id), b.level, build.whole(id) * 100.0, ", ".join(PackedStringArray(works.stages.offers(b.kind, build.grade(id))))]
		state.text = out)
	return _scroll(v)


## Chronik: Beispiele eintragen, Sagen und Feste auslösen, beide Fassungen nebeneinander lesen.
func _build_chronicle() -> Control:
	var v := _box()
	var c := Omg.mod("chronicle")
	if c == null:
		return v
	var row := HBoxContainer.new()
	var pick := {"kind": c.rules.keys()[0]}
	row.add_child(_pick(c.rules.keys(), func(k: String) -> String: return k, func(k: String) -> void: pick.kind = k))
	row.add_child(OmgStyle.button("devtools.chronicle.add", func() -> void: Omg.tools.run("chronicle " + pick.kind)))
	row.add_child(OmgStyle.button("devtools.chronicle.saga", func() -> void: Omg.tools.run("chronicle saga")))
	row.add_child(OmgStyle.button("devtools.chronicle.feast", func() -> void: Omg.tools.run("chronicle fest")))
	v.add_child(row)
	var state := _text()
	v.add_child(state)
	state.bbcode_enabled = true
	_watch(state, func() -> void:
		var out := ""
		for e: Dictionary in c.book().slice(0, 40):
			out += "[b]%s[/b]  %d · %d · %d · %d\n%s\n" % [c.title(e), e.day, e.weight, e.told, e.fest, c.truth(e)]
			if e.told > 0:
				out += "[i]%s[/i]\n" % c.told(e)
		state.text = out, 1.0)
	return v


## Sitten: Feste, Zeichen und Küche jedes Dorfs auslösen und mitlesen.
func _build_customs() -> Control:
	var v := _box()
	var c := Omg.mod("customs")
	if c == null:
		return v
	var town := Omg.mod("settlement")
	var at := {"town": 0}
	v.add_child(_pick(town.towns.map(func(t: Dictionary) -> String: return str(t.id)), func(k: String) -> String: return town.town(int(k)).name, func(k: String) -> void: at.town = int(k)))
	for group: String in ["feasts", "signs"]:
		var row := HFlowContainer.new()
		for f in OmgFolks.names():
			for k: String in OmgFolks.info[f][group]:
				var b := OmgStyle.button("customs.feast." + k if group == "feasts" else "customs.sign.%s.name" % k, func() -> void:
					var t: Dictionary = town.town(at.town)
					if group == "feasts":
						c.begin(t, k)
					elif not c.omens.list.has(t.id):
						c.omens.begin(t, k, int(OmgFolks.info[f].signs[k].tone)))
				row.add_child(b)
		v.add_child(_pair("devtools.customs." + group, row))
	var more := HBoxContainer.new()
	for k: String in ["cook", "build", "learn"]:
		more.add_child(OmgStyle.button("devtools.customs." + k, func() -> void: Omg.tools.run("custom %s - %d" % [k, at.town])))
	v.add_child(more)
	var state := _text()
	state.custom_minimum_size.y = 260
	v.add_child(state)
	_watch(state, func() -> void:
		var out := ""
		for t: Dictionary in town.towns:
			out += "%s\n%s\n%+.3f  %.2f  %s\n\n" % [t.name, c.describe(t.id), c.mood(t.id), c.dread(t.id), ", ".join(PackedStringArray(c.kitchen.past.get(t.id, [])))]
		state.text = out, 0.5)
	return _scroll(v)


## Missverständnisse: Irrtum, Tat und Dorf wählen, auslösen und den Ausgang bestimmen.
func _build_mishaps() -> Control:
	var v := _box()
	var m := Omg.mod("mishaps")
	if m == null:
		return v
	var town := Omg.mod("settlement")
	var at := {"town": 0, "twist": "", "deed": ""}
	v.add_child(_pick(town.towns.map(func(t: Dictionary) -> String: return str(t.id)), func(k: String) -> String: return town.town(int(k)).name, func(k: String) -> void: at.town = int(k)))
	for part: String in ["twist", "deed"]:
		v.add_child(_pair("devtools.mishaps." + part, _pick([""] + m.info[part + "s"].keys(), func(k: String) -> String: return k if k != "" else OmgLoc.t("devtools.mishaps.any"), func(k: String) -> void: at[part] = k)))
	var more := HFlowContainer.new()
	more.add_child(OmgStyle.button("devtools.mishaps.start", func() -> void:
		if m.force(at.twist, at.deed, at.town):
			m.show_now()))
	for k: String in ["true", "taken", "clear"]:
		more.add_child(OmgStyle.button("devtools.mishaps." + k, func() -> void: Omg.tools.run("mishap " + k)))
	v.add_child(more)
	var state := _text()
	state.custom_minimum_size.y = 300
	v.add_child(state)
	_watch(state, func() -> void:
		var out: String = m.describe() + "\n\n"
		for t: Dictionary in town.towns:
			out += "%s  %+.3f\n" % [t.name, m.mood(t.id)]
			for a: Dictionary in m.lore.get(t.id, []):
				out += "· %s\n" % m.line(a, "lore")
		for id: int in m.fame:
			out += "%s: %s\n" % [town.full_name(id), m.line(m.fame[id], "fame")]
		state.text = out, 0.5)
	return _scroll(v)


func _build_alignment() -> Control:
	var v := _box()
	var a := Omg.mod("alignment")
	if a == null:
		return v
	v.add_child(_pair("devtools.look", _slider(-1.0, 1.0, Omg.look.weights.x - Omg.look.weights.z, func(x: float) -> void: a.set_look(x, true))))
	for k in a.axes:
		v.add_child(_pair("devtools.axis." + k, _slider(-1.0, 1.0, a.axes[k], func(x: float) -> void: a.axes[k] = x)))
	return _scroll(v)


## Beraterwerkzeug: Sprecher, Geste und Texte je Anlass bearbeiten, anhören, speichern.
func _build_advisors() -> Control:
	var v := _box()
	var adv := Omg.mod("advisors")
	if adv == null:
		return v
	var now := {"key": adv.lines.keys()[0]}
	var list := _box()
	var gestures: Array = OmgAdvisor.GESTURES.keys()
	var fill := [Callable()]
	fill[0] = func() -> void:
		for c in list.get_children():
			c.queue_free()
		var set_: Array = adv.lines[now.key]
		for i in set_.size():
			var line: Array = set_[i]
			var head := HBoxContainer.new()
			var who := _pick(["good", "bad"], func(n: String) -> String: return OmgLoc.t("advisors." + n), func(n: String) -> void: line[0] = n)
			who.select(0 if line[0] == "good" else 1)
			head.add_child(who)
			var g := _pick(gestures, func(n: String) -> String: return n, func(n: String) -> void: line[1] = n)
			g.select(gestures.find(line[1]))
			head.add_child(g)
			head.add_child(OmgStyle.button("devtools.remove", func() -> void:
				if set_.size() > 1:
					# Texte der folgenden Zeilen rücken nach.
					for l in Omg.loc.tables:
						for j in range(i, set_.size() - 1):
							Omg.loc.tables[l]["advisors.say.%s.%d" % [now.key, j + 1]] = Omg.loc.tables[l].get("advisors.say.%s.%d" % [now.key, j + 2], "")
						Omg.loc.tables[l].erase("advisors.say.%s.%d" % [now.key, set_.size()])
					set_.remove_at(i)
					fill[0].call()))
			list.add_child(head)
			for l in Omg.loc.tables:
				var id := "advisors.say.%s.%d" % [now.key, i + 1]
				var e := LineEdit.new()
				e.text = str(Omg.loc.tables[l].get(id, ""))
				e.text_changed.connect(func(t: String) -> void: Omg.loc.tables[l][id] = t)
				e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var h := HBoxContainer.new()
				var n := OmgStyle.label("", "Small")
				n.text = l
				n.custom_minimum_size.x = 28
				h.add_child(n)
				h.add_child(e)
				list.add_child(h)
	v.add_child(_pair("devtools.topic", _pick(adv.lines.keys(), func(n: String) -> String: return n, func(n: String) -> void:
		now.key = n
		fill[0].call())))
	v.add_child(_scroll(list))
	var note := OmgStyle.label("", "Small")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.add_child(OmgStyle.button("devtools.play", func() -> void:
		adv.enabled = true
		adv.say(now.key, true)))
	row.add_child(OmgStyle.button("devtools.add", func() -> void:
		adv.lines[now.key].append(["bad", "talk"])
		for l in Omg.loc.tables:
			Omg.loc.tables[l]["advisors.say.%s.%d" % [now.key, adv.lines[now.key].size()]] = ""
		fill[0].call()))
	row.add_child(OmgStyle.button("devtools.save", func() -> void: note.text = OmgLoc.t("devtools.saved", {"path": save_advisors()})))
	v.add_child(row)
	v.add_child(note)
	fill[0].call()
	return v


## Im Projekt landen Änderungen direkt in den Moduldateien, im fertigen Spiel im Datenordner.
func save_advisors(force_own := false) -> String:
	var adv := Omg.mod("advisors")
	var texts: Dictionary = {}
	for l in Omg.loc.tables:
		texts[l] = {}
		for k in Omg.loc.tables[l]:
			if k.begins_with("advisors."):
				texts[l][k] = Omg.loc.tables[l][k]
	if not OS.has_feature("template") and not force_own:
		var dir := ProjectSettings.globalize_path("res://modules/advisors")
		_store(dir.path_join("lines.json"), adv.lines)
		Omg.content.reload_base("advisors/lines")
		for l in texts:
			_store(dir.path_join("locale/%s.json" % l), texts[l])
		return dir
	var own := Omg.data_dir().path_join("advisors.json")
	_store(own, {"lines": adv.lines, "texts": texts})
	return own


func _store(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(OmgContent.format(data))

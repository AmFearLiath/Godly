class_name OmgOrderMenu
extends CanvasLayer
## Auftragswahl am Mauszeiger (T): zeigt nur, was zum Ziel unter der Hand passt.
## Bewusst schlicht; die Gestaltung liegt bei der Oberfläche.

const SIGNS := {"menu": "sun", "grow": "stone", "tourney": "star", "grand": "sword", "lead":"paw", "free":"paw", "tie":"paw", "chase":"sword", "hunt":"deer", "hunt_all":"deer", "hunt_spare":"leaf", "rescue": "people", "salvage": "wood", "restore": "sun", "drain": "lightning", "share": "food", "keep": "grab", "settle": "people", "hire": "sword", "bury": "leaf", "grind": "paw", "honour": "star", "topple": "stone", "heave": "stone", "devour": "food", "": "paw", "slim": "leaf", "round": "food", "strong": "sword", "auto": "paw", "mixed": "food", "fruit": "leaf", "honey": "sun", "meat": "deer"}

var _box: PanelContainer
var _list: VBoxContainer
var _open := false


func _ready() -> void:
	layer = 6
	_box = PanelContainer.new()
	_box.theme = preload("res://modules/hud/ornament.gd").skin()
	_box.theme_type_variation = "Card"
	_box.visible = false
	add_child(_box)
	_box.add_to_group("omg_skin")
	preload("res://modules/hud/ornament.gd").inlay(_box)
	_list = VBoxContainer.new()
	_box.add_child(_list)


func open(target: Dictionary, at: Vector2) -> void:
	close()
	var life := Omg.mod("life")
	_mend(target)
	_uses(target)
	_choices(target)
	var kinds: Array[String] = []
	var c: OmgCreature = null
	var hand := Omg.mod("hand")
	var lead: int = hand.bond.leading if hand and hand.bond else 0
	if not life.list.is_empty():
		c = life.closest(target.at) if target.get("type", "") != "creature" else life.list.get(target.id)
		if lead and target.get("type","")!="creature" and life.list.has(lead):
			c = life.list[lead]
		kinds = life.orders.choices(target, c)
	if c == null or kinds.is_empty():
		if _list.get_child_count() > 0:
			_show(at)
		return
	var head := OmgStyle.label("", "Strong")
	head.text = OmgLoc.t("life.orders.head", {"name": c.name})
	_list.add_child(head)
	if lead and target.get("type","")!="creature" and hand:
		_list.add_child(_button("life.orders.tie",func() -> void:
			hand.bond.tie(target.at)
			close()))
	if target.get("type","")=="creature" and hand and hand.bond:
		var tied: bool = c.lead.get("tied",false)
		_list.add_child(_button("life.orders.lead" if c.lead.is_empty() or tied else "life.orders.free",func() -> void:
			hand.bond.toggle(c.id)
			close()))
		if tied:
			_list.add_child(_button("life.orders.free",func() -> void:
				Omg.actions.request("leash_off",{"id":c.id})
				close()))
		_list.add_child(OmgStyle.label("life.orders.training","Small"))
		_pick("life.plan.head", OmgDiet.PLANS, c.plan, "life.plan.", func(p: String) -> void: Omg.actions.request("creature_plan", {"id": c.id, "plan": p}))
	for k in kinds:
		_list.add_child(_button("life.order." + k, func() -> void:
			Omg.actions.request("order", {"creature": c.id, "kind": k, "ref": int(target.get("id", 0)), "at": target.at, "again": Input.is_key_pressed(KEY_SHIFT)})
			close()))
	if c.orders.size() > 0:
		_list.add_child(_button("life.orders.clear", func() -> void:
			Omg.actions.request("order_clear", {"creature": c.id})
			close()))
	_list.add_child(OmgStyle.label("life.orders.hint", "Small"))
	_show(at)


## Liegt etwas in Trümmern, steht der Wiederaufbau ganz oben.
func _mend(target: Dictionary) -> void:
	var mending := Omg.mod("mending")
	var id: int = mending.aimed(target) if mending != null and target.get("type", "") in ["building", "ground", "thing"] else 0
	if id == 0:
		return
	_list.add_child(OmgStyle.label("structures.kind." + str(Omg.mod("structures").list[id].kind), "Strong"))
	_list.add_child(_button("mending.stop" if mending.jobs.has(id) else "mending.menu", func() -> void:
		Omg.actions.request("mend", {"id": id})
		close(), {"n": ceili(mending.cost(id))}))


## Was der Gott mit dem Gebäude unter der Hand selbst tun kann, etwa ein Fest ausrufen.
func _uses(target: Dictionary) -> void:
	var works := Omg.mod("works")
	if works == null or target.get("type", "") != "building":
		return
	var life := Omg.mod("life")
	if life.is_trough(target.id):
		_pick("life.fare.head", ["auto"] + OmgDiet.FARES.keys(), life.fares.get(target.id, "auto"), "life.fare.", func(f: String) -> void: Omg.actions.request("fare", {"id": int(target.id), "fare": f}))
	var to: int = works.stages.next(target.id) if works._town.town(Omg.mod("structures").list[target.id].town).get("god", -1) == 0 else 0
	if to > 0:
		var kind := str(Omg.mod("structures").list[target.id].kind)
		_list.add_child(OmgStyle.label("structures.kind." + kind, "Strong"))
		var price: Array = works.stages.cost(kind, to)
		var b := _button("works.grow", func() -> void:
			Omg.actions.request("work_grow", {"id": int(target.id)})
			close(), {"n": to, "wood": ceili(price[1]), "stone": ceili(price[2])})
		var lack: Array = works.stages.missing(target.id)
		b.disabled = not lack.is_empty()
		_list.add_child(b)
		var l := OmgStyle.label("", "Small")
		l.text = "    " + (OmgLoc.t("works.stage.%s.%d" % [kind, to]) if lack.is_empty() else OmgLoc.t(lack[0], lack[1]))
		_list.add_child(l)
	for u in works.uses(target.id):
		if _list.get_child_count() == 0:
			_list.add_child(OmgStyle.label("structures.kind." + str(Omg.mod("structures").list[target.id].kind), "Strong"))
		var b := _button("works.use." + u, func() -> void:
			if u == "read":
				Omg.mod("life").card.open(target.at)
			else:
				Omg.actions.request("work_use", {"id": int(target.id), "use": u})
			close())
		OmgLoc.bind(b, "tooltip_text", "works.use.%s.tip" % u)
		b.disabled = not u in ["ask", "read"] and not u.begins_with("bless_") and works.wait(target.id) > 0
		_list.add_child(b)


## Eine Wahl aus wenigen Möglichkeiten; die geltende ist gedrückt.
func _pick(head: String, all: Array, now: String, prefix: String, fn: Callable) -> void:
	_list.add_child(OmgStyle.label(head, "Strong"))
	var grid := GridContainer.new()
	grid.columns = 2
	for k: String in all:
		var b := _button(prefix + (k if k != "" else "free"), func() -> void:
			fn.call(k)
			close())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_pressed = k == now
		OmgLoc.bind(b, "tooltip_text", prefix + (k if k != "" else "free") + ".tip")
		grid.add_child(b)
	_list.add_child(grid)


## Bei einem Fund: die gute und die böse Wahl mit ihrem Preis.
func _choices(target: Dictionary) -> void:
	var finds := Omg.mod("finds")
	if finds == null or target.get("type", "") != "find":
		return
	var kind: String = finds.list[target.id].kind
	_list.add_child(OmgStyle.label("finds.kind." + kind, "Strong"))
	for u in finds.uses(target.id):
		var b := _button("finds.use." + u, func() -> void:
			Omg.actions.request("find_use", {"id": int(target.id), "use": u})
			close())
		OmgLoc.bind(b, "tooltip_text", "finds.use.%s.tip" % u)
		_list.add_child(b)
		var price: String = finds.price(kind, u)
		if price != "":
			var l := OmgStyle.label("", "Small")
			l.text = "    " + price
			_list.add_child(l)


func _show(at: Vector2) -> void:
	_box.visible = true
	preload("res://modules/hud/ornament.gd").arrival(_box)
	_open = true
	_box.reset_size()
	var view := get_viewport().get_visible_rect().size
	_box.position = Vector2(clampf(at.x + 18.0, 8.0, view.x - _box.size.x - 8.0), clampf(at.y - _box.size.y * 0.5, 8.0, view.y - _box.size.y - 8.0))


func _button(key: String, fn: Callable, args := {}) -> Button:
	var b := OmgStyle.button(key, fn)
	if not args.is_empty():
		OmgLoc.bind(b, "text", key, args)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	preload("res://modules/hud/ornament.gd").badge(b, SIGNS.get(key.get_slice(".", key.count(".")), key.get_slice(".", key.count("."))))
	return b


func close() -> void:
	_open = false
	_box.visible = false
	for n in _list.get_children():
		n.queue_free()
		_list.remove_child(n)


func _unhandled_input(e: InputEvent) -> void:
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or Omg.world.is_empty():
		if _open:
			close()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_K and hand.bond:
		if hand.bond.leading and e.shift_pressed:
			hand.bond.tie(hand.spot)
		elif hand.bond.leading:
			hand.bond.release()
		elif hand.target.get("type","")=="creature":
			hand.bond.toggle(hand.target.id)
		else:
			return
		close()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_T:
		if _open:
			close()
		else:
			open(hand.target, hand._mouse)
		get_viewport().set_input_as_handled()
	elif _open and (e.is_action_pressed("ui_cancel") or e is InputEventMouseButton and e.pressed):
		close()
		get_viewport().set_input_as_handled()

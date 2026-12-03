extends Control
## Operations base (M8): pick the operation and read its briefing, choose
## the loadout and check the fire team, then deploy. Reports come back here.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const MOVEMENT_PATH := "res://resources/player/default_movement.tres"

var session: BaseSession
var operations: Array[MissionData] = []
var weapons: Array[WeaponData] = []
var selected := 0

var _ops_list: VBoxContainer
var _briefing: Label
var _weapon_list: VBoxContainer
var _loadout_label: Label
var _squad_label: Label
var _log_label: Label
var _deploy_button: Button
var _header: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	BaseSession.end_operation()
	MissionManager.clear_requests()
	session = BaseSession.ensure()
	if session.campaign:
		operations.assign(session.campaign.operations)
	else:
		operations.assign(_load_all("res://resources/missions", "MissionData"))
	weapons.assign(_load_all("res://resources/weapons", "WeaponData"))
	_build()
	if session.operation:
		selected = maxi(operations.find(session.operation), 0)
	select_operation(selected)
	_refresh_loadout()
	_refresh_squad()


func _load_all(dir: String, type_name: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var r := load(dir + "/" + file)
			var scr := r.get_script() as Script if r else null
			if scr and scr.get_global_name() == type_name:
				out.append(r)
	return out


# --- Actions (also used by tests) ------------------------------------------------

func select_operation(i: int) -> void:
	if operations.is_empty():
		return
	selected = clampi(i, 0, operations.size() - 1)
	var m := operations[selected]
	var lines: PackedStringArray = [m.title.to_upper(), "Tipo: " + MissionData.TYPE_NAMES[m.type], "", m.briefing]
	if m.intel != "":
		lines.append_array(["", "Inteligencia: " + m.intel])
	lines.append_array(["", "Objetivos conocidos:"])
	for o in m.objectives:
		if not o.hidden:
			lines.append("  • %s%s" % [o.text, "" if o.primary else " (secundario)"])
	if not session.is_unlocked(m):
		lines.append_array(["", "BLOQUEADA: cumple antes la operación anterior de la campaña."])
	if m.max_civilian_casualties > 0:
		lines.append_array(["", "Reglas: la operación se cancela con %d víctimas civiles." % m.max_civilian_casualties])
	_briefing.text = "\n".join(lines)
	_refresh_operations()


func _refresh_operations() -> void:
	if operations.is_empty():
		return
	for c in _ops_list.get_child_count():
		var b := _ops_list.get_child(c) as Button
		var m := operations[c]
		var mark := "  ✔" if session.completed.has(m.id) else ("" if session.is_unlocked(m) else "  (bloqueada)")
		b.text = m.title + mark
		b.modulate = UiStyle.ACCENT if c == selected else (Color(1, 1, 1, 0.45) if not session.is_unlocked(m) else Color.WHITE)
	if _deploy_button:
		_deploy_button.disabled = not session.is_unlocked(operations[selected])
	if _header and session.campaign:
		var done := 0
		for m in session.campaign.operations:
			if session.completed.has(m.id):
				done += 1
		_header.text = "Campaña: %s · %d/%d operaciones cumplidas%s" % [session.campaign.title, done,
			session.campaign.operations.size(), " · CAMPAÑA COMPLETADA" if session.campaign.is_complete(session.completed) else ""]


func select_weapon(i: int) -> void:
	var l := session.loadout
	session.loadout = Loadout.make(weapons[clampi(i, 0, weapons.size() - 1)], l.magazines, l.bandages)
	_refresh_loadout()


func change_magazines(delta: int) -> void:
	var l := session.loadout
	session.loadout = Loadout.make(l.weapon, l.magazines + delta, l.bandages)
	_refresh_loadout()


func change_bandages(delta: int) -> void:
	var l := session.loadout
	session.loadout = Loadout.make(l.weapon, l.magazines, l.bandages + delta)
	_refresh_loadout()


## Prepares the session for the selected operation; returns its map, or
## "" if the operation is still locked.
func prepare_deploy() -> String:
	var m := operations[selected]
	if not session.is_unlocked(m):
		return ""
	session.deploy(m)
	session.save()
	return m.map


func _deploy() -> void:
	var map := prepare_deploy()
	if map != "":
		get_tree().change_scene_to_file(map)


# --- Panels ----------------------------------------------------------------------

func _refresh_loadout() -> void:
	var l := session.loadout
	var kg := l.weight_kg()
	var mv := load(MOVEMENT_PATH) as MovementConfig
	var ratio := clampf(kg / mv.max_load_kg, 0.0, 1.0)
	var speed_loss := mv.load_speed_penalty * ratio * 100.0
	var w := l.weapon
	_loadout_label.text = "\n".join([
		"%s (%s, %d disparos/min)" % [w.display_name, w.ammo_type, int(w.rpm)],
		w.description,
		"",
		"Cargadores: %d × %d" % [l.magazines, w.magazine_size],
		"Vendas: %d" % l.bandages,
		"",
		"Peso total: %.1f kg (equipo base %.0f kg)" % [kg, Inventory.new().base_gear_kg],
		"Velocidad −%.0f %% · más gasto de estamina" % speed_loss,
	])
	for c in _weapon_list.get_child_count():
		(_weapon_list.get_child(c) as Button).modulate = UiStyle.ACCENT if weapons[c] == w else Color.WHITE


func _refresh_squad() -> void:
	var lines: PackedStringArray = []
	for id: String in session.roster.members:
		var ident := load("res://resources/npc/%s.tres" % id) as NpcIdentity
		var m: Dictionary = session.roster.members[id]
		var st: String = Roster.STATUS_NAMES[m.status]
		if m.status == Roster.Status.WOUNDED:
			st += " (se recupera tras %d operación)" % m.recovery
		lines.append("%s «%s»\n   %s · %s · %d operaciones" % [ident.display_name, ident.callsign,
			NpcIdentity.ROLE_NAMES[ident.role], st, m.operations])
	if not session.new_arrivals.is_empty():
		var names: PackedStringArray = []
		for id in session.new_arrivals:
			names.append((load("res://resources/npc/%s.tres" % id) as NpcIdentity).display_name)
		lines.append("")
		lines.append("Se incorporan de la reserva: " + ", ".join(names))
	var fit := session.roster.available_ids().size()
	lines.append("")
	lines.append("Despliegan: %d de %d" % [fit, session.roster.members.size()])
	_squad_label.text = "\n".join(lines)
	if session.operations_log.is_empty():
		_log_label.text = "Sin operaciones todavía."
	else:
		var last: Dictionary = session.operations_log[-1]
		_log_label.text = "Operaciones: %d (%d cumplidas)\nÚltima: %s — %s · semilla %d" % [
			session.operations_log.size(), session.successes(), last.mission,
			"cumplida" if last.success else "fallida (%s)" % last.failure_reason, last.seed]


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)
	root.add_child(UiStyle.label("BASE DE OPERACIONES · DESTACAMENTO HORIZON", 30, UiStyle.ACCENT))
	_header = UiStyle.label("", 17, Color(1, 1, 1, 0.7))
	root.add_child(_header)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)

	var ops := _panel(cols, "OPERACIONES", 1.4)
	_ops_list = VBoxContainer.new()
	ops.add_child(_ops_list)
	for i in operations.size():
		_ops_list.add_child(UiStyle.button(operations[i].title, select_operation.bind(i)))
	_briefing = _text(ops, 16)

	var gear := _panel(cols, "EQUIPO", 1.0)
	_weapon_list = VBoxContainer.new()
	gear.add_child(_weapon_list)
	for i in weapons.size():
		_weapon_list.add_child(UiStyle.button(weapons[i].display_name, select_weapon.bind(i)))
	var counts := GridContainer.new()
	counts.columns = 3
	gear.add_child(counts)
	counts.add_child(UiStyle.label("Cargadores", 16))
	counts.add_child(UiStyle.button("−", change_magazines.bind(-1)))
	counts.add_child(UiStyle.button("+", change_magazines.bind(1)))
	counts.add_child(UiStyle.label("Vendas", 16))
	counts.add_child(UiStyle.button("−", change_bandages.bind(-1)))
	counts.add_child(UiStyle.button("+", change_bandages.bind(1)))
	_loadout_label = _text(gear, 16)

	var team := _panel(cols, "ESCUADRA", 1.0)
	_squad_label = _text(team, 16)
	team.add_child(UiStyle.label("REGISTRO", 18, UiStyle.ACCENT))
	_log_label = _text(team, 15)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	root.add_child(bar)
	_deploy_button = UiStyle.button("Desplegar", _deploy)
	bar.add_child(_deploy_button)
	_refresh_operations()
	bar.add_child(UiStyle.button("Menú principal", func() -> void: get_tree().change_scene_to_file(MAIN_MENU)))
	_deploy_button.grab_focus.call_deferred()


func _panel(parent: Control, title: String, stretch: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.panel_box())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = stretch
	parent.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	col.add_child(UiStyle.label(title, 20, UiStyle.ACCENT))
	return col


func _text(parent: Control, size: int) -> Label:
	var l := UiStyle.label("", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	parent.add_child(l)
	return l

class_name Squad
extends Node
## The player's fire team. Lives under the player node; adopts the NPCs
## flagged as [member NpcAgent.squad_member] of the player's faction.
## Orders are standing intentions the members' brains weigh against their
## own judgement (a member under fire still takes cover).

signal callout(speaker: String, text: String)
signal changed

enum Order { FOLLOW, HOLD, MOVE_TO, REGROUP }
enum Formation { COLUMN, WEDGE, LINE }
enum Roe { FIRE_AT_WILL, RETURN_FIRE, HOLD_FIRE }

const ORDER_NAMES := ["Seguir", "Mantener posición", "Mover a", "Reagrupar"]
const FORMATION_NAMES := ["Columna", "Cuña", "Línea"]
const ROE_NAMES := ["Fuego libre", "Devolver fuego", "No disparar"]
const CALLOUT_COOLDOWN := 3.0

var order: Order = Order.FOLLOW
var formation: Formation = Formation.WEDGE
var roe: Roe = Roe.FIRE_AT_WILL
var members: Array[NpcAgent] = []
## Where HOLD / MOVE_TO keep the team, and the direction they face there.
var hold_point := Vector3.ZERO
var hold_facing := Vector3.FORWARD
## Set by the "heal" order: the medic goes to the leader.
var heal_requested := false
var clock := 0.0
var _last_attacked := -100.0
var _last_callouts := {}


func _ready() -> void:
	adopt_members.call_deferred()
	var hp := leader().get_node_or_null("HealthComponent")
	if hp:
		hp.attacked.connect(func(_s: Node, _p: Vector3, _d: Vector3) -> void: note_attacked())


func _physics_process(delta: float) -> void:
	clock += delta


func leader() -> Node3D:
	return get_parent() as Node3D


func adopt_members() -> void:
	if not is_inside_tree():
		return
	var session := BaseSession.deployed()
	var available := session.roster.available_ids() if session else PackedStringArray()
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as NpcAgent
		if npc.squad_member and npc.squad == null and npc.identity.faction == Factions.PLAYER_FACTION:
			# Wounded or fallen members stay at the base (M8).
			if session and not available.has(npc.identity.id):
				npc.remove_from_group("npc")
				npc.queue_free()
				continue
			members.append(npc)
			npc.join_squad(self)
	if session:
		_deploy_reserves(available)
	changed.emit()


## Fit roster members the map does not place (reserves who replaced the
## fallen) join next to the leader.
func _deploy_reserves(available: PackedStringArray) -> void:
	var present := {}
	for m in members:
		present[m.identity.id] = true
	for id in available:
		if present.has(id):
			continue
		var npc: NpcAgent = (load("res://scenes/npc/npc.tscn") as PackedScene).instantiate()
		npc.identity = load("res://resources/npc/%s.tres" % id) as NpcIdentity
		npc.name = "Reserve_" + id
		npc.squad_member = true
		leader().get_parent().add_child(npc)
		npc.global_position = leader().global_position + _rotate(slot_offset(formation, members.size()), _leader_forward()) + Vector3(0, 0.05, 0)
		members.append(npc)
		npc.join_squad(self)


func alive_members() -> Array[NpcAgent]:
	var out: Array[NpcAgent] = []
	for m in members:
		if is_instance_valid(m) and not m.is_dead:
			out.append(m)
	return out


# --- Orders ----------------------------------------------------------------------

func order_follow() -> void:
	order = Order.FOLLOW
	changed.emit()


func order_regroup() -> void:
	order = Order.REGROUP
	changed.emit()


## Hold where the team is now, facing where the leader looks.
func order_hold() -> void:
	order = Order.HOLD
	hold_point = leader().global_position
	hold_facing = _leader_forward()
	changed.emit()


func order_move_to(point: Vector3) -> void:
	order = Order.MOVE_TO
	var dir := point - leader().global_position
	dir.y = 0.0
	hold_point = point
	hold_facing = dir.normalized() if dir.length_squared() > 0.01 else _leader_forward()
	changed.emit()


func cycle_formation() -> void:
	formation = ((formation + 1) % Formation.size()) as Formation
	changed.emit()


func cycle_roe() -> void:
	roe = ((roe + 1) % Roe.size()) as Roe
	changed.emit()


func order_heal() -> void:
	heal_requested = true
	changed.emit()


## Executes option [param index] of [constant OrderWheel.OPTIONS].
func order_from_wheel(index: int) -> void:
	match index:
		0:
			order_follow()
		1:
			order_hold()
		2:
			order_move_to(_looked_at_point())
		3:
			order_regroup()
		4:
			cycle_formation()
		5:
			cycle_roe()
		6:
			order_heal()


## Ground point under the leader's crosshair (up to 150 m).
func _looked_at_point() -> Vector3:
	var cam := leader().get("camera") as Camera3D
	if cam == null:
		return leader().global_position
	var from := cam.global_position
	var to := from - cam.global_basis.z * 150.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := leader().get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		var p := from - cam.global_basis.z * 30.0
		return Vector3(p.x, leader().global_position.y, p.z)
	return hit.position


func summary() -> String:
	return "%s · %s · %s" % [ORDER_NAMES[order], FORMATION_NAMES[formation], ROE_NAMES[roe]]


# --- Queries used by member behaviours -------------------------------------------

func is_following() -> bool:
	return order == Order.FOLLOW or order == Order.REGROUP


## World position of [param member]'s slot: around the leader when
## following, around the hold point otherwise.
func slot_for(member: NpcAgent) -> Vector3:
	var idx := maxi(alive_members().find(member), 0)
	var off := slot_offset(formation, idx)
	var anchor := leader().global_position if is_following() else hold_point
	var fwd := _leader_forward() if is_following() else hold_facing
	return anchor + _rotate(off, fwd)


## Direction (world, flat) [param member] should watch from its slot.
func sector_for(member: NpcAgent) -> Vector3:
	var idx := maxi(alive_members().find(member), 0)
	var fwd := _leader_forward() if is_following() else hold_facing
	return _rotate(sector_dir(formation, idx), fwd)


func leader_crouched() -> bool:
	var s: Variant = leader().get("stance")
	return s != null and int(s) != 0


func note_attacked() -> void:
	_last_attacked = clock


func recently_attacked(seconds: float) -> bool:
	return clock - _last_attacked <= seconds


func may_engage() -> bool:
	match roe:
		Roe.HOLD_FIRE:
			return false
		Roe.RETURN_FIRE:
			return recently_attacked(8.0)
	return true


## Radio call shown to the player. Repeated texts are rate limited.
func say(member: NpcAgent, text: String) -> void:
	var key := member.identity.id + text
	if clock - float(_last_callouts.get(key, -100.0)) < CALLOUT_COOLDOWN:
		return
	_last_callouts[key] = clock
	var who := member.identity.callsign if member.identity.callsign != "" else member.identity.display_name
	callout.emit(who, text)


# --- Formation geometry (pure) ---------------------------------------------------

## Offset in the leader's frame: x = right, z = behind (metres).
static func slot_offset(f: Formation, index: int) -> Vector3:
	match f:
		Formation.COLUMN:
			return Vector3(0.6 if index % 2 == 0 else -0.6, 0, 3.0 * (index + 1))
		Formation.LINE:
			var side := 1.0 if index % 2 == 0 else -1.0
			return Vector3(side * 3.5 * ((index >> 1) + 1), 0, 0.5)
	# Wedge: right and left behind the leader, third member as rear guard.
	if index == 2:
		return Vector3(0, 0, 6.0)
	var s := 1.0 if index % 2 == 0 else -1.0
	var row := (index >> 1) + 1
	return Vector3(s * 3.0 * row, 0, 3.0 * row)


## Watch direction in the leader's frame (x = right, z = behind).
static func sector_dir(f: Formation, index: int) -> Vector3:
	if f == Formation.COLUMN:
		return Vector3(1, 0, 0) if index % 2 == 0 else Vector3(-1, 0, 0)
	if index == 2:
		return Vector3(0, 0, 1)  # rear security
	var s := 1.0 if index % 2 == 0 else -1.0
	return Vector3(s, 0, -1).normalized()


func _leader_forward() -> Vector3:
	var f := -leader().global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD


## Leader frame (x right, z behind) to world, given the leader's forward.
static func _rotate(local: Vector3, forward: Vector3) -> Vector3:
	var right := Vector3(-forward.z, 0, forward.x)
	return right * local.x - forward * local.z

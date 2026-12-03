class_name NpcVisual
extends Node3D
## Visual representation of an NPC: a rigged character model driven by an
## AnimationTree. It only *reads* the agent (velocity, crouch, behaviour,
## weapon state, death); the AI never depends on it, so models can change
## without touching the AI. Hit zones stay on HumanoidBody (gameplay).

const UPPER_BODY := ["spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r",
	"upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "weapon", "magazine"]
const AIM_BEHAVIORS := ["Atacar"]

var agent: NpcAgent
var model: Node3D
var tree: AnimationTree
var armed := true
var _skeleton: Skeleton3D
var _last_shot := -100.0
var _aim := 0.0
var _behavior := ""
var _was_reloading := false


## [param scene]: the character glb. [param weapon_id]: WeaponData.id shown in the hands ("" = unarmed).
func setup(npc: NpcAgent, scene: PackedScene, weapon_id: String) -> void:
	agent = npc
	name = "Visual"
	armed = weapon_id != ""
	model = scene.instantiate() as Node3D
	model.rotation.y = PI  # the art pipeline exports characters facing +Z
	add_child(model)
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm.begins_with("Weapon_") or nm.begins_with("Magazine_"):
			mi.visible = armed and nm.ends_with("_" + weapon_id)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return
	for anim_name in player.get_animation_list():
		var a := player.get_animation(anim_name)
		var once := anim_name in ["death", "hit_chest", "hit_head", "rifle_hit", "rifle_reload", "interact"]
		a.loop_mode = Animation.LOOP_NONE if once else Animation.LOOP_LINEAR
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.tree_root = _build_tree()
	tree.active = true
	tree.set("parameters/life/transition_request", "alive")  # a Transition starts with no state
	npc.fired.connect(func(_o: Vector3) -> void: _last_shot = npc.clock)
	npc.behavior_changed.connect(func(_n: NpcAgent, b: String) -> void: _behavior = b)
	npc.died.connect(_on_died)


func _build_tree() -> AnimationNodeBlendTree:
	var p := "rifle_" if armed else ""
	var bt := AnimationNodeBlendTree.new()
	var loco := AnimationNodeBlendSpace1D.new()
	for pt: Array in [[p + "idle", 0.0], [p + "walk", 1.5], [p + "run", 3.4], [p + "sprint", 5.5]]:
		loco.add_blend_point(_clip(pt[0]), pt[1])
	loco.max_space = 6.0
	bt.add_node("loco", loco, Vector2(0, 0))
	var crouch := AnimationNodeBlendSpace1D.new()
	crouch.add_blend_point(_clip(p + "crouch_idle"), 0.0)
	crouch.add_blend_point(_clip(p + "crouch_walk"), 1.4)
	crouch.max_space = 3.0
	bt.add_node("crouch", crouch, Vector2(0, 200))
	var cb := AnimationNodeBlend2.new()
	bt.add_node("crouch_blend", cb, Vector2(250, 100))
	bt.connect_node("crouch_blend", 0, "loco")
	bt.connect_node("crouch_blend", 1, "crouch")
	var last := "crouch_blend"
	if armed:
		bt.add_node("aim_stand", _clip("rifle_aim"), Vector2(0, 400))
		bt.add_node("aim_crouch", _clip("rifle_crouch_aim"), Vector2(0, 500))
		bt.add_node("aim_stand_or_crouch", AnimationNodeBlend2.new(), Vector2(250, 450))
		bt.connect_node("aim_stand_or_crouch", 0, "aim_stand")
		bt.connect_node("aim_stand_or_crouch", 1, "aim_crouch")
		bt.add_node("aim_blend", _upper_blend(), Vector2(500, 150))
		bt.connect_node("aim_blend", 0, last)
		bt.connect_node("aim_blend", 1, "aim_stand_or_crouch")
		last = "aim_blend"
		var reload := AnimationNodeOneShot.new()
		reload.filter_enabled = true
		_filter_upper(reload)
		reload.fadein_time = 0.15
		reload.fadeout_time = 0.2
		bt.add_node("reload_clip", _clip("rifle_reload"), Vector2(500, 350))
		bt.add_node("reload", reload, Vector2(750, 150))
		bt.connect_node("reload", 0, last)
		bt.connect_node("reload", 1, "reload_clip")
		last = "reload"
	var hit := AnimationNodeOneShot.new()
	hit.filter_enabled = true
	_filter_upper(hit)
	hit.fadein_time = 0.05
	hit.fadeout_time = 0.25
	bt.add_node("hit_clip", _clip(p + "hit" if armed else "hit_chest"), Vector2(750, 350))
	bt.add_node("hit", hit, Vector2(1000, 150))
	bt.connect_node("hit", 0, last)
	bt.connect_node("hit", 1, "hit_clip")
	var life := AnimationNodeTransition.new()
	life.add_input("alive")
	life.add_input("dead")
	life.xfade_time = 0.2
	bt.add_node("death", _clip("death"), Vector2(1000, 350))
	bt.add_node("life", life, Vector2(1250, 150))
	bt.connect_node("life", 0, "hit")
	bt.connect_node("life", 1, "death")
	bt.add_node("speed", AnimationNodeTimeScale.new(), Vector2(1450, 150))
	bt.connect_node("speed", 0, "life")
	bt.connect_node("output", 0, "speed")
	return bt


func _clip(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = StringName(n)
	return a


func _upper_blend() -> AnimationNodeBlend2:
	var b := AnimationNodeBlend2.new()
	b.filter_enabled = true
	_filter_upper(b)
	return b


func _filter_upper(n: AnimationNode) -> void:
	for bone: String in UPPER_BODY:
		n.set_filter_path(NodePath("Rig/Skeleton3D:" + bone), true)


func _process(delta: float) -> void:
	if tree == null or agent == null or agent.is_dead:
		return
	var v := agent.velocity
	var speed := Vector2(v.x, v.z).length()
	var crouch := agent.crouched_amount()
	tree.set("parameters/loco/blend_position", speed)
	tree.set("parameters/crouch/blend_position", speed)
	tree.set("parameters/crouch_blend/blend_amount", crouch)
	# Clips are authored in place: scale playback with ground speed so feet don't slide much.
	var nominal := 1.5 if speed < 2.4 else (3.4 if speed < 4.5 else 5.5)
	var ts := 1.0 if speed < 0.2 else clampf(speed / nominal, 0.7, 1.4)
	tree.set("parameters/speed/scale", ts)
	if not armed:
		return
	var wants_aim := _behavior in AIM_BEHAVIORS or agent.clock - _last_shot < 2.5
	_aim = move_toward(_aim, 1.0 if wants_aim and speed < 3.0 else 0.0, delta * 4.0)
	tree.set("parameters/aim_blend/blend_amount", _aim)
	tree.set("parameters/aim_stand_or_crouch/blend_amount", crouch)
	var reloading := agent.weapon_state.is_reloading
	if reloading and not _was_reloading:
		tree.set("parameters/reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	_was_reloading = reloading


func play_hit() -> void:
	if tree:
		tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _on_died(_npc: NpcAgent) -> void:
	if tree:
		tree.set("parameters/life/transition_request", "dead")

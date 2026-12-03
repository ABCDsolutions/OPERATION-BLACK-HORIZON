class_name Weapon
extends Node3D
## First-person weapon: holds the WeaponState, shows the viewmodel (gloved
## arms holding the rifle model, VIEWMODEL) and animates it: procedural
## hip/ADS, sway, bob, recoil and wall avoidance on top of the baked idle and
## reload clips. Falls back to a procedural model for weapons without art.
## Firing rules live in PlayerEquipment.

## Sight line sits at the model origin, so ADS puts it on the camera axis.
const HIP_POS := Vector3(0.15, -0.13, -0.3)
const ADS_POS := Vector3(0.0, 0.0, -0.22)
const SPRINT_POS := Vector3(0.12, -0.2, -0.26)
const SPRINT_ROT := Vector3(-12, 35, 8)
## Arms + every rifle, baked by tools/art/build_characters.py (viewmodel).
const VIEWMODEL := "res://assets/characters/viewmodel_horizon.glb"
## How far in front of the eye the rear sight sits when aiming (m).
const EYE_RELIEF := 0.16
## With arms the rig already sits where a shooter's body is: the poses only
## nudge it (pushing it forward like the bare gun would show the shoulders).
const VM_HIP_POS := Vector3(0.13, -0.1, -0.06)
const VM_ADS_POS := Vector3.ZERO
const VM_SPRINT_POS := Vector3(0.1, -0.16, -0.04)

var data: WeaponData
var state: WeaponState
var aim_amount := 0.0
## Sway of the barrel relative to the camera, in degrees (x = yaw, y = pitch).
## Shots follow it, so a tired or injured shooter is less accurate.
var sway_deg := Vector2.ZERO

var _model: Node3D
var _flash: OmniLight3D
var _flash_mesh: MeshInstance3D
var _shot_audio: AudioStreamPlayer3D
var _mech_audio: AudioStreamPlayer3D
var _kick := 0.0
var _kick_side := 0.0
var _lag := Vector2.ZERO
var _sprint_blend := 0.0
var _wall_push := 0.0
var _reload_total := 1.0
var _reload_cues := {}
var _time := 0.0
var _muzzle := Vector3.ZERO
var _anim: AnimationPlayer
var _hip := HIP_POS
var _ads := ADS_POS
var _sprint := SPRINT_POS

const SFX := {
	"dry_fire": preload("res://assets/audio/sfx/dry_fire.wav"),
	"mag_out": preload("res://assets/audio/sfx/mag_out.wav"),
	"mag_in": preload("res://assets/audio/sfx/mag_in.wav"),
	"bolt": preload("res://assets/audio/sfx/bolt.wav"),
	"fire_mode": preload("res://assets/audio/sfx/fire_mode.wav"),
}


func setup(weapon_data: WeaponData, start_rounds := -1) -> void:
	data = weapon_data
	state = WeaponState.new(data, start_rounds)
	state.dry_fired.connect(func() -> void: play_mech("dry_fire"))
	name = "Weapon_" + data.id


func _ready() -> void:
	position = HIP_POS
	_build_model()
	_shot_audio = AudioStreamPlayer3D.new()
	_shot_audio.stream = data.shot_sound
	_shot_audio.volume_db = data.shot_volume_db
	_shot_audio.max_polyphony = 6
	_shot_audio.unit_size = 20.0
	_shot_audio.bus = &"SFX"
	add_child(_shot_audio)
	_mech_audio = AudioStreamPlayer3D.new()
	_mech_audio.volume_db = -8.0
	_mech_audio.max_polyphony = 3
	add_child(_mech_audio)
	_shot_audio.tree_exiting.connect(_shot_audio.stop)
	_mech_audio.tree_exiting.connect(_mech_audio.stop)


func is_scoped() -> bool:
	return data.has_scope and aim_amount > 0.92


func muzzle_position() -> Vector3:
	return _model.to_global(_muzzle)


func play_mech(sound: String) -> void:
	if _mech_audio and SFX.has(sound):
		_mech_audio.stream = SFX[sound]
		_mech_audio.play()


func on_fired(recoil_strength: float) -> void:
	_kick = minf(_kick + 0.6 * recoil_strength, 1.5)
	_kick_side = randf_range(-1.0, 1.0)
	if _shot_audio:
		_shot_audio.pitch_scale = data.shot_pitch * randf_range(0.96, 1.04)
		_shot_audio.play()
	_flash.light_energy = 3.0
	_flash_mesh.visible = true


func on_reload_started() -> void:
	_reload_total = maxf(state.reload_left, 0.01)
	if _anim and _anim.has_animation("fp_reload_" + data.id):
		var clip := _anim.get_animation("fp_reload_" + data.id)
		_anim.play("fp_reload_" + data.id, 0.1, clip.length / _reload_total)
		_anim.queue("fp_idle_" + data.id)
	_reload_cues = {0.2: "mag_out", 0.65: "mag_in"}
	if not state.chambered:
		_reload_cues[0.88] = "bolt"


## Called every render frame by PlayerEquipment with the context it needs.
func animate(delta: float, look_delta: Vector2, move_speed: float, sprinting: bool, breathing: float, sway_mult: float, wall_distance: float) -> void:
	_time += delta
	# Reload progress cues
	if state.is_reloading:
		var p := 1.0 - state.reload_left / _reload_total
		for cue: float in _reload_cues.keys():
			if p >= cue:
				play_mech(_reload_cues[cue])
				_reload_cues.erase(cue)

	# Lag behind mouse movement
	_lag = _lag.lerp(-look_delta * 0.6, 1.0 - exp(-12.0 * delta))
	_lag = _lag.limit_length(6.0)

	# Breathing/injury sway: slow figure-eight, much smaller when aiming
	var amp := (0.25 + breathing * 1.4) * sway_mult * lerpf(1.0, 0.35, aim_amount)
	sway_deg = Vector2(sin(_time * 0.9) * amp, sin(_time * 1.8) * amp * 0.6)

	_sprint_blend = move_toward(_sprint_blend, 1.0 if sprinting else 0.0, delta * 5.0)
	var bob := Vector3.ZERO
	if move_speed > 0.3:
		var f := _time * (6.0 + move_speed * 1.2)
		bob = Vector3(cos(f * 0.5) * 0.008, -absf(sin(f * 0.5)) * 0.01, 0.0) * minf(move_speed / 3.4, 1.6) * lerpf(1.0, 0.25, aim_amount)

	# Pull the weapon back when a wall is right in front of the muzzle.
	var reach := data.receiver_length * 0.5 + data.barrel_length + 0.3
	var push := clampf(reach - wall_distance, 0.0, 0.45)
	_wall_push = lerpf(_wall_push, push, 1.0 - exp(-15.0 * delta))

	_kick = move_toward(_kick, 0.0, delta * 6.0)

	var pos := _hip.lerp(_ads, aim_amount).lerp(_sprint, _sprint_blend)
	pos += bob
	pos.z += _kick * 0.035 + _wall_push
	pos.y -= _wall_push * 0.3
	var rot := Vector3(
		_lag.y + sway_deg.y + _kick * 3.0 - _wall_push * 40.0,
		_lag.x + sway_deg.x + _kick_side * _kick * 0.6,
		0.0)
	rot = rot.lerp(SPRINT_ROT, _sprint_blend)

	if state.is_reloading:
		var p := 1.0 - state.reload_left / _reload_total
		var r := sin(clampf(p, 0.0, 1.0) * PI) * (0.35 if _anim else 1.0)  # the clip does the hand work
		pos += Vector3(-0.03, -0.07, 0.03) * r
		rot += Vector3(-10.0, 8.0, 28.0) * r

	position = position.lerp(pos, 1.0 - exp(-20.0 * delta))
	rotation_degrees = rotation_degrees.lerp(rot, 1.0 - exp(-20.0 * delta))

	# Through a magnified optic the HUD draws the scope picture instead.
	_model.visible = not is_scoped()

	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 60.0)
	if _flash.light_energy <= 0.01:
		_flash_mesh.visible = false


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	if _build_viewmodel():
		_hip = VM_HIP_POS
		_ads = VM_ADS_POS
		_sprint = VM_SPRINT_POS
		position = _hip
	else:
		_build_procedural()
	# Muzzle flash
	var muzzle := _muzzle + Vector3(0, 0, -0.03)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.75, 0.45)
	_flash.omni_range = 4.0
	_flash.light_energy = 0.0
	_flash.position = muzzle
	_model.add_child(_flash)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	_flash_mesh = MeshInstance3D.new()
	_flash_mesh.mesh = quad
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.8, 0.5, 0.9)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flash_mesh.material_override = fm
	_flash_mesh.position = muzzle
	_flash_mesh.visible = false
	_flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(_flash_mesh)


## Arms and rifle model; false when there is no art for this weapon.
func _build_viewmodel() -> bool:
	if not ResourceLoader.exists(VIEWMODEL):
		return false
	var vm := (load(VIEWMODEL) as PackedScene).instantiate() as Node3D
	var gun := vm.find_child("Weapon_" + data.id, true, false)
	var eye := vm.find_child("Eye", true, false) as Node3D
	var muzzle := vm.find_child("Muzzle_" + data.id, true, false) as Node3D
	if gun == null or eye == null or muzzle == null:
		vm.free()
		return false
	vm.name = "Viewmodel"
	vm.rotation.y = PI  # the art pipeline exports characters facing +Z
	vm.position = -(vm.basis * eye.position) + Vector3(0, 0, -EYE_RELIEF)
	_model.add_child(vm)
	_muzzle = vm.transform * muzzle.position
	for n in vm.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm.begins_with("Weapon_") or nm.begins_with("Magazine_"):
			mi.visible = nm.ends_with("_" + data.id)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clear_lenses(mi)
	_anim = vm.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		for a in _anim.get_animation_list():
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a.begins_with("fp_idle") else Animation.LOOP_NONE
		_anim.play("fp_idle_" + data.id)
	return true


## Optic glass is exported opaque; make it a faint tinted pane so the sight can be looked through.
func _clear_lenses(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name.ends_with("_glass"):
			var glass := StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color(0.35, 0.5, 0.45, 0.12)
			glass.roughness = 0.05
			glass.metallic_specular = 0.8
			glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, glass)


## True when aiming through a 1x red-dot sight on the arms model (the HUD draws the dot).
func shows_red_dot() -> bool:
	return has_viewmodel() and not data.has_scope and aim_amount > 0.85


func has_viewmodel() -> bool:
	return _model != null and _model.has_node("Viewmodel")


func _build_procedural() -> void:
	var body := _mat(data.body_color, 0.45, 0.6)
	var furn := _mat(data.furniture_color, 0.8, 0.0)
	var l := data.receiver_length
	# Receiver and handguard
	_part(Vector3(0.055, 0.075, l), Vector3(0, -0.06, 0), body)
	_part(Vector3(0.06, 0.06, l * 0.45), Vector3(0, -0.07, -l * 0.55), furn)
	# Barrel
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.011
	barrel.bottom_radius = 0.011
	barrel.height = data.barrel_length
	barrel.radial_segments = 10
	var b := MeshInstance3D.new()
	b.mesh = barrel
	b.material_override = body
	b.rotation_degrees.x = 90
	b.position = Vector3(0, -0.045, -(l * 0.5 + data.barrel_length * 0.5))
	_model.add_child(b)
	# Magazine, grip, stock
	var mag := _part(Vector3(0.03, 0.15, 0.07), Vector3(0, -0.16, -l * 0.12), body)
	mag.rotation_degrees.x = -12
	var grip := _part(Vector3(0.035, 0.11, 0.045), Vector3(0, -0.14, l * 0.28), furn)
	grip.rotation_degrees.x = 18
	_part(Vector3(0.045, 0.07, 0.22), Vector3(0, -0.075, l * 0.5 + 0.11), furn)
	# Sights
	if data.has_scope:
		var scope := CylinderMesh.new()
		scope.top_radius = 0.022
		scope.bottom_radius = 0.022
		scope.height = 0.2
		var s := MeshInstance3D.new()
		s.mesh = scope
		s.material_override = body
		s.rotation_degrees.x = 90
		s.position = Vector3(0, 0.0, -0.02)
		_model.add_child(s)
		_part(Vector3(0.018, 0.03, 0.03), Vector3(0, -0.025, 0.04), body)
		_part(Vector3(0.018, 0.03, 0.03), Vector3(0, -0.025, -0.08), body)
	else:
		_part(Vector3(0.03, 0.022, 0.02), Vector3(0, -0.01, l * 0.38), body)
		_part(Vector3(0.006, 0.03, 0.006), Vector3(0, -0.006, -(l * 0.5 + data.barrel_length * 0.6)), body)
	_model.position = Vector3.ZERO
	_muzzle = Vector3(0, -0.045, -(l * 0.5 + data.barrel_length))


func _part(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(mi)
	return mi


func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

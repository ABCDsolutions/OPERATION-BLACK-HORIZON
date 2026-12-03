class_name ImpactEffects
extends RefCounted
## Bullet impact presentation: decals (holes, blood), particles by material
## (dust, dirt, splinters, sparks, glass, blood mist) and impact sounds.
## Purely visual: the ballistics and damage are resolved before this is called.
## Keeps at most MAX_MARKS holes and MAX_BLOOD blood decals per scene.

const MAX_MARKS := 96
const MAX_BLOOD := 64
const HARD := preload("res://assets/audio/sfx/impact_hard.wav")
const FLESH := preload("res://assets/audio/sfx/impact_flesh.wav")
const HOLE := preload("res://assets/effects/bullet_hole.png")
const HOLE_NORMAL := preload("res://assets/effects/bullet_hole_normal.png")
const PUFF := preload("res://assets/effects/soft_puff.png")
const DROPLET := preload("res://assets/effects/droplet.png")
const SPARK := preload("res://assets/effects/spark.png")
const SHARD := preload("res://assets/effects/shard.png")
const SPLATS: Array[Texture2D] = [
	preload("res://assets/effects/blood_splat_0.png"),
	preload("res://assets/effects/blood_splat_1.png"),
	preload("res://assets/effects/blood_splat_2.png"),
]
const POOL := preload("res://assets/effects/blood_pool.png")
const WOUND := preload("res://assets/effects/wound.png")

## Render layer of rigged characters: world decals skip it, wound decals only touch it.
const CHARACTER_LAYER := 2
const WORLD_DECAL_MASK := 0xFFFFF & ~CHARACTER_LAYER
const WORLD_MASK := 1

## Per material: [hole tint, dust colour, debris colour, debris texture, sparks]
const LOOK := {
	"concrete": [Color(0.68, 0.66, 0.62), Color(0.72, 0.7, 0.66), Color(0.45, 0.43, 0.4), "shard", false],
	"wood": [Color(1.0, 0.85, 0.7), Color(0.62, 0.5, 0.36), Color(0.55, 0.4, 0.25), "shard", false],
	"earth": [Color(0.8, 0.7, 0.6), Color(0.52, 0.42, 0.3), Color(0.35, 0.27, 0.18), "droplet", false],
	"metal": [Color(0.55, 0.55, 0.58), Color(0.5, 0.5, 0.5), Color(0.3, 0.3, 0.3), "shard", true],
	"thin_metal": [Color(0.55, 0.55, 0.58), Color(0.5, 0.5, 0.5), Color(0.3, 0.3, 0.3), "shard", true],
	"glass": [Color(0.8, 0.9, 1.0), Color(0.85, 0.9, 0.95), Color(0.75, 0.88, 0.95), "shard", false],
}

static var _materials := {}


## [param direction]: travel direction of the bullet (for blood spray and exit splatter).
static func spawn(parent: Node, position: Vector3, normal: Vector3, material: String, direction := Vector3.ZERO) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var holder := _holder(parent, "ImpactMarks")
	if material == "flesh":
		_blood_hit(parent, position, normal, direction)
	else:
		var look: Array = LOOK.get(material, LOOK["concrete"])
		_hole(holder, position, normal, look[0], material == "earth")
		_burst(parent, position, normal, look)
	_sound(parent, position, FLESH if material == "flesh" else HARD, material)


static func _holder(parent: Node, name: String) -> Node3D:
	var h := parent.get_node_or_null(name) as Node3D
	if h == null:
		h = Node3D.new()
		h.name = name
		parent.add_child(h)
	return h


static func _cap(holder: Node, limit: int) -> void:
	while holder.get_child_count() > limit:
		var old := holder.get_child(0)
		holder.remove_child(old)
		old.queue_free()


## Decal whose projection axis (local -Y) points into the surface.
static func make_decal(texture: Texture2D, size: Vector2, depth: float, normal: Vector3, modulate := Color.WHITE) -> Decal:
	var d := Decal.new()
	d.texture_albedo = texture
	d.size = Vector3(size.x, depth, size.y)
	d.modulate = modulate
	d.cull_mask = WORLD_DECAL_MASK
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	var up := normal.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var b := Basis(side, up, side.cross(up)).rotated(up, randf() * TAU)
	d.basis = b
	return d


static func _hole(holder: Node3D, position: Vector3, normal: Vector3, tint: Color, soft_ground: bool) -> void:
	var s := randf_range(0.15, 0.2) * (1.4 if soft_ground else 1.0)
	var d := make_decal(HOLE, Vector2(s, s), 0.3, normal, tint)
	if not soft_ground:
		d.texture_normal = HOLE_NORMAL
	holder.add_child(d)
	d.global_position = position
	_cap(holder, MAX_MARKS)


static func _particle_material(texture: Texture2D, additive := false, unshaded := false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [texture.resource_path, additive, unshaded]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded or additive else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m


## One-shot particle burst that frees itself.
static func emit(parent: Node, position: Vector3, normal: Vector3, texture: Texture2D, color: Color, amount: int, size: Vector2, speed: Vector2, spread_deg: float, gravity: float, lifetime: float, additive := false, unshaded := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(amount, 1)
	p.lifetime = lifetime
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _particle_material(texture, additive, unshaded)
	p.mesh = quad
	p.direction = Vector3.UP
	p.spread = spread_deg
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.angle_min = 0.0
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 1.3))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	var up := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	p.global_transform = Transform3D(Basis(side, up, side.cross(up)), position + up * 0.02)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func _burst(parent: Node, position: Vector3, normal: Vector3, look: Array) -> void:
	var dust: Color = look[1]
	var debris: Color = look[2]
	if look[4]:  # metal: sparks
		emit(parent, position, normal, SPARK, Color(1.0, 0.8, 0.45), 14, Vector2(0.02, 0.05), Vector2(3.0, 8.0), 50.0, 9.8, 0.35, true)
		emit(parent, position, normal, PUFF, Color(dust, 0.5), 3, Vector2(0.08, 0.16), Vector2(0.3, 0.8), 25.0, -0.2, 0.7)
		return
	emit(parent, position, normal, PUFF, Color(dust, 0.75), 7, Vector2(0.12, 0.3), Vector2(0.4, 1.6), 30.0, -0.3, 1.4)
	var tex: Texture2D = SHARD if look[3] == "shard" else DROPLET
	emit(parent, position, normal, tex, debris, 10, Vector2(0.012, 0.035), Vector2(1.5, 4.0), 40.0, 9.8, 0.8)


static func _blood_hit(parent: Node, position: Vector3, normal: Vector3, direction: Vector3) -> void:
	var dir := direction.normalized() if direction.length() > 0.01 else -normal
	# Exit spray along the bullet, and a puff back towards the shooter: the part the shooter sees,
	# sized to read at combat distance (20–40 m), not just up close.
	emit(parent, position, dir, DROPLET, Color(0.5, 0.03, 0.02, 0.95), 34, Vector2(0.03, 0.07), Vector2(1.8, 5.0), 24.0, 9.8, 0.7)
	emit(parent, position, dir, PUFF, Color(0.55, 0.04, 0.03, 0.75), 7, Vector2(0.25, 0.55), Vector2(0.8, 2.0), 25.0, 0.4, 0.7)
	emit(parent, position, -dir, PUFF, Color(0.6, 0.05, 0.04, 0.85), 6, Vector2(0.22, 0.5), Vector2(0.4, 1.2), 40.0, 0.3, 0.6)
	emit(parent, position, -dir, DROPLET, Color(0.5, 0.03, 0.02, 0.95), 14, Vector2(0.025, 0.055), Vector2(1.0, 2.6), 40.0, 9.8, 0.55)
	var world := (parent as Node3D).get_world_3d() if parent is Node3D else null
	if world == null:
		return
	var space := world.direct_space_state
	var holder := _holder(parent, "BloodMarks")
	# Splatter on a wall or the ground behind the target.
	var q := PhysicsRayQueryParameters3D.create(position + dir * 0.35, position + dir * 2.8, WORLD_MASK)
	var hit := space.intersect_ray(q)
	if hit:
		_blood_decal(holder, hit.position, hit.normal, randf_range(0.7, 1.1), dir)
	# Drips under the target.
	var down := PhysicsRayQueryParameters3D.create(position, position + Vector3.DOWN * 3.0, WORLD_MASK)
	var floor_hit := space.intersect_ray(down)
	if floor_hit:
		_blood_decal(holder, floor_hit.position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), floor_hit.normal, randf_range(0.25, 0.4), dir)


static func _blood_decal(holder: Node3D, position: Vector3, normal: Vector3, size: float, spray_dir: Vector3) -> void:
	var d := make_decal(SPLATS[randi() % SPLATS.size()], Vector2(size, size), 0.4, normal)
	# Streaks point along the spray (texture spray axis is +X).
	var along := (spray_dir - normal * spray_dir.dot(normal))
	if along.length() > 0.05:
		var up := normal.normalized()
		var x := along.normalized()
		d.basis = Basis(x, up, x.cross(up))
	holder.add_child(d)
	d.global_position = position
	_cap(holder, MAX_BLOOD)


## Growing pool of blood under a body.
static func blood_pool(parent: Node, position: Vector3) -> void:
	var world := (parent as Node3D).get_world_3d() if parent is Node3D else null
	if world == null:
		return
	var q := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.5, position + Vector3.DOWN * 2.0, WORLD_MASK)
	var hit := world.direct_space_state.intersect_ray(q)
	if not hit:
		return
	var holder := _holder(parent, "BloodMarks")
	var d := make_decal(POOL, Vector2(0.2, 0.2), 0.3, hit.normal, Color(0.72, 0.58, 0.56))
	holder.add_child(d)
	d.global_position = hit.position
	var final_size := randf_range(1.5, 2.0)
	var tw := d.create_tween()
	tw.tween_property(d, "size", Vector3(final_size, 0.3, final_size), 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Wound decal fixed to the nearest bone of a rigged character.
static func wound(skeleton: Skeleton3D, position: Vector3, direction: Vector3) -> void:
	if skeleton == null:
		return
	var best := -1
	var best_d := INF
	for i in skeleton.get_bone_count():
		var bp := skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
		var dd := bp.distance_squared_to(position)
		if dd < best_d:
			best_d = dd
			best = i
	if best < 0:
		return
	var att_name := "Wounds_" + skeleton.get_bone_name(best)
	var att := skeleton.get_node_or_null(att_name) as BoneAttachment3D
	if att == null:
		att = BoneAttachment3D.new()
		att.name = att_name
		att.bone_name = skeleton.get_bone_name(best)
		skeleton.add_child(att)
	if att.get_child_count() >= 4:
		att.get_child(0).queue_free()
	var normal := -direction.normalized() if direction.length() > 0.01 else Vector3.UP
	var d := make_decal(WOUND, Vector2(0.14, 0.14) * randf_range(0.85, 1.2), 0.25, normal)
	d.cull_mask = CHARACTER_LAYER
	att.add_child(d)
	d.global_position = position
	# A smear running down from the wound.
	var smear := make_decal(SPLATS[randi() % SPLATS.size()], Vector2(0.3, 0.3), 0.25, normal, Color(1, 1, 1, 0.9))
	smear.cull_mask = CHARACTER_LAYER
	att.add_child(smear)
	smear.global_position = position + Vector3.DOWN * 0.05


static func _sound(parent: Node, position: Vector3, stream: AudioStream, material: String) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.pitch_scale = randf_range(0.85, 1.15) * (1.6 if material == "glass" else (1.3 if material in ["metal", "thin_metal"] else 1.0))
	sound.volume_db = -6.0
	sound.unit_size = 6.0
	sound.bus = &"SFX"
	sound.finished.connect(sound.queue_free)
	sound.tree_exiting.connect(sound.stop)
	parent.add_child(sound)
	sound.global_position = position
	sound.play()

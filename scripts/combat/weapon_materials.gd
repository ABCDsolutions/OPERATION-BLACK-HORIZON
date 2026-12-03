extends RefCounted
## Replaces the flat colours of the weapon models (built without UVs) with textured PBR
## finishes projected triplanar in the model's own space: scratched metal, stippled polymer,
## rubber. The original colour tints the texture. Used by the first-person weapon and NPCs.

const DIR := "res://assets/textures/weapons/"
## Texel density: one texture repeat every 1 / SCALE metres of the model.
const SCALE := 7.0

static var _cache := {}


## Re-dresses every weapon mesh under [param root].
static func apply(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		if not (nm.begins_with("Weapon_") or nm.begins_with("Magazine_")):
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := _textured(src)
			if m:
				mi.set_surface_override_material(i, m)


static func _finish(material_name: String) -> String:
	var n := material_name.to_lower()
	if n.contains("glass"):
		return ""
	if n.contains("rubber"):
		return "rubber"
	if n.contains("polymer"):
		return "polymer"
	if n.contains("metal") or n.contains("steel"):
		return "metal"
	return ""


static func _textured(src: StandardMaterial3D) -> StandardMaterial3D:
	var finish := _finish(src.resource_name)
	if finish.is_empty():
		return null
	var key := src.resource_name
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = src.resource_name + "_textured"
	m.albedo_color = src.albedo_color
	m.albedo_texture = load(DIR + finish + "_albedo.png")
	m.metallic = src.metallic
	m.metallic_specular = 0.5
	m.roughness = 1.0
	m.roughness_texture = load(DIR + finish + "_rough.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.normal_enabled = true
	m.normal_texture = load(DIR + finish + "_normal.png")
	m.normal_scale = 0.6 if finish == "metal" else 1.0
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * SCALE
	if finish == "metal":
		# Bare steel parts stay brighter and smoother; worn edges a little shinier.
		m.roughness = 0.75 if src.resource_name.contains("steel") else 0.95
		m.clearcoat_enabled = src.resource_name.contains("worn")
		m.clearcoat = 0.3
	_cache[key] = m
	return m

class_name EnvironmentQuality
extends WorldEnvironment
## Applies GameSettings graphics presets to this environment and sun light.

@export var sun: DirectionalLight3D


func _ready() -> void:
	GameSettings.changed.connect(apply)
	# Deferred: the camera and vegetation are siblings that may not be ready yet.
	apply.call_deferred()


func apply() -> void:
	var p: Dictionary = GameSettings.get_preset()
	if environment:
		environment.ssao_enabled = p["ssao"]
		environment.ssil_enabled = p["ssil"]
		environment.glow_enabled = p["glow"]
		environment.volumetric_fog_enabled = p["volumetric_fog"]
		environment.sdfgi_enabled = p["sdfgi"]
	# Vegetation fades out by preset (M12): bushes at the distance, trees at twice it.
	for n in get_tree().get_nodes_in_group("vegetation_small"):
		(n as GeometryInstance3D).visibility_range_end = p["vegetation_distance"]
	for n in get_tree().get_nodes_in_group("vegetation"):
		(n as GeometryInstance3D).visibility_range_end = p["vegetation_distance"] * 2.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		cam.far = p["view_distance"]
	if sun:
		sun.directional_shadow_max_distance = p["shadow_distance"]
		sun.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p["shadow_cascades"] >= 4
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		)

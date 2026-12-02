class_name EnvironmentQuality
extends WorldEnvironment
## Applies GameSettings graphics presets to this environment and sun light.

@export var sun: DirectionalLight3D


func _ready() -> void:
	GameSettings.changed.connect(apply)
	apply()


func apply() -> void:
	var p: Dictionary = GameSettings.get_preset()
	if environment:
		environment.ssao_enabled = p["ssao"]
		environment.ssil_enabled = p["ssil"]
		environment.glow_enabled = p["glow"]
		environment.volumetric_fog_enabled = p["volumetric_fog"]
		environment.sdfgi_enabled = p["sdfgi"]
	if sun:
		sun.directional_shadow_max_distance = p["shadow_distance"]
		sun.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p["shadow_cascades"] >= 4
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		)

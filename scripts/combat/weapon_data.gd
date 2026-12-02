class_name WeaponData
extends Resource
## Data for one fictional firearm. New weapons are new .tres files; no code.

enum FireMode { SEMI, BURST, AUTO }

@export var id := "weapon"
@export var display_name := "Arma"
@export_multiline var description := ""
@export var ammo_type := "K5"
@export var magazine_size := 30
@export var fire_modes: Array[FireMode] = [FireMode.SEMI, FireMode.AUTO]
@export var rpm := 700.0
@export var burst_count := 3
@export var weight_kg := 3.5

@export_group("Ballistics")
@export var damage := 34.0
@export var muzzle_velocity := 880.0
## Linear drag coefficient (1/s). Higher = loses speed faster.
@export var drag := 0.35
@export var max_range := 600.0
## Arbitrary units; see Ballistics.MATERIAL_RESISTANCE.
@export var penetration := 1.0
## Damage never falls below this fraction of [member damage].
@export var min_damage_fraction := 0.45

@export_group("Accuracy")
## Cone half-angles in degrees.
@export var hip_spread := 3.0
@export var ads_spread := 0.12
## Extra spread at jog speed.
@export var move_spread := 1.5
## Spread added per shot, recovers over time.
@export var shot_bloom := 0.25
@export var bloom_recovery := 3.0

@export_group("Recoil (degrees)")
@export var recoil_vertical := 0.55
@export var recoil_horizontal := 0.25
## Positive drifts right.
@export var recoil_horizontal_bias := 0.05
## Fraction of vertical recoil the shooter recovers when not firing.
@export var recoil_recovery := 0.5

@export_group("Handling")
@export var ads_time := 0.25
@export var ads_zoom := 1.3
@export var reload_time := 2.3
@export var reload_empty_time := 3.0
@export var sprint_to_fire := 0.18

@export_group("Viewmodel")
@export var receiver_length := 0.42
@export var barrel_length := 0.3
@export var has_scope := false
@export var body_color := Color(0.12, 0.12, 0.11)
@export var furniture_color := Color(0.28, 0.26, 0.2)

@export_group("Audio")
@export var shot_sound: AudioStream
@export var shot_pitch := 1.0
@export var shot_volume_db := 0.0


func fire_interval() -> float:
	return 60.0 / maxf(rpm, 1.0)


static func mode_name(mode: FireMode) -> String:
	match mode:
		FireMode.SEMI:
			return "SEMI"
		FireMode.BURST:
			return "RÁFAGA"
	return "AUTO"

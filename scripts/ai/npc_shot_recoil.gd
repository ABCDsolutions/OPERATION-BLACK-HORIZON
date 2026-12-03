extends SkeletonModifier3D
## Apply the same shoulder impulse to the torso and independent rifle/magazine roots.

var _spine := -1
var _weapon := -1
var _magazine := -1
var _strength := 0.0
var crouch_weight := 0.0
var _hand := -1
var _grip := Transform3D.IDENTITY


func _ready() -> void:
	var skeleton := get_skeleton()
	_hand = skeleton.find_bone("hand_r")
	_spine = skeleton.find_bone("spine_01")
	_weapon = skeleton.find_bone("weapon")
	_magazine = skeleton.find_bone("magazine")
	active = mini(mini(_spine, _weapon), mini(_magazine, _hand)) >= 0


func capture_grip() -> void:
	var skeleton := get_skeleton()
	if active:
		_grip = skeleton.get_bone_global_pose(_hand).affine_inverse() * skeleton.get_bone_global_pose(_weapon)


func kick() -> void:
	_strength = 1.0


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.0, delta * 6.0)


func _process_modification() -> void:
	if _strength <= 0.0 and crouch_weight <= 0.0:
		return
	var skeleton := get_skeleton()
	if crouch_weight > 0.0:
		var rifle := skeleton.get_bone_global_pose(_weapon)
		var held := skeleton.get_bone_global_pose(_hand) * _grip
		var carry := rifle.interpolate_with(held, crouch_weight) * rifle.affine_inverse()
		for index in [_weapon, _magazine]:
			skeleton.set_bone_global_pose(index, carry * skeleton.get_bone_global_pose(index))
	var pivot := skeleton.get_bone_global_pose(_spine).origin
	var rotation := Basis(Vector3.RIGHT, deg_to_rad(-6.0) * _strength)
	for index: int in [_spine, _weapon, _magazine]:
		var pose := skeleton.get_bone_global_pose(index)
		pose.origin = pivot + rotation * (pose.origin - pivot) - Vector3.BACK * 0.035 * _strength
		pose.basis = rotation * pose.basis
		skeleton.set_bone_global_pose(index, pose)

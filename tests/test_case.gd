class_name TestCase
extends RefCounted
## Minimal test base. Methods named test_* are run by tests/run_tests.gd.
## A test may be a coroutine (use await) for physics/integration checks.

var tree: SceneTree
var failures: PackedStringArray = []
var _current := ""


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func fail(msg: String) -> void:
	failures.append("%s: %s" % [_current, msg])


func assert_true(cond: bool, msg := "expected true") -> void:
	if not cond:
		fail(msg)


func assert_false(cond: bool, msg := "expected false") -> void:
	if cond:
		fail(msg)


func assert_eq(actual: Variant, expected: Variant, msg := "") -> void:
	if actual != expected:
		fail("%s expected <%s> got <%s>" % [msg, str(expected), str(actual)])


func assert_almost(actual: float, expected: float, tolerance := 0.001, msg := "") -> void:
	if absf(actual - expected) > tolerance:
		fail("%s expected %.4f ± %.4f got %.4f" % [msg, expected, tolerance, actual])


func assert_gt(a: float, b: float, msg := "") -> void:
	if not a > b:
		fail("%s expected %.4f > %.4f" % [msg, a, b])


func assert_lt(a: float, b: float, msg := "") -> void:
	if not a < b:
		fail("%s expected %.4f < %.4f" % [msg, a, b])


func physics_frames(n: int) -> void:
	for i in n:
		await tree.physics_frame

extends SceneTree
## Headless test runner.
##   godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd
## Optional filter after "--": a substring of the test file name.
## Exit code 0 = all passed, 1 = failures.

const DIRS := ["res://tests/unit", "res://tests/integration"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var filter := ""
	var user_args := OS.get_cmdline_user_args()
	if user_args.size() > 0:
		filter = user_args[0]
	var files: PackedStringArray = []
	for dir in DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("test_") and f.ends_with(".gd") and (filter == "" or f.contains(filter)):
				files.append(dir.path_join(f))
	var passed := 0
	var failed := 0
	var all_failures: PackedStringArray = []
	for path in files:
		var script: GDScript = load(path)
		if script == null:
			all_failures.append("%s: could not load" % path)
			failed += 1
			continue
		for m in script.get_script_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var tc: TestCase = script.new()
			tc.tree = self
			tc._current = "%s::%s" % [path.get_file(), name]
			await tc.before_each()
			await tc.call(name)
			await tc.after_each()
			if tc.failures.is_empty():
				passed += 1
				print("  PASS  ", tc._current)
			else:
				failed += 1
				print("  FAIL  ", tc._current)
				all_failures.append_array(tc.failures)
	print("")
	for f in all_failures:
		print("  - ", f)
	# Let the audio server release playbacks of sounds freed with the test
	# scenes; otherwise Godot reports resources still in use at exit.
	# --fixed-fps makes frames instant, so also wait real time for the
	# audio thread.
	for i in 10:
		OS.delay_msec(30)
		await process_frame
	print("RESULT: %d passed, %d failed, %d files" % [passed, failed, files.size()])
	quit(0 if failed == 0 and passed > 0 else 1)

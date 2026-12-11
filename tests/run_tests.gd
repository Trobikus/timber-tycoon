extends SceneTree
## Headless test runner.
## Run: godot --headless --path . -s res://tests/run_tests.gd [-- --filter=name]
## Exit code 0 = all green, 1 = failures.

const TEST_DIR := "res://tests"


func _init() -> void:
	# Deferred so autoloads and the main loop are fully initialised.
	_run.call_deferred()


func _run() -> void:
	var filter := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.trim_prefix("--filter=")
	var files := PackedStringArray()
	for f in DirAccess.get_files_at(TEST_DIR):
		if f.begins_with("test_") and f.ends_with(".gd") and (filter == "" or f.contains(filter)):
			files.append(TEST_DIR.path_join(f))
	files.sort()
	var total_tests := 0
	var total_asserts := 0
	var failed: Array[String] = []
	for path in files:
		var script: GDScript = load(path)
		var case: TestCase = script.new()
		var methods := []
		for m in script.get_script_method_list():
			if String(m.name).begins_with("test_") and not methods.has(m.name):
				methods.append(m.name)
		for method in methods:
			case._current = "%s::%s" % [path.get_file(), method]
			case.before_each()
			var r: Variant = case.call(method)
			if r is Object and r.get_class() == "GDScriptFunctionState":
				await r.completed
			case.after_each()
			total_tests += 1
		total_asserts += case.assertions
		var status := "OK " if case.failures.is_empty() else "FAIL"
		print("[%s] %s (%d tests)" % [status, path.get_file(), methods.size()])
		failed.append_array(case.failures)
	print("")
	for f in failed:
		printerr("  ✗ " + f)
	print("%d tests, %d assertions, %d failures" % [total_tests, total_asserts, failed.size()])
	quit(0 if failed.is_empty() else 1)

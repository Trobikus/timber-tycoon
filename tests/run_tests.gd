extends SceneTree
## Headless test runner.
## Run: godot --headless --path . -s res://tests/run_tests.gd -- --no-save [--filter=name]
## Exit code 0 = all green, 1 = failures, 2 = timeout.
##
## Besides explicit assertions, every engine/script error raised while a test
## runs (e.g. calling a missing method) fails that test – runtime errors can
## never slip through as "green".

const TEST_DIR := "res://tests"
const TIMEOUT_SECONDS := 600.0


class ErrorCapture extends Logger:
	var _mutex := Mutex.new()
	var _errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errors.append("%s (%s:%d %s) %s" % [code, file.get_file(), line, function, rationale])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var out := _errors.duplicate()
		_errors.clear()
		_mutex.unlock()
		return out


var _capture := ErrorCapture.new()


func _init() -> void:
	OS.add_logger(_capture)
	# Deferred so autoloads and the main loop are fully initialised.
	_run.call_deferred()
	create_timer(TIMEOUT_SECONDS, true).timeout.connect(func():
		printerr("Test run timed out after %ds" % int(TIMEOUT_SECONDS))
		quit(2))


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
	_capture.take()  # discard start-up noise
	var total_tests := 0
	var total_asserts := 0
	var failed: Array[String] = []
	for path in files:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed.append("%s: script failed to load/compile" % path.get_file())
			print("[FAIL] %s (load error)" % path.get_file())
			continue
		var case: TestCase = script.new()
		case.tree = self
		var methods := []
		for m in script.get_script_method_list():
			if String(m.name).begins_with("test_") and not methods.has(m.name):
				methods.append(m.name)
		for method in methods:
			case._current = "%s::%s" % [path.get_file(), method]
			case.before_each()
			# `await` also handles test methods that are coroutines.
			await case.call(method)
			case.after_each()
			await process_frame
			for err in _capture.take():
				case.failures.append("%s: engine error: %s" % [case._current, err])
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

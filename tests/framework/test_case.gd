class_name TestCase
extends RefCounted
## Minimal dependency-free test base. Every method starting with `test_` is run.
## Failures are collected instead of aborting, so one run reports everything.

var failures: Array[String] = []
var assertions := 0
var _current := ""
## The running SceneTree, for integration tests that need frames.
var tree: SceneTree


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func _fail(msg: String) -> void:
	failures.append("%s: %s" % [_current, msg])


func assert_true(cond: bool, msg: String = "expected true") -> void:
	assertions += 1
	if not cond:
		_fail(msg)


func assert_false(cond: bool, msg: String = "expected false") -> void:
	assert_true(not cond, msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	assertions += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		_fail("%s expected <%s> got <%s>" % [msg, str(expected), str(actual)])


func assert_near(actual: float, expected: float, eps: float = 0.0001, msg: String = "") -> void:
	assertions += 1
	if absf(actual - expected) > eps:
		_fail("%s expected ~%s got %s" % [msg, str(expected), str(actual)])


func assert_not_null(value: Variant, msg: String = "expected non-null") -> void:
	assertions += 1
	if value == null:
		_fail(msg)


## Shared fixture: the real content catalog.
func catalog() -> ContentCatalog:
	return load("res://resources/catalog.tres") as ContentCatalog

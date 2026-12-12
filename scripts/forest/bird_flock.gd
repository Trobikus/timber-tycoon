class_name BirdFlock
extends Node2D
## A small flock of stylised birds crossing the sky now and then.
## Driven by a single tween chain, no per-bird processing.

var _birds: Array[Vector3] = []  # x offset, y offset, phase
var _flap := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 5:
		_birds.append(Vector3(i * -38.0 + rng.randf_range(-8, 8), absf(i - 2) * 16.0 + rng.randf_range(-6, 6), rng.randf() * TAU))
	_fly()


func _fly() -> void:
	position = Vector2(-500, randf_range(140, 300))
	var tw := create_tween()
	tw.tween_property(self, "position", Vector2(2500, position.y - randf_range(40, 120)), randf_range(26.0, 34.0))
	tw.parallel().tween_method(_set_flap, 0.0, 120.0, 30.0)
	tw.tween_interval(randf_range(6.0, 14.0))
	tw.tween_callback(_fly)


func _set_flap(v: float) -> void:
	_flap = v
	queue_redraw()


func _draw() -> void:
	for b in _birds:
		var w := sin(_flap + b.z) * 7.0
		var c := Vector2(b.x, b.y)
		var pts := PackedVector2Array([c + Vector2(-13, -4 - w), c + Vector2(-6, -w * 0.3), c, c + Vector2(6, -w * 0.3), c + Vector2(13, -4 - w)])
		draw_polyline(pts, Color(0.2, 0.22, 0.3, 0.8), 3.0, true)

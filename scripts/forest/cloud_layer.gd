class_name CloudLayer
extends Node2D
## Flat cartoon clouds drifting slowly across the sky. Each cloud is drawn once
## and moved by a looping tween; there is no per-frame script work.

const SPAN_MIN := -700.0
const SPAN_MAX := 2620.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for i in 7:
		var cloud := DrawNode.new(_paint_cloud.bind(rng.randi(), rng.randf_range(0.7, 1.25)))
		var x := lerpf(SPAN_MIN, SPAN_MAX, float(i) / 7.0) + rng.randf_range(-80, 80)
		cloud.position = Vector2(x, rng.randf_range(150, 360))
		cloud.modulate.a = rng.randf_range(0.85, 1.0)
		add_child(cloud)
		_drift(cloud, rng.randf_range(9.0, 14.0))


func _drift(cloud: Node2D, speed: float) -> void:
	var tw := cloud.create_tween().set_loops()
	var to_end := (SPAN_MAX - cloud.position.x) / speed
	tw.tween_property(cloud, "position:x", SPAN_MAX, to_end)
	tw.tween_callback(func(): cloud.position.x = SPAN_MIN)
	tw.tween_property(cloud, "position:x", cloud.position.x, (cloud.position.x - SPAN_MIN) / speed).from(SPAN_MIN)


func _paint_cloud(ci: CanvasItem, seed_value: int, size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := 220.0 * size
	var blobs := []
	var n := 5
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(-w * 0.5, w * 0.5, t)
		var r := (28.0 + sin(t * PI) * 34.0) * size * rng.randf_range(0.85, 1.15)
		blobs.append([Vector2(x, -r * 0.55), r])
	var base := DrawUtils.rounded_rect_points(Rect2(-w * 0.5 - 20 * size, -26 * size, w + 40 * size, 26 * size), 13 * size)
	var under := Color(0.82, 0.88, 0.97)
	ci.draw_colored_polygon(base, under)
	for b in blobs:
		ci.draw_circle(b[0], b[1], under)
	for b in blobs:
		ci.draw_circle(b[0] + Vector2(-4, -6) * size, b[1] * 0.9, Color(1, 1, 1))
	ci.draw_colored_polygon(DrawUtils.rounded_rect_points(Rect2(-w * 0.5 - 12 * size, -30 * size, w + 24 * size, 18 * size), 9 * size), Color(1, 1, 1))

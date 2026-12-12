class_name LandscapeLayer
extends Node2D
## One parallax band of the background: a rolling hill/mountain silhouette,
## optionally topped with a forest of tiny conifer silhouettes.
## Drawn once; motion comes only from the parent's parallax offset.

@export var base_y := 600.0
@export var amplitude := 40.0
@export var frequency := 1.0
@export var color := Palette.HILL_MID
@export var rim_color := Color(1, 1, 1, 0.12)
@export var tree_color := Color(0, 0, 0, 0)
@export var tree_height := 40.0
@export var tree_density := 1.0
@export var peaks := false
@export var seed_value := 1
@export var parallax := 0.1

const X_MIN := -900.0
const X_MAX := 2820.0
const BOTTOM := 1800.0


var _ridge: PackedVector2Array = PackedVector2Array()


func height_at(x: float) -> float:
	if peaks:
		return _ridge_height(x)
	var f := frequency
	var y := sin(x * 0.0021 * f + seed_value) * 0.55 + sin(x * 0.0053 * f + seed_value * 2.1) * 0.3 + sin(x * 0.0117 * f + seed_value * 0.7) * 0.15
	return base_y + y * amplitude


## Mountain ridge: alternating peaks and valleys with eased slopes.
func _build_ridge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729
	_ridge = PackedVector2Array()
	var x := X_MIN
	var is_peak := false
	while x <= X_MAX + 400.0:
		var h := rng.randf_range(0.55, 1.0) if is_peak else rng.randf_range(0.0, 0.3)
		_ridge.append(Vector2(x, base_y - h * amplitude))
		x += rng.randf_range(170.0, 300.0) / frequency
		is_peak = not is_peak


func _ridge_height(x: float) -> float:
	if _ridge.is_empty():
		_build_ridge()
	for i in _ridge.size() - 1:
		var a := _ridge[i]
		var b := _ridge[i + 1]
		if x >= a.x and x <= b.x:
			var t := (x - a.x) / (b.x - a.x)
			# Concave slopes: peaks pointy, valleys rounded.
			var e := t * t * (3.0 - 2.0 * t)
			return lerpf(a.y, b.y, lerpf(t, e, 0.6))
	return base_y


func _draw() -> void:
	var pts := PackedVector2Array()
	var x := X_MIN
	while x <= X_MAX:
		pts.append(Vector2(x, height_at(x)))
		x += 16.0
	var rim := pts.duplicate()
	pts.append(Vector2(X_MAX, BOTTOM))
	pts.append(Vector2(X_MIN, BOTTOM))
	draw_colored_polygon(pts, color)
	if peaks:
		# Shadowed right flanks give the mountains volume.
		for i in range(0, _ridge.size() - 1):
			var a := _ridge[i]
			var b := _ridge[i + 1]
			if a.y < b.y:
				var flank := PackedVector2Array([a, Vector2(b.x, height_at(b.x)), Vector2(b.x, BOTTOM), Vector2(a.x + (b.x - a.x) * 0.35, BOTTOM)])
				var pts2 := PackedVector2Array([a])
				var steps := 8
				for k in range(1, steps + 1):
					var xx := lerpf(a.x, b.x, float(k) / steps)
					pts2.append(Vector2(xx, height_at(xx)))
				pts2.append(Vector2(b.x, base_y + 40))
				pts2.append(Vector2(lerpf(a.x, b.x, 0.45), base_y + 40))
				if Geometry2D.triangulate_polygon(pts2).size() > 0:
					draw_colored_polygon(pts2, color.darkened(0.08))
		_draw_snow_caps()
	draw_polyline(rim, rim_color, 3.0, true)
	if tree_color.a > 0.0:
		_draw_tree_band()


func _draw_tree_band() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919
	var x := X_MIN
	while x < X_MAX:
		var h := tree_height * rng.randf_range(0.6, 1.25)
		var w := h * rng.randf_range(0.34, 0.46)
		var y := height_at(x) + rng.randf_range(2.0, 10.0)
		if rng.randf() < 0.78:
			# Conifer silhouette, two stacked triangles.
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - h), Vector2(x + w * 0.5, y - h * 0.35), Vector2(x - w * 0.5, y - h * 0.35)]), tree_color)
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - h * 0.7), Vector2(x + w * 0.62, y + 2), Vector2(x - w * 0.62, y + 2)]), tree_color)
		else:
			# Round deciduous silhouette.
			draw_circle(Vector2(x, y - h * 0.45), w * 0.6, tree_color)
			draw_circle(Vector2(x - w * 0.35, y - h * 0.3), w * 0.45, tree_color)
			draw_circle(Vector2(x + w * 0.35, y - h * 0.3), w * 0.45, tree_color)
		x += w * rng.randf_range(0.55, 0.95) / tree_density


func _draw_snow_caps() -> void:
	var cap := color.lerp(Color.WHITE, 0.7)
	var shade := color.lerp(Color.WHITE, 0.45)
	for i in range(1, _ridge.size() - 1):
		var p := _ridge[i]
		if p.y > base_y - amplitude * 0.62:
			continue
		var l := p.lerp(_ridge[i - 1], 0.28)
		var r := p.lerp(_ridge[i + 1], 0.28)
		var pts := PackedVector2Array([p, Vector2(r.x, height_at(r.x)), r.lerp(p, 0.3) + Vector2(0, 14), p.lerp(Vector2(p.x, r.y), 0.6) + Vector2(4, 0), l.lerp(p, 0.4) + Vector2(0, 16), Vector2(l.x, height_at(l.x))])
		if Geometry2D.triangulate_polygon(pts).size() > 0:
			draw_colored_polygon(pts, cap)
		var sh := PackedVector2Array([p, Vector2(r.x, height_at(r.x)), r.lerp(p, 0.3) + Vector2(0, 14), p.lerp(Vector2(p.x, r.y), 0.6) + Vector2(4, 0)])
		if Geometry2D.triangulate_polygon(sh).size() > 0:
			draw_colored_polygon(sh, shade)

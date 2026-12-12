class_name GroundLayer
extends Node2D
## The forest floor: meadow with gradient, winding dirt path, grass tufts,
## flowers and rocks. Static art, drawn once.

const TOP_Y := 690.0
const X_MIN := -900.0
const X_MAX := 2820.0
const BOTTOM := 1800.0

@export var seed_value := 11


func top_at(x: float) -> float:
	return TOP_Y + sin(x * 0.004) * 10.0 + sin(x * 0.011 + 1.3) * 5.0


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_draw_meadow()
	_draw_path(rng)
	_draw_rocks(rng)
	_draw_tufts(rng)
	_draw_flowers(rng)


func _draw_meadow() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var x := X_MIN
	while x <= X_MAX:
		pts.append(Vector2(x, top_at(x)))
		cols.append(Palette.GRASS_TOP)
		x += 20.0
	var top := pts.duplicate()
	pts.append(Vector2(X_MAX, BOTTOM))
	cols.append(Palette.GRASS_BOTTOM)
	pts.append(Vector2(X_MIN, BOTTOM))
	cols.append(Palette.GRASS_BOTTOM)
	draw_polygon(pts, cols)
	# Soft darker band right under the horizon line gives depth.
	draw_polyline(top, Palette.GRASS_DARK, 6.0, true)
	var shade := PackedVector2Array()
	for p in top:
		shade.append(p + Vector2(0, 4))
	for i in range(top.size() - 1, -1, -1):
		shade.append(top[i] + Vector2(0, 26))
	draw_colored_polygon(shade, Color(Palette.GRASS_DARK, 0.35))


func path_center(t: float) -> Vector2:
	# t in [0,1] from cabin (left) to the forest edge (right).
	var x := lerpf(-900.0, 2820.0, t)
	var y := 935.0 + sin(t * 9.0 + 0.4) * 26.0
	return Vector2(x, y)


func _draw_path(rng: RandomNumberGenerator) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := 120
	for i in steps + 1:
		var t := float(i) / float(steps)
		var c := path_center(t)
		var w := 64.0 + sin(t * 23.0) * 6.0
		left.append(c + Vector2(0, -w * 0.5))
		right.append(c + Vector2(0, w * 0.5))
	var poly := left.duplicate()
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	DrawUtils.outlined_polygon(self, poly, Palette.PATH, Palette.PATH_DARK, 4.0)
	# Wheel ruts and pebbles.
	var rut := PackedVector2Array()
	for i in steps + 1:
		rut.append(path_center(float(i) / float(steps)) + Vector2(0, 6))
	draw_polyline(rut, Color(Palette.PATH_DARK, 0.5), 3.0, true)
	for i in 140:
		var c := path_center(rng.randf())
		var p := c + Vector2(rng.randf_range(-20, 20), rng.randf_range(-22, 22))
		draw_circle(p, rng.randf_range(2.0, 4.5), Palette.PATH_DARK if rng.randf() < 0.6 else Palette.PATH.lightened(0.25))


func _draw_rocks(rng: RandomNumberGenerator) -> void:
	for x in [340.0, 1560.0, 1980.0, -120.0]:
		var y := top_at(x) + rng.randf_range(250, 330)
		var r := rng.randf_range(16, 26)
		var rock := PackedVector2Array([
			Vector2(x - r * 1.4, y), Vector2(x - r * 1.1, y - r * 0.8), Vector2(x - r * 0.2, y - r * 1.1),
			Vector2(x + r * 0.9, y - r * 0.7), Vector2(x + r * 1.4, y),
		])
		DrawUtils.outlined_polygon(self, rock, Palette.ROCK, Palette.OUTLINE, 3.5)
		draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.9, y - r * 0.65), Vector2(x - r * 0.2, y - r * 0.95), Vector2(x + r * 0.2, y - r * 0.55), Vector2(x - r * 0.6, y - r * 0.4)]), Palette.ROCK.lightened(0.3))
		draw_colored_polygon(DrawUtils.ellipse_points(Vector2(x + 4, y + 3), r * 1.5, r * 0.25), Palette.SHADOW)


func _draw_tufts(rng: RandomNumberGenerator) -> void:
	for i in 260:
		var x := rng.randf_range(X_MIN, X_MAX)
		var y := rng.randf_range(top_at(x) + 20.0, 1300.0)
		var s := lerpf(0.6, 1.4, inverse_lerp(TOP_Y, 1300.0, y))
		var col := Palette.GRASS_DARK if rng.randf() < 0.6 else Palette.GRASS_LIGHT
		for k in 3:
			var a := -PI * 0.5 + (k - 1) * 0.4 + rng.randf_range(-0.1, 0.1)
			var tip := Vector2(x, y) + Vector2(cos(a), sin(a)) * 12.0 * s
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5 * s, y), tip, Vector2(x + 2.5 * s, y)]), col)


func _draw_flowers(rng: RandomNumberGenerator) -> void:
	var colors := [Color(1, 1, 1), Color(1.0, 0.85, 0.3), Color(0.95, 0.55, 0.7), Color(0.65, 0.7, 1.0)]
	for i in 90:
		var x := rng.randf_range(X_MIN, X_MAX)
		var y := rng.randf_range(top_at(x) + 30.0, 1250.0)
		var c: Color = colors[rng.randi() % colors.size()]
		var s := lerpf(0.7, 1.3, inverse_lerp(TOP_Y, 1250.0, y))
		draw_line(Vector2(x, y), Vector2(x, y + 9 * s), Palette.GRASS_DARK, 2.0)
		for k in 5:
			var a := TAU * k / 5.0
			draw_circle(Vector2(x, y) + Vector2(cos(a), sin(a)) * 3.2 * s, 2.6 * s, c)
		draw_circle(Vector2(x, y), 2.0 * s, Palette.UI_GOLD)

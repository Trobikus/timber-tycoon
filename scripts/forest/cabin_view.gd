class_name CabinView
extends Node2D
## The lumberjack's starting log cabin. Origin = ground centre of the cabin.
## A warm lit window and chimney smoke make the start feel cosy.

const W := 230.0
const WALL_H := 130.0

var _smoke: CPUParticles2D


func _ready() -> void:
	_smoke = CPUParticles2D.new()
	_smoke.position = Vector2(W * 0.24, -WALL_H - 128)
	_smoke.texture = TextureFactory.get_texture(&"soft")
	_smoke.amount = 14
	_smoke.lifetime = 4.5
	_smoke.preprocess = 4.0
	_smoke.direction = Vector2(0.25, -1)
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 22.0
	_smoke.initial_velocity_max = 34.0
	_smoke.gravity = Vector2(9, -6)
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(1, 2.6))
	_smoke.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.95, 0.95, 0.75))
	ramp.set_color(1, Color(0.85, 0.88, 0.92, 0.0))
	_smoke.color_ramp = ramp
	add_child(_smoke)


func _draw() -> void:
	var half := W * 0.5
	draw_colored_polygon(DrawUtils.ellipse_points(Vector2(10, 4), half + 40, 18), Palette.SHADOW)
	# Stone foundation.
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(-half - 6, -16, W + 12, 18), 6), Palette.ROCK, Palette.OUTLINE, 4.0)
	# Log wall: back plate then individual logs.
	var wall := Rect2(-half, -WALL_H - 14, W, WALL_H)
	DrawUtils.outlined_polygon(self, PackedVector2Array([wall.position, wall.position + Vector2(W, 0), wall.end, wall.position + Vector2(0, WALL_H)]), Palette.WOOD_DARK, Palette.OUTLINE, 4.0)
	var log_h := WALL_H / 6.0
	for i in 6:
		var y := -14.0 - log_h * (i + 1)
		var log_rect := Rect2(-half - 10, y, W + 20, log_h - 2)
		var col := Palette.WOOD_MID if i % 2 == 0 else Palette.WOOD_MID.darkened(0.08)
		DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(log_rect, log_h * 0.45), col, Palette.OUTLINE, 3.0)
		draw_line(Vector2(-half + 4, y + log_h * 0.32), Vector2(half - 4, y + log_h * 0.32), Palette.WOOD_LIGHT.darkened(0.05), 2.0)
		DrawUtils.log_end(self, Vector2(-half - 6, y + log_h * 0.5 - 1), log_h * 0.48, 2.5)
		DrawUtils.log_end(self, Vector2(half + 6, y + log_h * 0.5 - 1), log_h * 0.48, 2.5)
	# Door.
	var door := DrawUtils.rounded_rect_points(Rect2(-half + 34, -14 - 92, 54, 92), 10)
	DrawUtils.outlined_polygon(self, door, Palette.WOOD_DARK.darkened(0.15), Palette.OUTLINE, 4.0)
	for k in 3:
		draw_line(Vector2(-half + 47 + k * 14, -100), Vector2(-half + 47 + k * 14, -18), Palette.WOOD_DARK.darkened(0.35), 2.0)
	draw_circle(Vector2(-half + 78, -60), 4, Palette.UI_GOLD)
	# Window with warm light and glow.
	var win := Rect2(half - 92, -WALL_H + 22, 60, 52)
	draw_circle(win.get_center(), 60, Color(1.0, 0.8, 0.4, 0.12))
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(win, 6), Color(1.0, 0.84, 0.45), Palette.OUTLINE, 4.0)
	draw_colored_polygon(PackedVector2Array([win.position + Vector2(4, 4), win.position + Vector2(24, 4), win.position + Vector2(8, 26), win.position + Vector2(4, 26)]), Color(1, 0.95, 0.75))
	draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), Palette.WOOD_DARK, 4.0)
	draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), Palette.WOOD_DARK, 4.0)
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(win.position.x - 6, win.end.y, win.size.x + 12, 9), 3), Palette.WOOD_MID, Palette.OUTLINE, 3.0)
	# Chimney (behind roof edge visually drawn first, then roof).
	var ch := Rect2(W * 0.24 - 18, -WALL_H - 128, 36, 80)
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(ch, 4), Color(0.6, 0.42, 0.36), Palette.OUTLINE, 4.0)
	for r in 4:
		draw_line(Vector2(ch.position.x, ch.position.y + 18 + r * 16), Vector2(ch.end.x, ch.position.y + 18 + r * 16), Color(0.45, 0.3, 0.26), 2.0)
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(ch.position.x - 5, ch.position.y - 6, ch.size.x + 10, 12), 3), Color(0.5, 0.36, 0.3), Palette.OUTLINE, 3.0)
	# Roof.
	var roof := PackedVector2Array([Vector2(-half - 34, -WALL_H - 6), Vector2(0, -WALL_H - 104), Vector2(half + 34, -WALL_H - 6), Vector2(half + 22, -WALL_H + 6), Vector2(-half - 22, -WALL_H + 6)])
	DrawUtils.outlined_polygon(self, roof, Color(0.62, 0.25, 0.18), Palette.OUTLINE, 4.5)
	for k in 4:
		var t := float(k + 1) / 5.0
		var y := lerpf(-WALL_H - 104, -WALL_H, t)
		var hw := lerpf(0, half + 30, t)
		draw_line(Vector2(-hw, y), Vector2(hw, y), Color(0.5, 0.18, 0.13), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-half - 22, -WALL_H - 10), Vector2(0, -WALL_H - 98), Vector2(-10, -WALL_H - 80), Vector2(-half, -WALL_H - 6)]), Color(0.75, 0.35, 0.25))

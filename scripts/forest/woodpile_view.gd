class_name WoodpileView
extends Node2D
## A stack of logs beside the cabin that grows with the player's wood stock:
## progress is visible in the world, not only in numbers.

const MAX_LOGS := 21
const LOG_R := 15.0

var _count := 0


## Logs shown grow logarithmically so the pile keeps changing over many magnitudes.
static func logs_for(wood: float) -> int:
	if wood <= 0.0:
		return 0
	return clampi(int(floor(1.0 + log(wood + 1.0) / log(10.0) * 5.0)), 1, MAX_LOGS)


func set_wood(amount: float) -> void:
	var n := logs_for(amount)
	if n == _count:
		return
	var grew := n > _count
	_count = n
	queue_redraw()
	if grew:
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.06, 0.94), 0.07)
		tw.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	draw_colored_polygon(DrawUtils.ellipse_points(Vector2(0, 4), 110, 14), Palette.SHADOW)
	# Base plank and support posts that grow with the pile height.
	var rows := 0
	var n := _count
	while n > 0:
		n -= 6 - rows
		rows += 1
	var post_h := 34.0 + rows * LOG_R * 1.72
	for x in [-100.0, 100.0]:
		DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(x - 5, -post_h, 10, post_h + 2), 3), Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
	DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(-106, -6, 212, 9), 3), Palette.WOOD_MID, Palette.OUTLINE, 3.0)
	# Pyramid rows from bottom: 6,5,4,3,2,1 logs.
	var remaining := _count
	var row := 0
	while remaining > 0 and row < 6:
		var in_row := mini(6 - row, remaining)
		var row_w := (6 - row) * LOG_R * 2.0
		for i in in_row:
			var x := -row_w * 0.5 + LOG_R + i * LOG_R * 2.0
			var y := -LOG_R - 6.0 - row * LOG_R * 1.72
			DrawUtils.log_end(self, Vector2(x, y), LOG_R, 3.0)
		remaining -= in_row
		row += 1

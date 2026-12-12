class_name ResourceIcon
extends Control
## Vector icons for the UI, drawn procedurally so they scale crisply.

enum Kind { WOOD, COIN, XP, AXE }

@export var kind: Kind = Kind.WOOD
var tool_def: ToolDefinition


func _init(icon_kind: Kind = Kind.WOOD, icon_size: float = 44.0) -> void:
	kind = icon_kind
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	match kind:
		Kind.WOOD:
			var body := DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.42, c.y - s * 0.2, s * 0.7, s * 0.4), s * 0.2)
			DrawUtils.outlined_polygon(self, body, Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
			draw_line(c + Vector2(-s * 0.3, -s * 0.06), c + Vector2(s * 0.12, -s * 0.06), Palette.WOOD_MID, 2.0)
			draw_line(c + Vector2(-s * 0.25, s * 0.07), c + Vector2(s * 0.05, s * 0.07), Palette.WOOD_MID, 2.0)
			DrawUtils.log_end(self, c + Vector2(s * 0.26, 0), s * 0.2, 3.0)
		Kind.COIN:
			DrawUtils.outlined_circle(self, c, s * 0.4, Palette.UI_GOLD.darkened(0.2), Palette.OUTLINE, 3.0)
			draw_circle(c + Vector2(-s * 0.02, -s * 0.03), s * 0.33, Palette.UI_GOLD)
			# Tiny pine emblem.
			var tri := PackedVector2Array([c + Vector2(0, -s * 0.22), c + Vector2(s * 0.15, s * 0.12), c + Vector2(-s * 0.15, s * 0.12)])
			draw_colored_polygon(tri, Palette.UI_GOLD.darkened(0.35))
			draw_rect(Rect2(c + Vector2(-s * 0.03, s * 0.12), Vector2(s * 0.06, s * 0.08)), Palette.UI_GOLD.darkened(0.35))
			draw_arc(c, s * 0.3, -2.6, -1.6, 8, Color(1, 1, 1, 0.7), 2.5)
		Kind.XP:
			DrawUtils.outlined_polygon(self, DrawUtils.star_points(c, s * 0.44, s * 0.2), Palette.XP_BAR, Palette.OUTLINE, 3.0)
			draw_colored_polygon(DrawUtils.star_points(c + Vector2(-s * 0.03, -s * 0.04), s * 0.24, s * 0.11), Palette.XP_BAR.lightened(0.45))
		Kind.AXE:
			var head_c := tool_def.head_color if tool_def else Palette.ROCK
			var edge_c := tool_def.edge_color if tool_def else Color.WHITE
			var handle_c := tool_def.handle_color if tool_def else Palette.WOOD_MID
			var handle := DrawUtils.capsule(c + Vector2(-s * 0.28, s * 0.36), c + Vector2(s * 0.18, -s * 0.34), s * 0.06)
			DrawUtils.outlined_polygon(self, handle, handle_c, Palette.OUTLINE, 3.0)
			var head := PackedVector2Array([c + Vector2(s * 0.02, -s * 0.38), c + Vector2(s * 0.24, -s * 0.2), c + Vector2(s * 0.44, -s * 0.36), c + Vector2(s * 0.44, s * 0.02), c + Vector2(s * 0.24, -s * 0.1), c + Vector2(-s * 0.02, -s * 0.18)])
			DrawUtils.outlined_polygon(self, head, head_c, Palette.OUTLINE, 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.36, -s * 0.32), c + Vector2(s * 0.44, -s * 0.36), c + Vector2(s * 0.44, s * 0.02), c + Vector2(s * 0.36, -s * 0.04)]), edge_c)

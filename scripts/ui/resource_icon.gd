class_name ResourceIcon
extends Control
## Vector icons for the UI, drawn procedurally so they scale crisply.

enum Kind { WOOD, COIN, XP, AXE, PAUSE, GEAR, WHETSTONE, BOOT, TRADE, SWING, LOCK, SAPLING, HELPER, CART, MOON, SHED }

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
		Kind.PAUSE:
			for x in [-0.16, 0.16]:
				DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(c.x + x * s - s * 0.09, c.y - s * 0.3, s * 0.18, s * 0.6), s * 0.05), Palette.UI_TEXT, Palette.OUTLINE, 3.0)
		Kind.GEAR:
			var pts := PackedVector2Array()
			for i in 32:
				var a := TAU * i / 32.0
				var r := s * (0.42 if (i / 2) % 2 == 0 else 0.32)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			DrawUtils.outlined_polygon(self, pts, Palette.UI_TEXT, Palette.OUTLINE, 3.0)
			DrawUtils.outlined_circle(self, c, s * 0.13, Palette.UI_PANEL_LIGHT, Palette.OUTLINE, 3.0)
		Kind.WHETSTONE:
			var stone := DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.42, c.y - s * 0.02, s * 0.84, s * 0.28), s * 0.08)
			DrawUtils.outlined_polygon(self, stone, Color(0.55, 0.6, 0.68), Palette.OUTLINE, 3.0)
			draw_line(c + Vector2(-s * 0.32, s * 0.06), c + Vector2(s * 0.3, s * 0.06), Color(0.75, 0.8, 0.86), 2.0)
			var blade := PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.06), c + Vector2(-s * 0.05, -s * 0.42), c + Vector2(s * 0.32, -s * 0.3), c + Vector2(s * 0.1, -s * 0.06)])
			DrawUtils.outlined_polygon(self, blade, Palette.ROCK.lightened(0.2), Palette.OUTLINE, 3.0)
			for k in 3:
				var p := c + Vector2(s * (0.2 + k * 0.08), -s * (0.4 + k * 0.03))
				draw_colored_polygon(DrawUtils.star_points(p, s * 0.08, s * 0.03, 4), Palette.UI_GOLD)
		Kind.BOOT:
			var boot := PackedVector2Array([c + Vector2(-s * 0.22, -s * 0.38), c + Vector2(s * 0.06, -s * 0.38), c + Vector2(s * 0.08, s * 0.06), c + Vector2(s * 0.4, s * 0.14), c + Vector2(s * 0.4, s * 0.32), c + Vector2(-s * 0.24, s * 0.32)])
			DrawUtils.outlined_polygon(self, boot, Palette.BOOTS.lightened(0.15), Palette.OUTLINE, 3.0)
			draw_line(c + Vector2(-s * 0.24, s * 0.24), c + Vector2(s * 0.4, s * 0.24), Palette.BOOTS.darkened(0.4), 3.0)
			for k in 3:
				draw_line(c + Vector2(-s * 0.46, -s * 0.2 + k * s * 0.18), c + Vector2(-s * 0.3, -s * 0.2 + k * s * 0.18), Palette.UI_TEXT, 2.5)
		Kind.TRADE:
			DrawUtils.outlined_circle(self, c + Vector2(-s * 0.12, s * 0.08), s * 0.28, Palette.UI_GOLD.darkened(0.15), Palette.OUTLINE, 3.0)
			draw_circle(c + Vector2(-s * 0.14, s * 0.06), s * 0.21, Palette.UI_GOLD)
			var arrow := PackedVector2Array([c + Vector2(s * 0.16, -s * 0.06), c + Vector2(s * 0.3, -s * 0.06), c + Vector2(s * 0.3, -s * 0.28), c + Vector2(s * 0.44, -s * 0.28), c + Vector2(s * 0.23, -s * 0.46), c + Vector2(s * 0.02, -s * 0.28), c + Vector2(s * 0.16, -s * 0.28)])
			DrawUtils.outlined_polygon(self, arrow, Palette.UI_GREEN.lightened(0.2), Palette.OUTLINE, 3.0)
		Kind.SWING:
			for k in 3:
				draw_arc(c + Vector2(s * 0.05, s * 0.1), s * (0.28 + k * 0.08), -2.6, -1.4, 10, Color(Palette.UI_TEXT, 0.9 - k * 0.25), 3.0)
			var h2 := DrawUtils.capsule(c + Vector2(-s * 0.1, s * 0.4), c + Vector2(s * 0.12, -s * 0.12), s * 0.055)
			DrawUtils.outlined_polygon(self, h2, Palette.WOOD_MID, Palette.OUTLINE, 3.0)
			var hd := PackedVector2Array([c + Vector2(s * 0.02, -s * 0.2), c + Vector2(s * 0.36, -s * 0.3), c + Vector2(s * 0.38, s * 0.04), c + Vector2(s * 0.12, -s * 0.02)])
			DrawUtils.outlined_polygon(self, hd, Palette.ROCK.lightened(0.15), Palette.OUTLINE, 3.0)
		Kind.SAPLING:
			var mound := PackedVector2Array([c + Vector2(-s * 0.4, s * 0.38), c + Vector2(-s * 0.25, s * 0.2), c + Vector2(s * 0.25, s * 0.2), c + Vector2(s * 0.4, s * 0.38)])
			DrawUtils.outlined_polygon(self, mound, Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
			draw_line(c + Vector2(0, s * 0.22), c + Vector2(0, -s * 0.12), Palette.OUTLINE, 6.0)
			draw_line(c + Vector2(0, s * 0.22), c + Vector2(0, -s * 0.12), Palette.GRASS_DARK, 3.0)
			for side in [-1.0, 1.0]:
				var leaf := DrawUtils.ellipse_points(Vector2.ZERO, s * 0.2, s * 0.1, 16)
				var xf := Transform2D(side * -0.5, c + Vector2(side * s * 0.17, -s * 0.18))
				DrawUtils.outlined_polygon(self, xf * leaf, Palette.GRASS_LIGHT if side < 0 else Palette.GRASS_TOP, Palette.OUTLINE, 3.0)
		Kind.HELPER:
			# Worker head with a hard hat.
			DrawUtils.outlined_circle(self, c + Vector2(0, s * 0.08), s * 0.26, Palette.SKIN, Palette.OUTLINE, 3.0)
			draw_circle(c + Vector2(s * 0.09, s * 0.06), s * 0.035, Palette.OUTLINE)
			draw_arc(c + Vector2(s * 0.02, s * 0.12), s * 0.1, 0.3, 2.4, 8, Palette.OUTLINE, 2.0)
			var hat := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				hat.append(c + Vector2(cos(a) * s * 0.3, -s * 0.06 + sin(a) * s * 0.28))
			DrawUtils.outlined_polygon(self, hat, Palette.UI_ORANGE, Palette.OUTLINE, 3.0)
			DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.42, c.y - s * 0.1, s * 0.84, s * 0.1), s * 0.04), Palette.UI_ORANGE.darkened(0.15), Palette.OUTLINE, 3.0)
		Kind.CART:
			var bed := DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.42, c.y - s * 0.12, s * 0.7, s * 0.22), s * 0.04)
			DrawUtils.outlined_polygon(self, bed, Palette.WOOD_MID, Palette.OUTLINE, 3.0)
			for k in 2:
				DrawUtils.log_end(self, c + Vector2(-s * 0.24 + k * s * 0.26, -s * 0.2), s * 0.11, 2.5)
			draw_line(c + Vector2(s * 0.28, -s * 0.02), c + Vector2(s * 0.46, -s * 0.12), Palette.OUTLINE, 4.0)
			DrawUtils.outlined_circle(self, c + Vector2(-s * 0.08, s * 0.2), s * 0.16, Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
			draw_circle(c + Vector2(-s * 0.08, s * 0.2), s * 0.04, Palette.OUTLINE)
		Kind.MOON:
			var moon := _crescent(c + Vector2(-s * 0.04, s * 0.02), s * 0.36, c + Vector2(s * 0.12, -s * 0.08), s * 0.27)
			DrawUtils.outlined_polygon(self, moon, Palette.UI_GOLD.lightened(0.2), Palette.OUTLINE, 3.0)
			draw_colored_polygon(DrawUtils.star_points(c + Vector2(s * 0.3, -s * 0.28), s * 0.1, s * 0.04, 4), Palette.UI_TEXT)
		Kind.SHED:
			var roof := PackedVector2Array([c + Vector2(-s * 0.44, -s * 0.02), c + Vector2(0, -s * 0.4), c + Vector2(s * 0.44, -s * 0.02)])
			var walls := DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.34, c.y - s * 0.06, s * 0.68, s * 0.42), s * 0.03)
			DrawUtils.outlined_polygon(self, walls, Palette.WOOD_MID, Palette.OUTLINE, 3.0)
			DrawUtils.outlined_polygon(self, roof, Color(0.72, 0.25, 0.2), Palette.OUTLINE, 3.0)
			draw_line(c + Vector2(-s * 0.12, s * 0.34), c + Vector2(s * 0.2, s * 0.02), Palette.ROCK.lightened(0.2), 4.0)
			draw_line(c + Vector2(s * 0.1, s * 0.34), c + Vector2(s * 0.12, s * 0.02), Palette.WOOD_DARK, 4.0)
		Kind.LOCK:
			draw_arc(c + Vector2(0, -s * 0.08), s * 0.18, PI, TAU, 12, Palette.OUTLINE, s * 0.12)
			draw_arc(c + Vector2(0, -s * 0.08), s * 0.18, PI, TAU, 12, Palette.ROCK, s * 0.06)
			DrawUtils.outlined_polygon(self, DrawUtils.rounded_rect_points(Rect2(c.x - s * 0.28, c.y - s * 0.08, s * 0.56, s * 0.44), s * 0.08), Palette.UI_GOLD.darkened(0.15), Palette.OUTLINE, 3.0)
			draw_circle(c + Vector2(0, s * 0.12), s * 0.06, Palette.OUTLINE)
		Kind.AXE:
			var head_c := tool_def.head_color if tool_def else Palette.ROCK
			var edge_c := tool_def.edge_color if tool_def else Color.WHITE
			var handle_c := tool_def.handle_color if tool_def else Palette.WOOD_MID
			var handle := DrawUtils.capsule(c + Vector2(-s * 0.28, s * 0.36), c + Vector2(s * 0.18, -s * 0.34), s * 0.06)
			DrawUtils.outlined_polygon(self, handle, handle_c, Palette.OUTLINE, 3.0)
			var head := PackedVector2Array([c + Vector2(s * 0.02, -s * 0.38), c + Vector2(s * 0.24, -s * 0.2), c + Vector2(s * 0.44, -s * 0.36), c + Vector2(s * 0.44, s * 0.02), c + Vector2(s * 0.24, -s * 0.1), c + Vector2(-s * 0.02, -s * 0.18)])
			DrawUtils.outlined_polygon(self, head, head_c, Palette.OUTLINE, 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.36, -s * 0.32), c + Vector2(s * 0.44, -s * 0.36), c + Vector2(s * 0.44, s * 0.02), c + Vector2(s * 0.36, -s * 0.04)]), edge_c)


## Crescent outline: the part of circle (oc, orad) not covered by circle (ic, irad).
## Built from the outer arc outside the inner circle and the inner arc inside the
## outer circle, so the polygon never self-intersects.
static func _crescent(oc: Vector2, orad: float, ic: Vector2, irad: float, steps: int = 48) -> PackedVector2Array:
	var outer: Array[Vector2] = []
	var start := 0
	var inside_before := true
	for i in steps:
		var p := oc + Vector2.from_angle(TAU * i / steps) * orad
		var keep := p.distance_to(ic) > irad
		if keep:
			if inside_before:
				start = outer.size()
			outer.append(p)
		inside_before = not keep
	# Rotate so the arc is contiguous (it may wrap around angle 0).
	var arc: Array[Vector2] = outer.slice(start) + outer.slice(0, start)
	var inner: Array[Vector2] = []
	var a0: float = (arc.back() - ic).angle()
	var a1: float = (arc.front() - ic).angle()
	while a1 < a0:
		a1 += TAU
	# Walk the inner circle from the arc end back to the arc start through the
	# side facing the outer circle (the shorter way inside it).
	var mid: float = a0 + (a1 - a0) * 0.5
	var p_mid := ic + Vector2.from_angle(mid) * irad
	if p_mid.distance_to(oc) > orad:
		a1 -= TAU
	for i in range(1, steps):
		var a := lerpf(a0, a1, float(i) / steps)
		inner.append(ic + Vector2.from_angle(a) * irad)
	return PackedVector2Array(arc + inner)

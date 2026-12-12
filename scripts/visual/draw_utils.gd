class_name DrawUtils
extends RefCounted
## Vector drawing helpers for the cartoon style: outlined shapes, ellipses,
## blobs. All functions draw into any CanvasItem during its _draw().


static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(segments)
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts[i] = center + Vector2(cos(a) * rx, sin(a) * ry)
	return pts


static func rounded_rect_points(rect: Rect2, radius: float, corner_segments: int = 5) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(rect.size.x - r, r), -PI * 0.5],
		[rect.position + Vector2(rect.size.x - r, rect.size.y - r), 0.0],
		[rect.position + Vector2(r, rect.size.y - r), PI * 0.5],
		[rect.position + Vector2(r, r), PI],
	]
	for c in corners:
		for i in corner_segments + 1:
			var a: float = c[1] + (PI * 0.5) * float(i) / float(corner_segments)
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * r)
	return pts


## Fills a polygon and draws a rounded outline around it.
static func outlined_polygon(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: Color = Palette.OUTLINE, width: float = 4.0) -> void:
	if width > 0.0:
		for poly in Geometry2D.offset_polygon(pts, width, Geometry2D.JOIN_ROUND):
			ci.draw_colored_polygon(poly, outline)
	ci.draw_colored_polygon(pts, fill)


static func outline_only(ci: CanvasItem, pts: PackedVector2Array, outline: Color = Palette.OUTLINE, width: float = 4.0) -> void:
	for poly in Geometry2D.offset_polygon(pts, width, Geometry2D.JOIN_ROUND):
		ci.draw_colored_polygon(poly, outline)


static func outlined_circle(ci: CanvasItem, c: Vector2, r: float, fill: Color, outline: Color = Palette.OUTLINE, width: float = 4.0) -> void:
	if width > 0.0:
		ci.draw_circle(c, r + width, outline)
	ci.draw_circle(c, r, fill)


static func outlined_ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, fill: Color, outline: Color = Palette.OUTLINE, width: float = 4.0) -> void:
	if width > 0.0:
		ci.draw_colored_polygon(ellipse_points(c, rx + width, ry + width), outline)
	ci.draw_colored_polygon(ellipse_points(c, rx, ry), fill)


## Tapered limb/trunk shape between two points.
static func tapered_quad(a: Vector2, b: Vector2, width_a: float, width_b: float) -> PackedVector2Array:
	var dir := (b - a).normalized()
	var n := Vector2(-dir.y, dir.x)
	return PackedVector2Array([a + n * width_a * 0.5, b + n * width_b * 0.5, b - n * width_b * 0.5, a - n * width_a * 0.5])


## Capsule (rounded limb) polygon.
static func capsule(a: Vector2, b: Vector2, radius: float, segments: int = 8) -> PackedVector2Array:
	var dir := (b - a).normalized()
	var ang := dir.angle()
	var pts := PackedVector2Array()
	for i in segments + 1:
		var t := ang - PI * 0.5 + PI * float(i) / float(segments)
		pts.append(b + Vector2(cos(t), sin(t)) * radius)
	for i in segments + 1:
		var t := ang + PI * 0.5 + PI * float(i) / float(segments)
		pts.append(a + Vector2(cos(t), sin(t)) * radius)
	return pts


## Five-pointed star.
static func star_points(c: Vector2, r_outer: float, r_inner: float, points: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := r_outer if i % 2 == 0 else r_inner
		var a := -PI * 0.5 + PI * float(i) / float(points)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## Log end (cross-section) with year rings.
static func log_end(ci: CanvasItem, c: Vector2, r: float, outline_w: float = 3.0) -> void:
	outlined_circle(ci, c, r, Palette.WOOD_LIGHT, Palette.OUTLINE, outline_w)
	ci.draw_arc(c, r * 0.92, 0, TAU, 24, Palette.WOOD_DARK, maxf(1.5, r * 0.16))
	ci.draw_arc(c, r * 0.6, 0, TAU, 20, Palette.WOOD_RING, maxf(1.0, r * 0.08))
	ci.draw_arc(c, r * 0.3, 0, TAU, 16, Palette.WOOD_RING, maxf(1.0, r * 0.07))

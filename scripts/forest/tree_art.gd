class_name TreeArt
extends RefCounted
## Procedural cartoon tree painter. Everything is derived from the species
## data and a seed, so each tree is unique yet reproducible.
## Coordinates: origin = cut line on the trunk, negative y = up.

const OUTLINE_W := 4.0


static func paint(ci: CanvasItem, species: TreeSpecies, seed_value: int) -> void:
	if species == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var size := rng.randf_range(0.9, 1.1)
	match species.shape:
		TreeSpecies.Shape.CONIFER:
			_paint_conifer(ci, species, rng, size)
		TreeSpecies.Shape.SLENDER:
			_paint_slender(ci, species, rng, size)
		_:
			_paint_round(ci, species, rng, size)


## Total visual height (for hit boxes and particle spawn points).
static func crown_center(species: TreeSpecies) -> Vector2:
	match species.shape:
		TreeSpecies.Shape.CONIFER:
			return Vector2(0, -species.height * 0.55)
		TreeSpecies.Shape.SLENDER:
			return Vector2(0, -species.height * 0.66)
		_:
			return Vector2(0, -species.height * 0.66)


static func _trunk(ci: CanvasItem, s: TreeSpecies, top_y: float, base_w: float, top_w: float, lean: float) -> void:
	var pts := PackedVector2Array([
		Vector2(-base_w * 0.5 - 6, 8), Vector2(-base_w * 0.5, -10),
		Vector2(-top_w * 0.5 + lean, top_y), Vector2(top_w * 0.5 + lean, top_y),
		Vector2(base_w * 0.5, -10), Vector2(base_w * 0.5 + 6, 8),
	])
	DrawUtils.outlined_polygon(ci, pts, s.trunk_color, Palette.OUTLINE, OUTLINE_W)
	# Shaded right side.
	var shade := PackedVector2Array([
		Vector2(base_w * 0.12, 8), Vector2(base_w * 0.18, -10), Vector2(top_w * 0.12 + lean, top_y),
		Vector2(top_w * 0.5 + lean, top_y), Vector2(base_w * 0.5, -10), Vector2(base_w * 0.5 + 6, 8),
	])
	ci.draw_colored_polygon(shade, s.trunk_detail_color)


static func _branch(ci: CanvasItem, s: TreeSpecies, from: Vector2, to: Vector2, w: float) -> void:
	var quad := DrawUtils.tapered_quad(from, to, w, w * 0.35)
	DrawUtils.outlined_polygon(ci, quad, s.trunk_color, Palette.OUTLINE, 3.0)


# --- Round deciduous (oak) -------------------------------------------------

static func _paint_round(ci: CanvasItem, s: TreeSpecies, rng: RandomNumberGenerator, size: float) -> void:
	var h := s.height * size
	var cw := s.crown_width * size
	var crown_c := Vector2(rng.randf_range(-8, 8), -h * 0.66)
	var lean := crown_c.x * 0.5
	_trunk(ci, s, -h * 0.5, s.trunk_width * size, s.trunk_width * size * 0.6, lean)
	_branch(ci, s, Vector2(lean * 0.6, -h * 0.4), crown_c + Vector2(-cw * 0.28, cw * 0.05), s.trunk_width * 0.4)
	_branch(ci, s, Vector2(lean * 0.7, -h * 0.45), crown_c + Vector2(cw * 0.3, -cw * 0.02), s.trunk_width * 0.36)
	var blobs := _crown_blobs(rng, crown_c, cw * 0.5, cw * 0.4, 10, 0.27, 0.38, cw)
	_paint_blob_crown(ci, s, blobs, rng)
	# A few acorn-like accents for character.
	for i in 3:
		var p := crown_c + Vector2(rng.randf_range(-cw * 0.3, cw * 0.3), rng.randf_range(-cw * 0.15, cw * 0.25))
		ci.draw_circle(p, 4.0 * size, s.foliage_dark.darkened(0.25))


# --- Slender (birch) ---------------------------------------------------------

static func _paint_slender(ci: CanvasItem, s: TreeSpecies, rng: RandomNumberGenerator, size: float) -> void:
	var h := s.height * size
	var cw := s.crown_width * size
	var bend := rng.randf_range(-12, 12)
	var top := Vector2(bend, -h * 0.82)
	var tw := s.trunk_width * size
	var trunk := PackedVector2Array([
		Vector2(-tw * 0.5 - 4, 8), Vector2(-tw * 0.5, -10), Vector2(bend * 0.5 - tw * 0.42, -h * 0.45),
		top + Vector2(-tw * 0.22, 0), top + Vector2(tw * 0.22, 0), Vector2(bend * 0.5 + tw * 0.42, -h * 0.45),
		Vector2(tw * 0.5, -10), Vector2(tw * 0.5 + 4, 8),
	])
	# Branches behind crown.
	for i in 4:
		var y := -h * rng.randf_range(0.45, 0.75)
		var x := bend * (-y / h)
		var dir := -1.0 if i % 2 == 0 else 1.0
		_branch(ci, s, Vector2(x, y), Vector2(x + dir * cw * rng.randf_range(0.25, 0.4), y - rng.randf_range(20, 50)), tw * 0.35)
	DrawUtils.outlined_polygon(ci, trunk, s.trunk_color, Palette.OUTLINE, OUTLINE_W)
	# Birch bark marks.
	for i in 9:
		var t := rng.randf_range(0.05, 0.75)
		var y := -h * t
		var cx := bend * t / 0.82 * 0.9
		var w := tw * rng.randf_range(0.3, 0.6)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x0 := cx + side * tw * 0.5 * (1.0 - t * 0.4) - side * w
		var mark := PackedVector2Array([
			Vector2(x0, y), Vector2(x0 + side * w, y - 2), Vector2(x0 + side * w, y + 4), Vector2(x0 + side * w * 0.3, y + 3),
		])
		ci.draw_colored_polygon(mark, s.trunk_detail_color)
	var crown_c := Vector2(bend * 0.9, -h * 0.68)
	var blobs := _crown_blobs(rng, crown_c, cw * 0.42, cw * 0.62, 12, 0.2, 0.3, cw)
	_paint_blob_crown(ci, s, blobs, rng)


# --- Conifer (pine) ----------------------------------------------------------

static func _paint_conifer(ci: CanvasItem, s: TreeSpecies, rng: RandomNumberGenerator, size: float) -> void:
	var h := s.height * size
	var cw := s.crown_width * size
	var tw := s.trunk_width * size
	_trunk(ci, s, -h * 0.3, tw, tw * 0.7, 0.0)
	var tiers := 4
	var bottom := -h * 0.2
	var tier_h := (h - h * 0.2) / float(tiers) * 1.35
	var polys: Array[PackedVector2Array] = []
	for i in tiers:
		var t := float(i) / float(tiers)
		var base_y := bottom - (h * 0.8) * t * 0.9
		var half := cw * 0.5 * (1.0 - t * 0.62) * rng.randf_range(0.94, 1.04)
		var apex := Vector2(rng.randf_range(-3, 3), base_y - tier_h)
		var pts := PackedVector2Array([apex])
		var teeth := 5
		# Right flank down to jagged bottom edge.
		pts.append(Vector2(half * 0.55, base_y - tier_h * 0.35))
		for k in teeth + 1:
			var u := 1.0 - 2.0 * float(k) / float(teeth)
			var x := half * u
			pts.append(Vector2(x, base_y + (6.0 if k % 2 == 0 else -4.0)))
		pts.append(Vector2(-half * 0.55, base_y - tier_h * 0.35))
		polys.append(pts)
	# Outline pass for all tiers, then fills from bottom to top.
	for pts in polys:
		DrawUtils.outline_only(ci, pts, Palette.OUTLINE, OUTLINE_W)
	for i in polys.size():
		var pts := polys[i]
		ci.draw_colored_polygon(pts, s.foliage_mid)
		# Shadow band on right half, highlight on left.
		var apex := pts[0]
		var right := PackedVector2Array([apex, pts[1]])
		for k in range(2, 5):
			right.append(pts[k])
		right.append(Vector2(apex.x + 4, pts[4].y))
		ci.draw_colored_polygon(right, s.foliage_dark)
		var hl := PackedVector2Array([apex + Vector2(-2, 10), pts[pts.size() - 1] + Vector2(8, 4), apex + Vector2(-pts[1].x * 0.18, (pts[1].y - apex.y) * 1.2)])
		if Geometry2D.triangulate_polygon(hl).size() > 0:
			ci.draw_colored_polygon(hl, s.foliage_light)
	# Tiny pine cones.
	for i in 2:
		var p := Vector2(rng.randf_range(-cw * 0.2, cw * 0.2), bottom - rng.randf_range(10, h * 0.35))
		DrawUtils.outlined_ellipse(ci, p, 4.0 * size, 6.0 * size, s.trunk_color, Palette.OUTLINE, 2.0)


# --- Shared blob crown -------------------------------------------------------

static func _crown_blobs(rng: RandomNumberGenerator, c: Vector2, rx: float, ry: float, count: int, rmin: float, rmax: float, cw: float) -> Array:
	var blobs := []
	# Central large blob guarantees a solid silhouette.
	blobs.append([c, cw * (rmax + 0.04)])
	for i in count:
		var a := TAU * float(i) / float(count) + rng.randf_range(-0.25, 0.25)
		var d := rng.randf_range(0.55, 0.85)
		var p := c + Vector2(cos(a) * rx * d, sin(a) * ry * d)
		blobs.append([p, cw * rng.randf_range(rmin, rmax)])
	return blobs


static func _paint_blob_crown(ci: CanvasItem, s: TreeSpecies, blobs: Array, rng: RandomNumberGenerator) -> void:
	for b in blobs:
		ci.draw_circle(b[0], b[1] + OUTLINE_W, Palette.OUTLINE)
	for b in blobs:
		ci.draw_circle(b[0], b[1], s.foliage_dark)
	# Mid-tone: offset up-left, smaller -> light comes from the sun (upper right in sky? keep top-left).
	for b in blobs:
		var p: Vector2 = b[0]
		var r: float = b[1]
		ci.draw_circle(p + Vector2(-r * 0.12, -r * 0.16), r * 0.8, s.foliage_mid)
	# Highlights on upper blobs only.
	var top_y := 1e9
	for b in blobs:
		top_y = minf(top_y, (b[0] as Vector2).y)
	for b in blobs:
		var p: Vector2 = b[0]
		var r: float = b[1]
		if p.y < top_y + r * 1.6:
			ci.draw_circle(p + Vector2(-r * 0.28, -r * 0.32), r * 0.42, s.foliage_light)
	# Leaf speckles for texture.
	for i in 14:
		var b: Array = blobs[rng.randi() % blobs.size()]
		var p: Vector2 = b[0] + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * b[1] * 0.6
		ci.draw_circle(p, rng.randf_range(2.5, 5.0), s.foliage_light if rng.randf() < 0.5 else s.foliage_dark)


# --- Stump ---------------------------------------------------------------------

static func paint_stump(ci: CanvasItem, s: TreeSpecies, show_top: bool) -> void:
	if s == null:
		return
	var w := s.trunk_width
	if s.shape == TreeSpecies.Shape.SLENDER:
		w *= 1.0
	var h := 22.0
	var body := PackedVector2Array([
		Vector2(-w * 0.5 - 7, h), Vector2(-w * 0.5, h - 10), Vector2(-w * 0.5, 0),
		Vector2(w * 0.5, 0), Vector2(w * 0.5, h - 10), Vector2(w * 0.5 + 7, h),
	])
	DrawUtils.outlined_polygon(ci, body, s.trunk_color, Palette.OUTLINE, OUTLINE_W)
	if show_top:
		DrawUtils.outlined_ellipse(ci, Vector2(0, 0), w * 0.5, w * 0.2, Palette.WOOD_LIGHT, Palette.OUTLINE, 3.0)
		ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(0, 0), w * 0.3, w * 0.11), Palette.WOOD_RING)
		ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(0, 0), w * 0.14, w * 0.05), Palette.WOOD_LIGHT)

class_name TextureFactory
extends RefCounted
## Builds small particle textures at runtime (no image files needed).
## Results are cached per kind.

static var _cache: Dictionary = {}


static func get_texture(kind: StringName) -> Texture2D:
	if _cache.has(kind):
		return _cache[kind]
	var img: Image
	match kind:
		&"chip":
			img = _chip()
		&"leaf":
			img = _leaf()
		&"soft":
			img = _soft_circle(32)
		&"log":
			img = _log()
		&"spark":
			img = _soft_circle(12, 2.5)
		&"knob":
			img = _knob(28, Palette.UI_TEXT)
		&"knob_hover":
			img = _knob(28, Color.WHITE)
		&"toggle_on":
			img = _toggle(true)
		&"toggle_off":
			img = _toggle(false)
		_:
			img = _soft_circle(16)
	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex


static func _blank(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## Smooth coverage of a signed distance (negative = inside) for anti-aliasing.
static func _cov(d: float) -> float:
	return clampf(0.5 - d, 0.0, 1.0)


static func _soft_circle(size: int, power: float = 1.6) -> Image:
	var img := _blank(size, size)
	var c := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / (size * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), power)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


## White chip with darker rim: tinted per particle via colour ramps.
static func _chip() -> Image:
	var w := 18
	var h := 10
	var img := _blank(w, h)
	var c := Vector2((w - 1) * 0.5, (h - 1) * 0.5)
	for y in h:
		for x in w:
			var p := Vector2(x, y) - c
			var d := Vector2(p.x / (w * 0.5 - 0.5), p.y / (h * 0.5 - 0.5)).length()
			var sd := (d - 1.0) * h * 0.5
			var a := _cov(sd)
			if a <= 0.0:
				continue
			var rim := _cov(-(sd + 1.6))
			var shade := lerpf(0.62, 1.0, rim)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	return img


static func _leaf() -> Image:
	var w := 16
	var h := 24
	var img := _blank(w, h)
	for y in h:
		for x in w:
			var t := float(y) / float(h - 1)
			var half := sin(t * PI) * (w * 0.5 - 1.0)
			var dx := absf(x - (w - 1) * 0.5)
			var a := _cov(dx - half)
			if a <= 0.0:
				continue
			var vein := 0.82 if dx < 0.8 else 1.0
			var shade := lerpf(0.8, 1.0, 1.0 - dx / maxf(half, 0.1)) * vein
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	return img


## Tiny log: bark body with a light end cap.
static func _log() -> Image:
	var w := 28
	var h := 14
	var img := _blank(w, h)
	var bark := Palette.WOOD_DARK
	var end := Palette.WOOD_LIGHT
	for y in h:
		for x in w:
			var cy := (h - 1) * 0.5
			var r := h * 0.5 - 0.5
			var inside := absf(y - cy) <= r and x >= 3 and x <= w - 4
			var cap := Vector2(x - (w - 4 - 1), y - cy).length() <= r
			var back := Vector2(x - 3, y - cy).length() <= r
			if cap:
				var ring := Vector2(x - (w - 5), y - cy).length()
				var col := end.darkened(0.25) if int(ring) % 3 == 2 else end
				img.set_pixel(x, y, col)
			elif inside or back:
				var stripe := 0.85 if (y % 4 == 0) else 1.0
				img.set_pixel(x, y, Color(bark.r * stripe, bark.g * stripe, bark.b * stripe, 1))
	return img


static func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var a := _cov(Vector2(x, y).distance_to(c) - r)
			if a <= 0.0:
				continue
			var base := img.get_pixel(x, y)
			img.set_pixel(x, y, base.blend(Color(col, col.a * a)))


static func _knob(size: int, face: Color) -> Image:
	var img := _blank(size, size)
	var c := Vector2((size - 1) * 0.5, (size - 1) * 0.5)
	_disc(img, c, size * 0.5 - 1.0, Palette.OUTLINE)
	_disc(img, c, size * 0.5 - 4.0, face)
	_disc(img, c + Vector2(-2, -2), size * 0.18, Color(1, 1, 1, 0.8))
	return img


static func _toggle(on: bool) -> Image:
	var w := 64
	var h := 34
	var img := _blank(w, h)
	var track := Palette.UI_GREEN if on else Palette.UI_DISABLED
	var r := h * 0.5 - 1.0
	for y in h:
		for x in w:
			var px := clampf(x, r, w - 1 - r)
			var d := Vector2(x, y).distance_to(Vector2(px, (h - 1) * 0.5))
			var a_out := _cov(d - r)
			if a_out <= 0.0:
				continue
			var col := Palette.OUTLINE if d > r - 3.0 else track
			img.set_pixel(x, y, Color(col, a_out))
	var knob_x := w - 1 - r if on else r
	_disc(img, Vector2(knob_x, (h - 1) * 0.5), r - 5.0, Palette.UI_TEXT)
	return img

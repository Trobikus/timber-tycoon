class_name FoliageCluster
extends Node2D
## Decorative bush / foreground foliage made of outlined blobs. Uses the
## shared wind shader so it moves with the trees.

@export var width := 220.0
@export var height := 120.0
@export var dark := Color(0.17, 0.4, 0.2)
@export var mid := Color(0.27, 0.55, 0.26)
@export var light := Color(0.5, 0.74, 0.32)
@export var seed_value := 3
@export var berries := false


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/wind_sway.gdshader")
	mat.set_shader_parameter("strength", 3.0)
	mat.set_shader_parameter("reference_height", 140.0)
	material = mat


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blobs := []
	var n := int(width / 34.0) + 3
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(-width * 0.5, width * 0.5, t)
		var arch := sin(t * PI)
		var r := rng.randf_range(0.32, 0.45) * height * (0.6 + 0.4 * arch)
		blobs.append([Vector2(x, -r * 0.8 - arch * height * 0.35), r])
	for b in blobs:
		draw_circle(b[0], b[1] + 4.0, Palette.OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-width * 0.5 - 4, 0), Vector2(width * 0.5 + 4, 0), Vector2(width * 0.5, -10), Vector2(-width * 0.5, -10)]), Palette.OUTLINE)
	for b in blobs:
		draw_circle(b[0], b[1], dark)
	for b in blobs:
		draw_circle(b[0] + Vector2(-b[1] * 0.12, -b[1] * 0.18), b[1] * 0.78, mid)
	for b in blobs:
		draw_circle(b[0] + Vector2(-b[1] * 0.3, -b[1] * 0.35), b[1] * 0.36, light)
	if berries:
		for i in 7:
			var b: Array = blobs[rng.randi() % blobs.size()]
			DrawUtils.outlined_circle(self, b[0] + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.4, 0.3)) * b[1], 5.0, Color(0.85, 0.15, 0.2), Palette.OUTLINE, 2.0)

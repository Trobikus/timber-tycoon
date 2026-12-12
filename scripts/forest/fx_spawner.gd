class_name FxSpawner
extends Node2D
## Fire-and-forget particle effects and floating texts.
## Each burst is a one-shot CPUParticles2D (works on GL Compatibility, Web
## and mobile) that frees itself when finished.


func wood_chips(pos: Vector2, direction: float, tint: Color) -> void:
	var p := _burst(pos, &"chip", 12, 0.9)
	p.direction = Vector2(-direction, -0.7)
	p.spread = 38.0
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 480.0
	p.gravity = Vector2(0, 1300)
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.add_point(0.75, Color.WHITE)
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	p.color_initial_ramp = _ramp(Palette.WOOD_LIGHT, tint.lerp(Palette.WOOD_MID, 0.5))
	_finish(p)


func leaves(pos: Vector2, dark: Color, light: Color, count: int = 6) -> void:
	var p := _burst(pos, &"leaf", count, 2.6)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 60.0
	p.direction = Vector2(0.3, -1)
	p.spread = 70.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(18, 110)
	p.damping_min = 20.0
	p.damping_max = 40.0
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	p.color_initial_ramp = _ramp(dark, light)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	_finish(p)


func dust(pos: Vector2, width: float) -> void:
	var p := _burst(pos, &"soft", 26, 1.4)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, 8)
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 160.0
	p.gravity = Vector2(0, -20)
	p.damping_min = 60.0
	p.damping_max = 90.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.8))
	curve.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(0.93, 0.85, 0.68, 0.75))
	g.set_color(1, Color(0.9, 0.85, 0.72, 0.0))
	p.color_ramp = g
	_finish(p)


func logs(pos: Vector2, count: int) -> void:
	var p := _burst(pos, &"log", clampi(count, 3, 14), 1.1)
	p.direction = Vector2(0, -1)
	p.spread = 55.0
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 1200)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.add_point(0.8, Color.WHITE)
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	_finish(p)


func sparkles(pos: Vector2, color: Color) -> void:
	var p := _burst(pos, &"spark", 24, 0.9)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 30.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0, 160)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(color, 0.0))
	p.color_ramp = g
	_finish(p)


func floating_text(pos: Vector2, text: String, color: Color, size: int = 34) -> void:
	var label := Label.new()
	label.text = text
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = 10
	ls.outline_color = Palette.OUTLINE
	ls.shadow_size = 0
	label.label_settings = ls
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(260, 50)
	label.position = pos - Vector2(130, 25)
	label.pivot_offset = Vector2(130, 25)
	label.z_index = 50
	add_child(label)
	label.scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "position:y", label.position.y - 90.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.8)
	tw.chain().tween_callback(label.queue_free)


func _burst(pos: Vector2, tex: StringName, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = TextureFactory.get_texture(tex)
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.z_index = 40
	add_child(p)
	return p


func _finish(p: CPUParticles2D) -> void:
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g

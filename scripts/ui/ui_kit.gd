class_name UiKit
extends RefCounted
## Small factory helpers so every UI component builds labels, cards and
## modal frames the same way (consistent visual identity, less repetition).


static func label(text: String, size: int = 20, color: Color = Palette.UI_TEXT, outline: int = 6) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	return l


static func title(text: String, size: int = 18) -> Label:
	return label(text.to_upper(), size, Palette.UI_GOLD)


## A titled card (PanelContainer + VBox). Returns the VBox for content.
static func card(parent: Control, heading: String) -> VBoxContainer:
	var c := PanelContainer.new()
	c.theme_type_variation = &"CardPanel"
	parent.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	c.add_child(v)
	if heading != "":
		v.add_child(title(heading))
	return v


static func icon_frame(kind: ResourceIcon.Kind, size: float) -> PanelContainer:
	var bg := PanelContainer.new()
	var style := ThemeFactory.panel_style(Color(0.13, 0.09, 0.06), Palette.UI_BORDER.darkened(0.3), 14, 2)
	style.shadow_size = 0
	style.set_content_margin_all(5)
	bg.add_theme_stylebox_override("panel", style)
	bg.add_child(ResourceIcon.new(kind, size))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


## Square button with a procedural icon.
static func icon_button(kind: ResourceIcon.Kind, tooltip: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"WoodButton"
	b.custom_minimum_size = Vector2(64, 64)
	b.tooltip_text = tooltip
	var icon := ResourceIcon.new(kind, 40)
	icon.position = Vector2(12, 10)
	icon.size = Vector2(40, 40)
	b.add_child(icon)
	return b


## Full-screen dimmed layer with a centred panel; returns [root, content_vbox].
static func modal(parent: Node, width: float, heading: String) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	var style := ThemeFactory.panel_style()
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	if heading != "":
		var t := label(heading, 40, Palette.UI_GOLD, 12)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
	return [dim, v, panel]


## Pop-in animation for a freshly opened panel.
static func pop_in(panel: Control) -> void:
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.85, 0.85)
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)


static func shake(control: Control) -> void:
	var x := control.position.x
	var tw := control.create_tween()
	for i in 4:
		tw.tween_property(control, "position:x", x + (8.0 if i % 2 == 0 else -8.0) * (1.0 - i * 0.2), 0.04)
	tw.tween_property(control, "position:x", x, 0.04)


static func flash(control: CanvasItem, color: Color = Color(1.35, 1.3, 0.85)) -> void:
	var tw := control.create_tween()
	tw.tween_property(control, "modulate", color, 0.08)
	tw.tween_property(control, "modulate", Color.WHITE, 0.35)


## A one-shot sparkle burst for UI feedback (CanvasLayer-space particles).
static func sparkle(parent: Node, pos: Vector2, color: Color = Palette.UI_GOLD) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = TextureFactory.get_texture(&"spark")
	p.amount = 22
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(120, 20)
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 180.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(color, 0.0))
	p.color_ramp = g
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

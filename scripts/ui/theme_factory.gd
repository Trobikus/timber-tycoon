class_name ThemeFactory
extends RefCounted
## Builds the complete UI theme in code: warm wooden panels, chunky
## "3D" buttons with a pressed state, outlined text. One place for UI style.


static func panel_style(bg: Color = Palette.UI_PANEL, border: Color = Palette.UI_BORDER, radius: int = 18, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.set_content_margin_all(14)
	sb.anti_aliasing = true
	return sb


static func button_style(face: Color, edge: Color, pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.border_width_bottom = 2 if pressed else 7
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10 + (5 if pressed else 0)
	sb.content_margin_bottom = 10
	sb.anti_aliasing = true
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	t.set_color("font_color", "Label", Palette.UI_TEXT)
	t.set_color("font_outline_color", "Label", Palette.OUTLINE)
	t.set_constant("outline_size", "Label", 6)
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_stylebox("panel", "Panel", panel_style())
	_button_variant(t, "Button", Palette.UI_GREEN, Palette.UI_GREEN_DARK)
	t.set_type_variation("OrangeButton", "Button")
	_button_variant(t, "OrangeButton", Palette.UI_ORANGE, Palette.UI_ORANGE_DARK)
	t.set_type_variation("DangerButton", "Button")
	_button_variant(t, "DangerButton", Color(0.78, 0.24, 0.2), Color(0.5, 0.12, 0.1))
	t.set_type_variation("WoodButton", "Button")
	_button_variant(t, "WoodButton", Palette.UI_PANEL_LIGHT.lightened(0.12), Palette.UI_BORDER.darkened(0.3))
	t.set_type_variation("CardPanel", "PanelContainer")
	var card := panel_style(Palette.UI_PANEL_LIGHT, Palette.UI_BORDER.darkened(0.2), 14, 2)
	card.set_content_margin_all(10)
	card.shadow_size = 4
	t.set_stylebox("panel", "CardPanel", card)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.1, 0.07, 0.05)
	bar_bg.set_corner_radius_all(8)
	bar_bg.border_color = Palette.OUTLINE
	bar_bg.set_border_width_all(2)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Palette.XP_BAR
	bar_fill.set_corner_radius_all(8)
	bar_fill.border_color = Palette.XP_BAR.lightened(0.4)
	bar_fill.border_width_top = 3
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	# Sliders: wooden groove, golden fill, round knob.
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.1, 0.07, 0.05)
	groove.set_corner_radius_all(6)
	groove.border_color = Palette.OUTLINE
	groove.set_border_width_all(2)
	groove.content_margin_top = 5
	groove.content_margin_bottom = 5
	var groove_fill := groove.duplicate() as StyleBoxFlat
	groove_fill.bg_color = Palette.UI_GOLD
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", groove_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", groove_fill)
	t.set_icon("grabber", "HSlider", TextureFactory.get_texture(&"knob"))
	t.set_icon("grabber_highlight", "HSlider", TextureFactory.get_texture(&"knob_hover"))
	# Check button toggle drawn as pill.
	t.set_icon("checked", "CheckButton", TextureFactory.get_texture(&"toggle_on"))
	t.set_icon("unchecked", "CheckButton", TextureFactory.get_texture(&"toggle_off"))
	t.set_color("font_color", "CheckButton", Palette.UI_TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", Palette.UI_TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)
	t.set_color("font_outline_color", "CheckButton", Palette.OUTLINE)
	t.set_constant("outline_size", "CheckButton", 6)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	return t


static func _button_variant(t: Theme, type_name: String, face: Color, edge: Color) -> void:
	t.set_stylebox("normal", type_name, button_style(face, edge))
	t.set_stylebox("hover", type_name, button_style(face.lightened(0.12), edge))
	t.set_stylebox("pressed", type_name, button_style(face.darkened(0.06), edge, true))
	t.set_stylebox("disabled", type_name, button_style(Palette.UI_DISABLED, Palette.UI_DISABLED.darkened(0.35)))
	t.set_stylebox("focus", type_name, StyleBoxEmpty.new())
	t.set_color("font_color", type_name, Palette.UI_TEXT)
	t.set_color("font_hover_color", type_name, Color.WHITE)
	t.set_color("font_pressed_color", type_name, Palette.UI_TEXT)
	t.set_color("font_disabled_color", type_name, Palette.UI_TEXT_DIM.darkened(0.15))
	t.set_color("font_outline_color", type_name, Palette.OUTLINE)
	t.set_constant("outline_size", type_name, 6)
	t.set_font_size("font_size", type_name, 22)

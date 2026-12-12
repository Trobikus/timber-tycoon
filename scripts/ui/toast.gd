class_name Toast
extends PanelContainer
## Short feedback message above the bottom edge (success or failure).

var _label: Label
var _tween: Tween


func _ready() -> void:
	name = "Toast"
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_bottom = -40
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = UiKit.label("", 22)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	modulate.a = 0.0


func show_message(text: String, positive: bool) -> void:
	_label.text = text
	var style := ThemeFactory.panel_style(Palette.UI_PANEL, Palette.UI_GREEN if positive else Color(0.85, 0.3, 0.25), 16, 3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)
	reset_size()
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	position.y = get_parent_area_size().y - size.y - 40.0
	var target_y := position.y
	position.y += 24
	_tween = create_tween()
	_tween.tween_property(self, "position:y", target_y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(1.8)
	_tween.tween_property(self, "modulate:a", 0.0, 0.35)


func current_text() -> String:
	return _label.text if modulate.a > 0.0 else ""

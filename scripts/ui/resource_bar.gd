class_name ResourceBar
extends PanelContainer
## Top resource bar: wood, coins, level badge with XP progress.

var wood_label: CounterLabel
var coin_label: CounterLabel
var _level_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label


func _ready() -> void:
	name = "ResourceBar"
	anchor_left = 0.5
	anchor_right = 0.5
	offset_top = 18
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	add_child(row)
	wood_label = _chip(row, ResourceIcon.Kind.WOOD, "Holz")
	_separator(row)
	coin_label = _chip(row, ResourceIcon.Kind.COIN, "Münzen")
	_separator(row)
	var lvl := HBoxContainer.new()
	lvl.add_theme_constant_override("separation", 10)
	row.add_child(lvl)
	var badge := PanelContainer.new()
	var badge_style := ThemeFactory.panel_style(Palette.UI_GOLD.darkened(0.1), Palette.OUTLINE, 24, 3)
	badge_style.set_content_margin_all(6)
	badge_style.shadow_size = 0
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.custom_minimum_size = Vector2(52, 52)
	lvl.add_child(badge)
	_level_label = UiKit.label("1", 26)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(_level_label)
	var xp_box := VBoxContainer.new()
	xp_box.add_theme_constant_override("separation", 2)
	xp_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl.add_child(xp_box)
	xp_box.add_child(UiKit.label("Holzfäller-Level", 16, Palette.UI_TEXT_DIM))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(220, 24)
	xp_box.add_child(holder)
	_xp_bar = ProgressBar.new()
	_xp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_bar.show_percentage = false
	holder.add_child(_xp_bar)
	_xp_label = UiKit.label("", 15)
	_xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(_xp_label)


func refresh(state: GameState, animate: bool) -> void:
	wood_label.set_value(state.ledger.get_amount(ResourceIds.WOOD), animate)
	coin_label.set_value(state.ledger.get_amount(ResourceIds.COINS), animate)
	var p := state.progression
	_level_label.text = str(p.level)
	_xp_bar.value = p.progress_ratio() * 100.0
	_xp_label.text = "%s / %s XP" % [EconomyMath.format_number(p.xp_into_level), EconomyMath.format_number(ProgressionSystem.xp_for_level(p.level))]


func _chip(parent: Control, kind: ResourceIcon.Kind, caption: String) -> CounterLabel:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	parent.add_child(box)
	box.add_child(ResourceIcon.new(kind, 52))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	v.add_child(UiKit.label(caption, 16, Palette.UI_TEXT_DIM))
	var value := CounterLabel.new()
	value.text = "0"
	value.custom_minimum_size = Vector2(110, 0)
	value.add_theme_font_size_override("font_size", 32)
	v.add_child(value)
	return value


func _separator(parent: Control) -> void:
	var sep := ColorRect.new()
	sep.color = Palette.UI_BORDER
	sep.custom_minimum_size = Vector2(3, 46)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(sep)

class_name Hud
extends CanvasLayer
## Heads-up display: resource bar, trade and tool cards, hints, level-up
## banner and the welcome-back popup. Reads GameState, calls its actions.

var state: GameState

var _root: Control
var _wood_label: CounterLabel
var _coin_label: CounterLabel
var _level_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _sell_button: Button
var _sell_hint: Label
var _tool_icon: ResourceIcon
var _tool_name: Label
var _tool_stats: Label
var _upgrade_button: Button
var _hint: PanelContainer
var _banner: Label
var _popup_layer: Control


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = ThemeFactory.build()
	add_child(_root)
	_build_logo()
	_build_resource_bar()
	_build_action_panel()
	_build_hint()
	_build_banner()
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_popup_layer)
	Game.state_ready.connect(_bind_state)
	Game.offline_progress_applied.connect(_show_offline_popup)
	if Game.state:
		_bind_state(Game.state)


func _bind_state(new_state: GameState) -> void:
	state = new_state
	state.ledger.changed.connect(func(_id, _a, _d): _refresh(true))
	state.progression.leveled_up.connect(_on_level_up)
	state.tools.tool_changed.connect(func(_t): _refresh(true))
	state.forest.tree_felled.connect(func(_s, _sp): _dismiss_hint())
	_refresh(false)


func _refresh(animate: bool) -> void:
	if state == null:
		return
	var l := state.ledger
	_wood_label.set_value(l.get_amount(ResourceIds.WOOD), animate)
	_coin_label.set_value(l.get_amount(ResourceIds.COINS), animate)
	var p := state.progression
	_level_label.text = str(p.level)
	_xp_bar.value = p.progress_ratio() * 100.0
	_xp_label.text = "%s / %s XP" % [EconomyMath.format_number(p.xp_into_level), EconomyMath.format_number(ProgressionSystem.xp_for_level(p.level))]
	var quote := state.market.quote(ResourceIds.WOOD, floorf(l.get_amount(ResourceIds.WOOD)))
	_sell_button.text = "Holz verkaufen  +%s" % EconomyMath.format_number(quote)
	_sell_button.disabled = quote <= 0.0
	var cur := state.tools.current()
	_tool_icon.tool_def = cur
	_tool_icon.queue_redraw()
	_tool_name.text = cur.display_name if cur else "-"
	_tool_stats.text = "Schaden pro Schlag: %s" % EconomyMath.format_number(state.tools.damage())
	var nxt := state.tools.next_tool()
	if nxt == null:
		_upgrade_button.text = "Beste Axt erreicht"
		_upgrade_button.disabled = true
	elif p.level < nxt.required_level:
		_upgrade_button.text = "%s  ·  ab Level %d" % [nxt.display_name, nxt.required_level]
		_upgrade_button.disabled = true
	else:
		_upgrade_button.text = "%s kaufen  ·  %s" % [nxt.display_name, EconomyMath.format_number(nxt.price)]
		_upgrade_button.disabled = not state.tools.can_upgrade(l, p.level)


# --- Construction ---------------------------------------------------------------

func _build_logo() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(28, 20)
	box.add_theme_constant_override("separation", -6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	var title := Label.new()
	title.text = "TIMBER TYCOON"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Palette.UI_GOLD)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	title.add_theme_constant_override("shadow_offset_y", 5)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "by Grimoire Interactive"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Palette.UI_TEXT)
	box.add_child(sub)


func _build_resource_bar() -> void:
	var panel := PanelContainer.new()
	panel.name = "ResourceBar"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_top = 18
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	panel.add_child(row)
	_wood_label = _chip(row, ResourceIcon.Kind.WOOD, "Holz")
	_add_separator(row)
	_coin_label = _chip(row, ResourceIcon.Kind.COIN, "Münzen")
	_add_separator(row)
	# Level badge + XP bar.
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
	_level_label = Label.new()
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_size_override("font_size", 26)
	badge.add_child(_level_label)
	var xp_box := VBoxContainer.new()
	xp_box.add_theme_constant_override("separation", 2)
	xp_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl.add_child(xp_box)
	var lvl_caption := Label.new()
	lvl_caption.text = "Holzfäller-Level"
	lvl_caption.add_theme_font_size_override("font_size", 16)
	lvl_caption.add_theme_color_override("font_color", Palette.UI_TEXT_DIM)
	xp_box.add_child(lvl_caption)
	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(220, 24)
	xp_box.add_child(bar_holder)
	_xp_bar = ProgressBar.new()
	_xp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_bar.show_percentage = false
	bar_holder.add_child(_xp_bar)
	_xp_label = Label.new()
	_xp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_label.add_theme_font_size_override("font_size", 15)
	bar_holder.add_child(_xp_label)


func _chip(parent: Control, kind: ResourceIcon.Kind, caption: String) -> CounterLabel:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	parent.add_child(box)
	box.add_child(ResourceIcon.new(kind, 52))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 16)
	cap.add_theme_color_override("font_color", Palette.UI_TEXT_DIM)
	v.add_child(cap)
	var value := CounterLabel.new()
	value.text = "0"
	value.custom_minimum_size = Vector2(110, 0)
	value.add_theme_font_size_override("font_size", 32)
	v.add_child(value)
	return value


func _add_separator(parent: Control) -> void:
	var sep := ColorRect.new()
	sep.color = Palette.UI_BORDER
	sep.custom_minimum_size = Vector2(3, 46)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(sep)


func _build_action_panel() -> void:
	var panel := PanelContainer.new()
	panel.name = "ActionPanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_right = -24
	panel.offset_bottom = -24
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.custom_minimum_size = Vector2(430, 0)
	_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	# Trade card.
	var trade := _card(col, "Holzhandel")
	_sell_hint = Label.new()
	_sell_hint.text = "Händler zahlt 1 Münze pro Holz"
	_sell_hint.add_theme_font_size_override("font_size", 17)
	_sell_hint.add_theme_color_override("font_color", Palette.UI_TEXT_DIM)
	trade.add_child(_sell_hint)
	_sell_button = Button.new()
	_sell_button.name = "SellButton"
	_sell_button.theme_type_variation = &"OrangeButton"
	_sell_button.pressed.connect(_on_sell_pressed)
	trade.add_child(_sell_button)
	# Tool card.
	var tool_card := _card(col, "Werkzeug")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tool_card.add_child(row)
	var icon_bg := PanelContainer.new()
	var icon_style := ThemeFactory.panel_style(Color(0.13, 0.09, 0.06), Palette.UI_BORDER.darkened(0.3), 14, 2)
	icon_style.shadow_size = 0
	icon_style.set_content_margin_all(6)
	icon_bg.add_theme_stylebox_override("panel", icon_style)
	row.add_child(icon_bg)
	_tool_icon = ResourceIcon.new(ResourceIcon.Kind.AXE, 64)
	icon_bg.add_child(_tool_icon)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_tool_name = Label.new()
	_tool_name.add_theme_font_size_override("font_size", 26)
	info.add_child(_tool_name)
	_tool_stats = Label.new()
	_tool_stats.add_theme_font_size_override("font_size", 17)
	_tool_stats.add_theme_color_override("font_color", Palette.UI_TEXT_DIM)
	info.add_child(_tool_stats)
	_upgrade_button = Button.new()
	_upgrade_button.name = "UpgradeButton"
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	tool_card.add_child(_upgrade_button)


func _card(parent: Control, title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var t := Label.new()
	t.text = title.to_upper()
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Palette.UI_GOLD)
	v.add_child(t)
	return v


func _build_hint() -> void:
	_hint = PanelContainer.new()
	_hint.anchor_left = 0.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 24
	_hint.offset_bottom = -24
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_hint.add_child(row)
	row.add_child(ResourceIcon.new(ResourceIcon.Kind.AXE, 40))
	var l := Label.new()
	l.text = "Klicke auf einen Baum, um ihn zu fällen.\nGedrückt halten = weiterhacken."
	l.add_theme_font_size_override("font_size", 19)
	row.add_child(l)
	var tw := _hint.create_tween().set_loops()
	tw.tween_property(_hint, "modulate", Color(1, 1, 1, 0.75), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_hint, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)


func _dismiss_hint() -> void:
	if _hint == null or not is_instance_valid(_hint) or _hint.has_meta("dismissed"):
		return
	_hint.set_meta("dismissed", true)
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(_hint, "position:y", _hint.position.y + 160.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(_hint.hide)


func _build_banner() -> void:
	_banner = Label.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_top = 150
	_banner.offset_left = -400
	_banner.offset_right = 400
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 64)
	_banner.add_theme_color_override("font_color", Palette.UI_GOLD)
	_banner.add_theme_constant_override("outline_size", 18)
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	_banner.add_theme_constant_override("shadow_offset_y", 6)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_root.add_child(_banner)


# --- Reactions -------------------------------------------------------------------

func _on_sell_pressed() -> void:
	var coins := state.sell_all_wood()
	if coins > 0.0:
		_flash(_coin_label)


func _on_upgrade_pressed() -> void:
	if state.upgrade_tool():
		show_banner("%s!" % state.tools.current().display_name)


func _on_level_up(level: int) -> void:
	show_banner("Level %d!" % level)


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.pivot_offset = Vector2(400, 40)
	_banner.scale = Vector2(0.3, 0.3)
	_banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)


func _flash(label: Control) -> void:
	var tw := create_tween()
	tw.tween_property(label, "modulate", Color(1.4, 1.3, 0.8), 0.08)
	tw.tween_property(label, "modulate", Color.WHITE, 0.3)


func _show_offline_popup(summary: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var t := Label.new()
	t.text = "Willkommen zurück!"
	t.add_theme_font_size_override("font_size", 38)
	t.add_theme_color_override("font_color", Palette.UI_GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var mins := int(summary.get("seconds", 0.0) / 60.0)
	var body := Label.new()
	body.text = "Du warst %d Minuten weg.\nDer Wald ist in der Zwischenzeit nachgewachsen." % mins
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)
	var ok := Button.new()
	ok.text = "Weiter fällen"
	ok.pressed.connect(dim.queue_free)
	v.add_child(ok)
	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

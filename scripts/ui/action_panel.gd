class_name ActionPanel
extends PanelContainer
## Bottom-right panel: selling wood and the axe (tool) upgrade.

signal sell_requested
signal tool_upgrade_requested

var sell_button: Button
var upgrade_button: Button
var _price_label: Label
var _tool_icon: ResourceIcon
var _tool_name: Label
var _tool_stats: Label
var _tool_reason: Label
var _tool_card: Control


func _ready() -> void:
	name = "ActionPanel"
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_right = -24
	offset_bottom = -24
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(450, 0)
	var style := ThemeFactory.panel_style()
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var trade := UiKit.card(col, "Holzhandel")
	_price_label = UiKit.label("", 17, Palette.UI_TEXT_DIM)
	trade.add_child(_price_label)
	sell_button = Button.new()
	sell_button.name = "SellButton"
	sell_button.theme_type_variation = &"OrangeButton"
	sell_button.pressed.connect(func(): sell_requested.emit())
	trade.add_child(sell_button)
	var tool_card := UiKit.card(col, "Werkzeug")
	_tool_card = tool_card.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tool_card.add_child(row)
	var frame := UiKit.icon_frame(ResourceIcon.Kind.AXE, 54)
	_tool_icon = frame.get_child(0)
	row.add_child(frame)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	_tool_name = UiKit.label("", 24)
	info.add_child(_tool_name)
	_tool_stats = UiKit.label("", 17, Palette.UI_TEXT_DIM)
	info.add_child(_tool_stats)
	upgrade_button = Button.new()
	upgrade_button.name = "UpgradeButton"
	upgrade_button.pressed.connect(func(): tool_upgrade_requested.emit())
	# Clicking a disabled button still asks the simulation, which answers with
	# an understandable reason (shown as toast) instead of silently ignoring it.
	upgrade_button.gui_input.connect(_on_disabled_click.bind(upgrade_button))
	tool_card.add_child(upgrade_button)
	_tool_reason = UiKit.label("", 14, Palette.UI_TEXT_DIM)
	_tool_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tool_card.add_child(_tool_reason)


func _on_disabled_click(event: InputEvent, button: Button) -> void:
	if button.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tool_upgrade_requested.emit()


func refresh(state: GameState) -> void:
	var l := state.ledger
	var wood := floorf(l.get_amount(ResourceIds.WOOD))
	var quote := state.market.quote(ResourceIds.WOOD, wood)
	_price_label.text = "Händler zahlt %s Münzen pro Holz" % _fmt_price(state.wood_price())
	sell_button.text = "Holz verkaufen  +%s" % EconomyMath.format_number(quote)
	sell_button.disabled = quote <= 0.0
	var cur := state.tools.current()
	_tool_icon.tool_def = cur
	_tool_icon.queue_redraw()
	_tool_name.text = cur.display_name if cur else "-"
	_tool_stats.text = "Schaden pro Schlag: %s" % _fmt_price(state.damage_per_hit())
	var nxt := state.tools.next_tool()
	var check := state.check_tool_upgrade()
	if nxt == null:
		upgrade_button.text = "Beste Axt erreicht"
		_tool_reason.text = ""
	else:
		upgrade_button.text = "%s kaufen  ·  %s" % [nxt.display_name, EconomyMath.format_number(nxt.price)]
		match check:
			Purchase.Result.LEVEL_TOO_LOW:
				_tool_reason.text = "Ab Level %d · Schaden %s" % [nxt.required_level, EconomyMath.format_number(nxt.damage)]
			Purchase.Result.NOT_ENOUGH_COINS:
				_tool_reason.text = "Noch %s Münzen · Schaden %s" % [EconomyMath.format_number(ceilf(nxt.price - l.get_amount(ResourceIds.COINS))), EconomyMath.format_number(nxt.damage)]
			_:
				_tool_reason.text = "Axt-Schaden %s » %s" % [EconomyMath.format_number(cur.damage), EconomyMath.format_number(nxt.damage)]
	upgrade_button.disabled = check != Purchase.Result.OK


func tool_card() -> Control:
	return _tool_card


static func _fmt_price(v: float) -> String:
	if v < 100.0 and absf(v - roundf(v)) > 0.001:
		return "%.1f" % v if v >= 10.0 else "%.2f" % v
	return EconomyMath.format_number(v)

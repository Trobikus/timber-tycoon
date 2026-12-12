class_name UpgradePanel
extends PanelContainer
## "Werkstatt" panel listing every upgrade from the content catalog, split into
## the tabs "Werkzeug" (the player's own work) and "Betrieb" (workers, offline).
## Collapsible so the forest stays visible on small screens.

signal buy_requested(id: StringName, amount: int)

const TABS := [[UpgradeDefinition.Category.TOOLS, "Werkzeug"], [UpgradeDefinition.Category.BUSINESS, "Betrieb"]]

var rows: Dictionary = {}  # StringName -> UpgradeRow
var tab_buttons: Array[Button] = []
var bulk: BulkSelector
var category: UpgradeDefinition.Category = UpgradeDefinition.Category.TOOLS
var _list: VBoxContainer
var _body: VBoxContainer
var _toggle: Button
var _state: GameState


func _ready() -> void:
	name = "UpgradePanel"
	anchor_left = 1.0
	anchor_right = 1.0
	offset_right = -24
	offset_top = 104
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(450, 0)
	var style := ThemeFactory.panel_style()
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	var t := UiKit.title("Werkstatt", 19)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(t)
	_toggle = Button.new()
	_toggle.theme_type_variation = &"WoodButton"
	_toggle.text = "–"
	_toggle.tooltip_text = "Ein-/Ausklappen"
	_toggle.custom_minimum_size = Vector2(44, 36)
	_toggle.pressed.connect(toggle)
	header.add_child(_toggle)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	col.add_child(_body)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	_body.add_child(bar)
	var group := ButtonGroup.new()
	for tab in TABS:
		var b := Button.new()
		b.name = "Tab_%s" % tab[1]
		b.text = tab[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = tab[0] == category
		b.theme_type_variation = &"WoodButton"
		b.custom_minimum_size = Vector2(0, 30)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(show_category.bind(tab[0]))
		bar.add_child(b)
		tab_buttons.append(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	bulk = BulkSelector.new()
	bar.add_child(bulk)
	bulk.amount_changed.connect(func(_a): _refresh_rows())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_body.add_child(_list)


func build(state: GameState) -> void:
	_state = state
	for c in _list.get_children():
		c.queue_free()
	rows.clear()
	for def in state.upgrades.definitions():
		var row := UpgradeRow.new()
		row.setup(def)
		row.buy_requested.connect(func(id): buy_requested.emit(id, bulk.amount))
		_list.add_child(row)
		rows[def.id] = row
	show_category(category)


func show_category(cat: UpgradeDefinition.Category) -> void:
	category = cat
	for i in TABS.size():
		tab_buttons[i].set_pressed_no_signal(TABS[i][0] == cat)
	for id in rows:
		rows[id].visible = rows[id].def.category == cat
	_refresh_rows()


func refresh(state: GameState) -> void:
	_state = state
	_refresh_rows()


func _refresh_rows() -> void:
	if _state == null:
		return
	for id in rows:
		if rows[id].visible:
			rows[id].refresh(_state, bulk.amount)


func toggle() -> void:
	_body.visible = not _body.visible
	_toggle.text = "–" if _body.visible else "+"


func is_expanded() -> bool:
	return _body.visible

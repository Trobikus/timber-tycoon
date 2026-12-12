class_name UpgradePanel
extends PanelContainer
## "Werkstatt" panel listing every upgrade from the content catalog.
## Collapsible so the forest stays visible on small screens.

signal buy_requested(id: StringName)

var rows: Dictionary = {}  # StringName -> UpgradeRow
var _list: VBoxContainer
var _toggle: Button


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
	var t := UiKit.title("Werkstatt – Upgrades", 19)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(t)
	_toggle = Button.new()
	_toggle.theme_type_variation = &"WoodButton"
	_toggle.text = "–"
	_toggle.tooltip_text = "Ein-/Ausklappen"
	_toggle.custom_minimum_size = Vector2(44, 36)
	_toggle.pressed.connect(toggle)
	header.add_child(_toggle)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	col.add_child(_list)


func build(state: GameState) -> void:
	for c in _list.get_children():
		c.queue_free()
	rows.clear()
	for def in state.upgrades.definitions():
		var row := UpgradeRow.new()
		row.setup(def)
		row.buy_requested.connect(func(id): buy_requested.emit(id))
		_list.add_child(row)
		rows[def.id] = row
	refresh(state)


func refresh(state: GameState) -> void:
	for id in rows:
		rows[id].refresh(state)


func toggle() -> void:
	_list.visible = not _list.visible
	_toggle.text = "–" if _list.visible else "+"


func is_expanded() -> bool:
	return _list.visible

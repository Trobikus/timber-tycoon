class_name WorkerPanel
extends PanelContainer
## "Betrieb" panel: hire workers and see what the business produces. Shows the
## bottleneck of the back woods so the player knows whom to hire next.
## Appears one level before the first worker can be hired.

signal hire_requested(id: StringName, amount: int)

var rows: Dictionary = {}  # StringName -> WorkerRow
var bulk: BulkSelector
var production_label: Label
var hint_label: Label
var _body: VBoxContainer
var _list: VBoxContainer
var _toggle: Button
var _state: GameState


func _ready() -> void:
	name = "WorkerPanel"
	offset_left = 24
	offset_top = 112
	custom_minimum_size = Vector2(440, 0)
	var style := ThemeFactory.panel_style()
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	var t := UiKit.title("Betrieb – Arbeiter", 19)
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
	_body.add_child(bar)
	production_label = UiKit.label("", 16, Palette.UI_TEXT)
	production_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(production_label)
	bulk = BulkSelector.new()
	bar.add_child(bulk)
	bulk.amount_changed.connect(func(_a): refresh(_state))
	hint_label = UiKit.label("", 14, Color(1.0, 0.75, 0.45))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(hint_label)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_body.add_child(_list)


func build(state: GameState) -> void:
	_state = state
	for c in _list.get_children():
		c.queue_free()
	rows.clear()
	for def in state.workers.definitions():
		var row := WorkerRow.new()
		row.setup(def)
		row.hire_requested.connect(func(id): hire_requested.emit(id, bulk.amount))
		_list.add_child(row)
		rows[def.id] = row
	refresh(state)


func refresh(state: GameState) -> void:
	_state = state
	if state == null:
		return
	visible = should_show(state)
	if not visible:
		return
	var r := state.worker_rates()
	production_label.text = "Holz +%s/s · Träger bis %s/s" % [_fmt(r.wood), _fmt(r.sell)]
	production_label.tooltip_text = "Fällkraft %s/s, Nachwuchs %s/s, Tragkraft %s/s" % [_fmt(r.fell), _fmt(r.supply), _fmt(r.sell)]
	hint_label.text = bottleneck_hint(state)
	hint_label.visible = hint_label.text != ""
	for id in rows:
		rows[id].refresh(state, bulk.amount)


## Visible from one level before the first hire, or as soon as anyone works.
static func should_show(state: GameState) -> bool:
	if state.workers.total_count() > 0:
		return true
	var first := 1 << 30
	for def in state.workers.definitions():
		first = mini(first, def.required_level)
	return state.progression.level >= first - 1


## Explains the current bottleneck of the business, or "" when all is fine.
static func bottleneck_hint(state: GameState) -> String:
	if state.workers.total_count() == 0:
		return "Gehilfen fällen im Hinterwald für dich – auch während du weg bist."
	var r := state.worker_rates()
	if r.limited_by_forest:
		return "Der Hinterwald wächst nicht schnell genug nach: Förster oder Baumschule helfen."
	if r.wood > 0.0 and r.sell < r.wood * 0.5:
		return "Das Holz stapelt sich: Holzträger verkaufen es automatisch."
	return ""


func toggle() -> void:
	_body.visible = not _body.visible
	_toggle.text = "–" if _body.visible else "+"


func is_expanded() -> bool:
	return _body.visible


static func _fmt(v: float) -> String:
	return EconomyMath.format_number(v) if v >= 100.0 else "%.1f" % v

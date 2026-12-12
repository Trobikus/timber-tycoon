class_name WorkerRow
extends PanelContainer
## One worker role: icon, name, head count, output per worker, bulk price and –
## when locked – the reason. All numbers come from WorkerDefinition / GameState.

signal hire_requested(id: StringName)

const ICONS := {
	WorkerDefinition.Role.CUTTER: ResourceIcon.Kind.HELPER,
	WorkerDefinition.Role.FORESTER: ResourceIcon.Kind.SAPLING,
	WorkerDefinition.Role.CARRIER: ResourceIcon.Kind.CART,
}

var def: WorkerDefinition
var hire_button: Button
var _count: Label
var _effect: Label
var _reason: Label


func setup(definition: WorkerDefinition) -> void:
	def = definition
	name = "Worker_%s" % def.id
	var compact := ThemeFactory.panel_style(Palette.UI_PANEL_LIGHT, Palette.UI_BORDER.darkened(0.2), 14, 2)
	compact.set_content_margin_all(8)
	compact.shadow_size = 4
	add_theme_stylebox_override("panel", compact)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.add_child(UiKit.icon_frame(ICONS.get(def.role, ResourceIcon.Kind.HELPER), 44))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", -2)
	row.add_child(info)
	var top := HBoxContainer.new()
	info.add_child(top)
	var title := UiKit.label(def.display_name, 19)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_count = UiKit.label("", 16, Palette.UI_GOLD)
	top.add_child(_count)
	_effect = UiKit.label("", 14, Palette.UI_TEXT_DIM)
	info.add_child(_effect)
	_reason = UiKit.label("", 13, Color(1.0, 0.62, 0.5))
	info.add_child(_reason)
	hire_button = Button.new()
	hire_button.custom_minimum_size = Vector2(118, 0)
	hire_button.add_theme_font_size_override("font_size", 18)
	hire_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hire_button.pressed.connect(func(): hire_requested.emit(def.id))
	hire_button.gui_input.connect(_on_button_input)
	row.add_child(hire_button)
	tooltip_text = def.description
	mouse_filter = Control.MOUSE_FILTER_PASS


func _on_button_input(event: InputEvent) -> void:
	if hire_button.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hire_requested.emit(def.id)


func refresh(state: GameState, amount: int = 1) -> void:
	var owned := state.workers.count_of(def.id)
	_count.text = "×%d" % owned
	_count.tooltip_text = "%d eingestellt" % owned
	_effect.text = "+%s %s je Kopf" % [_fmt(def.rate * _multiplier(state)), def.rate_label]
	var coins := state.ledger.get_amount(ResourceIds.COINS)
	var q := state.workers.quote(def.id, amount, coins, state.progression.level)
	hire_button.text = BulkSelector.price_text(q)
	hire_button.disabled = q.result != Purchase.Result.OK
	match q.result:
		Purchase.Result.LEVEL_TOO_LOW:
			_set_reason("Ab Level %d" % def.required_level)
		Purchase.Result.NOT_ENOUGH_COINS:
			_set_reason("Noch %s Münzen" % EconomyMath.format_number(ceilf(q.cost - coins)))
		_:
			_set_reason("")


func _multiplier(state: GameState) -> float:
	match def.role:
		WorkerDefinition.Role.CUTTER:
			return state.upgrades.multiplier(UpgradeDefinition.Effect.WORKER_OUTPUT)
		WorkerDefinition.Role.FORESTER:
			return state.upgrades.multiplier(UpgradeDefinition.Effect.FORESTRY)
		WorkerDefinition.Role.CARRIER:
			return state.upgrades.multiplier(UpgradeDefinition.Effect.HAULING)
	return 1.0


func _set_reason(text: String) -> void:
	_reason.text = text
	_reason.visible = text != ""


static func _fmt(v: float) -> String:
	if v >= 100.0:
		return EconomyMath.format_number(v)
	return ("%.2f" % v).trim_suffix("0").trim_suffix(".0") if absf(v - roundf(v)) > 0.001 else str(int(roundf(v)))

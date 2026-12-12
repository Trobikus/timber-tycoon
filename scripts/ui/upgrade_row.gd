class_name UpgradeRow
extends PanelContainer
## One upgrade in the workshop list: icon, name, level pips, effect preview,
## cost button and – when locked – the reason. All values come from the
## UpgradeDefinition and the UpgradeSystem; nothing is hard-coded here.

signal buy_requested(id: StringName)

const ICONS := {
	UpgradeDefinition.Effect.DAMAGE: ResourceIcon.Kind.WHETSTONE,
	UpgradeDefinition.Effect.MOVE_SPEED: ResourceIcon.Kind.BOOT,
	UpgradeDefinition.Effect.WOOD_PRICE: ResourceIcon.Kind.TRADE,
	UpgradeDefinition.Effect.SWING_SPEED: ResourceIcon.Kind.SWING,
	UpgradeDefinition.Effect.REGROWTH: ResourceIcon.Kind.SAPLING,
	UpgradeDefinition.Effect.WORKER_OUTPUT: ResourceIcon.Kind.SHED,
	UpgradeDefinition.Effect.FORESTRY: ResourceIcon.Kind.SAPLING,
	UpgradeDefinition.Effect.HAULING: ResourceIcon.Kind.CART,
	UpgradeDefinition.Effect.OFFLINE: ResourceIcon.Kind.MOON,
}

var def: UpgradeDefinition
var buy_button: Button
var _name: Label
var _level: Label
var _effect: Label
var _reason: Label


func setup(definition: UpgradeDefinition) -> void:
	def = definition
	name = "Upgrade_%s" % def.id
	theme_type_variation = &"CardPanel"
	var compact := ThemeFactory.panel_style(Palette.UI_PANEL_LIGHT, Palette.UI_BORDER.darkened(0.2), 14, 2)
	compact.set_content_margin_all(8)
	compact.shadow_size = 4
	add_theme_stylebox_override("panel", compact)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.add_child(UiKit.icon_frame(ICONS.get(def.effect, ResourceIcon.Kind.AXE), 44))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", -2)
	row.add_child(info)
	var top := HBoxContainer.new()
	info.add_child(top)
	_name = UiKit.label(def.display_name, 19)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.clip_text = true
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name)
	_level = UiKit.label("", 14, Palette.UI_GOLD)
	top.add_child(_level)
	_effect = UiKit.label("", 14, Palette.UI_TEXT_DIM)
	info.add_child(_effect)
	_reason = UiKit.label("", 13, Color(1.0, 0.62, 0.5))
	info.add_child(_reason)
	buy_button = Button.new()
	buy_button.custom_minimum_size = Vector2(118, 0)
	buy_button.add_theme_font_size_override("font_size", 18)
	buy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy_button.pressed.connect(func(): buy_requested.emit(def.id))
	buy_button.gui_input.connect(_on_button_input)
	row.add_child(buy_button)
	tooltip_text = def.description
	mouse_filter = Control.MOUSE_FILTER_PASS


func _on_button_input(event: InputEvent) -> void:
	if buy_button.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		buy_requested.emit(def.id)


## `amount`: bulk amount from the BulkSelector (1, 10 or WorkerSystem.BUY_MAX).
func refresh(state: GameState, amount: int = 1) -> void:
	var up := state.upgrades
	var lvl := up.level_of(def.id)
	_level.text = "%d/%d" % [lvl, def.max_level]
	_level.tooltip_text = "Stufe %d von %d" % [lvl, def.max_level]
	var now := def.multiplier_at(lvl)
	if up.is_maxed(def.id):
		_effect.text = "%s ×%s" % [def.stat_label, _fmt(now)]
		buy_button.text = "MAX"
		buy_button.disabled = true
		_set_reason("")
		return
	var coins := state.ledger.get_amount(ResourceIds.COINS)
	var q := up.quote(def.id, amount, coins, state.progression.level)
	var steps := maxi(1, q.count)
	_effect.text = "%s ×%s » ×%s" % [def.stat_label, _fmt(now), _fmt(def.multiplier_at(lvl + steps))]
	buy_button.text = BulkSelector.price_text(q)
	buy_button.disabled = q.result != Purchase.Result.OK
	match q.result:
		Purchase.Result.LEVEL_TOO_LOW:
			_set_reason("Ab Level %d" % up.required_level(def.id))
		Purchase.Result.NOT_ENOUGH_COINS:
			_set_reason("Noch %s Münzen" % EconomyMath.format_number(ceilf(q.cost - coins)))
		_:
			_set_reason("")


func _set_reason(text: String) -> void:
	_reason.text = text
	_reason.visible = text != ""


static func _fmt(v: float) -> String:
	return ("%.2f" % v).trim_suffix("0").trim_suffix(".0") if absf(v - roundf(v)) > 0.001 else str(int(roundf(v)))

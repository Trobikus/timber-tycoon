class_name BulkSelector
extends HBoxContainer
## "×1 / ×10 / Max" switch for bulk purchases. Emits the chosen amount;
## WorkerSystem.BUY_MAX stands for "as many as affordable".

signal amount_changed(amount: int)

const OPTIONS := [[1, "×1"], [10, "×10"], [WorkerSystem.BUY_MAX, "Max"]]

var amount := 1
var buttons: Array[Button] = []


func _ready() -> void:
	name = "BulkSelector"
	add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for opt in OPTIONS:
		var b := Button.new()
		b.text = opt[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = opt[0] == amount
		b.theme_type_variation = &"WoodButton"
		b.custom_minimum_size = Vector2(54, 30)
		b.add_theme_font_size_override("font_size", 15)
		b.tooltip_text = "Kaufmenge: %s" % ("so viele wie bezahlbar" if opt[0] == WorkerSystem.BUY_MAX else str(opt[0]))
		b.pressed.connect(select.bind(opt[0]))
		add_child(b)
		buttons.append(b)


func select(value: int) -> void:
	amount = value
	for i in OPTIONS.size():
		buttons[i].set_pressed_no_signal(OPTIONS[i][0] == value)
	amount_changed.emit(value)


## Short label for a quoted purchase: "1.2K" or "×10 · 1.2K".
static func price_text(quote: Dictionary) -> String:
	var cost := EconomyMath.format_number(quote.cost) if is_finite(quote.cost) else "–"
	return cost if quote.count <= 1 else "×%d · %s" % [quote.count, cost]

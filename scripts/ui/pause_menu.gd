class_name PauseMenu
extends Control
## Pause menu. Opening it pauses the game (simulation stops), closing resumes.

signal resume_requested
signal settings_requested
signal reset_requested
signal quit_requested

var resume_button: Button
var quit_button: Button


func setup() -> void:
	name = "PauseMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts := UiKit.modal(self, 460, "Pause")
	var v: VBoxContainer = parts[1]
	var sub := UiKit.label("Der Wald wartet auf dich.", 19, Palette.UI_TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	resume_button = _button(v, "Weiter spielen", &"", func(): resume_requested.emit())
	_button(v, "Einstellungen", &"WoodButton", func(): settings_requested.emit())
	_button(v, "Spielstand zurücksetzen", &"WoodButton", func(): reset_requested.emit())
	quit_button = _button(v, "Speichern & beenden", &"DangerButton", func(): quit_requested.emit())
	# Browsers cannot close the tab from a game: hide instead of a dead button.
	quit_button.visible = not OS.has_feature("web")
	UiKit.pop_in.call_deferred(parts[2])


func _button(parent: Control, text: String, variation: StringName, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	if variation != &"":
		b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, 58)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

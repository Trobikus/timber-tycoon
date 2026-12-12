class_name ConfirmDialog
extends Control
## Styled yes/no safety question (used for resetting the save game).

signal confirmed
signal cancelled

var confirm_button: Button
var cancel_button: Button


func setup(heading: String, question: String, confirm_text: String) -> void:
	name = "ConfirmDialog"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts := UiKit.modal(self, 560, heading)
	var v: VBoxContainer = parts[1]
	var q := UiKit.label(question, 22)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	cancel_button = Button.new()
	cancel_button.text = "Abbrechen"
	cancel_button.theme_type_variation = &"WoodButton"
	cancel_button.pressed.connect(func():
		cancelled.emit()
		queue_free())
	row.add_child(cancel_button)
	confirm_button = Button.new()
	confirm_button.text = confirm_text
	confirm_button.theme_type_variation = &"DangerButton"
	confirm_button.pressed.connect(func():
		confirmed.emit()
		queue_free())
	row.add_child(confirm_button)
	UiKit.pop_in.call_deferred(parts[2])

class_name SettingsMenu
extends Control
## Settings: master/music/effects volume, fullscreen and resetting the save.
## Edits the SettingsService directly; it persists and applies itself.

signal closed
signal reset_requested

var settings: SettingsService
var master_slider: HSlider
var music_slider: HSlider
var sfx_slider: HSlider
var fullscreen_toggle: CheckButton
var reset_button: Button


func setup(service: SettingsService) -> void:
	settings = service
	name = "SettingsMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts := UiKit.modal(self, 620, "Einstellungen")
	var v: VBoxContainer = parts[1]
	v.add_child(UiKit.title("Audio", 18))
	master_slider = _slider_row(v, "Gesamtlautstärke", settings.master_volume, settings.set_master_volume)
	music_slider = _slider_row(v, "Musik", settings.music_volume, settings.set_music_volume)
	sfx_slider = _slider_row(v, "Effekte", settings.sfx_volume, settings.set_sfx_volume)
	v.add_child(UiKit.title("Anzeige", 18))
	fullscreen_toggle = CheckButton.new()
	fullscreen_toggle.text = "Vollbild"
	fullscreen_toggle.add_theme_font_size_override("font_size", 22)
	fullscreen_toggle.button_pressed = settings.fullscreen
	fullscreen_toggle.toggled.connect(settings.set_fullscreen)
	fullscreen_toggle.disabled = OS.has_feature("web")
	v.add_child(fullscreen_toggle)
	v.add_child(UiKit.title("Spielstand", 18))
	reset_button = Button.new()
	reset_button.text = "Spielstand zurücksetzen …"
	reset_button.theme_type_variation = &"DangerButton"
	reset_button.pressed.connect(func(): reset_requested.emit())
	v.add_child(reset_button)
	var back := Button.new()
	back.text = "Zurück"
	back.pressed.connect(close)
	v.add_child(back)
	UiKit.pop_in.call_deferred(parts[2])


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _slider_row(parent: Control, caption: String, value: float, setter: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var l := UiKit.label(caption, 21)
	l.custom_minimum_size = Vector2(210, 0)
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var pct := UiKit.label("%d %%" % int(round(value * 100)), 19, Palette.UI_TEXT_DIM)
	pct.custom_minimum_size = Vector2(64, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(pct)
	slider.value_changed.connect(func(v):
		setter.call(v)
		pct.text = "%d %%" % int(round(v * 100)))
	return slider

class_name Hud
extends CanvasLayer
## Heads-up display. Composes the UI components, connects them to GameState
## actions and turns simulation signals into feedback. Also owns the menu flow
## (pause » settings » confirm). Runs while paused so the menus work.

var state: GameState

var resource_bar: ResourceBar
var action_panel: ActionPanel
var upgrade_panel: UpgradePanel
var worker_panel: WorkerPanel
var toast: Toast
var pause_menu: PauseMenu
var settings_menu: SettingsMenu
var confirm_dialog: ConfirmDialog

var _root: Control
var _hint: PanelContainer
var _banner: Label
var _menu_layer: Control
## Ledger changes arrive every frame once workers produce; the HUD coalesces
## them and redraws at most REFRESH_INTERVAL seconds apart.
const REFRESH_INTERVAL := 0.1
var _dirty := false
var _since_refresh := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = ThemeFactory.build()
	add_child(_root)
	_build_logo()
	resource_bar = ResourceBar.new()
	_root.add_child(resource_bar)
	_build_top_buttons()
	upgrade_panel = UpgradePanel.new()
	_root.add_child(upgrade_panel)
	upgrade_panel.buy_requested.connect(_on_buy_upgrade)
	worker_panel = WorkerPanel.new()
	_root.add_child(worker_panel)
	worker_panel.hire_requested.connect(_on_hire_worker)
	action_panel = ActionPanel.new()
	_root.add_child(action_panel)
	action_panel.sell_requested.connect(_on_sell_pressed)
	action_panel.tool_upgrade_requested.connect(_on_tool_upgrade_pressed)
	_build_hint()
	_build_banner()
	toast = Toast.new()
	_root.add_child(toast)
	_menu_layer = Control.new()
	_menu_layer.name = "Menus"
	_menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_menu_layer)
	Game.state_ready.connect(_bind_state)
	Game.offline_progress_applied.connect(_show_offline_popup)
	if Game.state:
		_bind_state(Game.state)


# --- State binding ---------------------------------------------------------------

func _bind_state(new_state: GameState) -> void:
	if state:
		_unbind_state()
	state = new_state
	state.ledger.changed.connect(_on_ledger_changed)
	state.stats_changed.connect(refresh)
	state.progression.leveled_up.connect(_on_level_up)
	state.level_reward.connect(_on_level_reward)
	state.purchase_succeeded.connect(_on_purchase_succeeded)
	state.purchase_failed.connect(_on_purchase_failed)
	state.forest.tree_felled.connect(_on_tree_felled)
	upgrade_panel.build(state)
	worker_panel.build(state)
	refresh(false)


func _unbind_state() -> void:
	var pairs := [
		[state.ledger.changed, _on_ledger_changed], [state.stats_changed, refresh],
		[state.progression.leveled_up, _on_level_up], [state.level_reward, _on_level_reward],
		[state.purchase_succeeded, _on_purchase_succeeded], [state.purchase_failed, _on_purchase_failed],
		[state.forest.tree_felled, _on_tree_felled],
	]
	for p in pairs:
		if (p[0] as Signal).is_connected(p[1]):
			(p[0] as Signal).disconnect(p[1])


func refresh(animate: bool = true) -> void:
	if state == null:
		return
	resource_bar.refresh(state, animate)
	action_panel.refresh(state)
	upgrade_panel.refresh(state)
	worker_panel.refresh(state)
	_dirty = false
	_since_refresh = 0.0


func _on_ledger_changed(_id: StringName, _amount: float, _delta: float) -> void:
	_dirty = true


func _process(delta: float) -> void:
	_since_refresh += delta
	if _dirty and _since_refresh >= REFRESH_INTERVAL:
		refresh(true)


# --- Actions ----------------------------------------------------------------------

func _on_sell_pressed() -> void:
	var coins := state.sell_all_wood()
	if coins > 0.0:
		UiKit.flash(resource_bar.coin_label)
		toast.show_message("+%s Münzen verdient" % EconomyMath.format_number(coins), true)
	refresh(true)


func _on_tool_upgrade_pressed() -> void:
	state.upgrade_tool()


func _on_buy_upgrade(id: StringName, amount: int = 1) -> void:
	state.buy_upgrade(id, amount)


func _on_hire_worker(id: StringName, amount: int = 1) -> void:
	state.hire_worker(id, amount)


func _on_purchase_succeeded(kind: StringName, id: StringName) -> void:
	var target: Control
	var text: String
	if kind == &"upgrade":
		var def := state.upgrades.get_def(id)
		target = upgrade_panel.rows.get(id)
		text = "%s » Stufe %d" % [def.display_name, state.upgrades.level_of(id)]
	elif kind == &"worker":
		var wdef := state.workers.get_def(id)
		target = worker_panel.rows.get(id)
		text = "%s eingestellt – jetzt %d" % [wdef.display_name, state.workers.count_of(id)]
	else:
		target = action_panel.tool_card()
		text = "%s gekauft!" % state.tools.current().display_name
		show_banner("%s!" % state.tools.current().display_name)
	if target:
		UiKit.flash(target)
		UiKit.sparkle(_root, target.get_global_rect().get_center())
	toast.show_message(text, true)
	refresh(true)


func _on_purchase_failed(kind: StringName, id: StringName, result: Purchase.Result, detail: Dictionary) -> void:
	var target: Control = action_panel.tool_card()
	if kind == &"upgrade":
		target = upgrade_panel.rows.get(id)
	elif kind == &"worker":
		target = worker_panel.rows.get(id)
	if target:
		UiKit.shake(target)
		UiKit.flash(target, Color(1.4, 0.75, 0.7))
	toast.show_message(Purchase.message(result, detail), false)
	refresh(true)


func _on_level_up(level: int) -> void:
	show_banner("Level %d!" % level)


func _on_level_reward(_level: int, coins: float) -> void:
	toast.show_message("Levelbonus: +%s Münzen" % EconomyMath.format_number(coins), true)


func _on_tree_felled(_slot: TreeSlot, _species: TreeSpecies) -> void:
	_dismiss_hint()


# --- Menus ------------------------------------------------------------------------

func is_menu_open() -> bool:
	return pause_menu != null or settings_menu != null or confirm_dialog != null


func open_pause_menu() -> void:
	if pause_menu:
		return
	Game.set_paused(true)
	pause_menu = PauseMenu.new()
	_menu_layer.add_child(pause_menu)
	pause_menu.setup()
	pause_menu.resume_requested.connect(close_menus)
	pause_menu.settings_requested.connect(open_settings)
	pause_menu.reset_requested.connect(ask_reset)
	pause_menu.quit_requested.connect(func(): Game.quit_game())


func open_settings() -> void:
	if settings_menu:
		return
	if pause_menu == null:
		open_pause_menu()
	pause_menu.visible = false
	settings_menu = SettingsMenu.new()
	_menu_layer.add_child(settings_menu)
	settings_menu.setup(Game.settings)
	settings_menu.reset_requested.connect(ask_reset)
	settings_menu.closed.connect(func():
		settings_menu = null
		if pause_menu:
			pause_menu.visible = true)


func ask_reset() -> void:
	if confirm_dialog:
		return
	confirm_dialog = ConfirmDialog.new()
	_menu_layer.add_child(confirm_dialog)
	confirm_dialog.setup("Neu beginnen?", "Dein gesamter Fortschritt (Holz, Münzen, Level, Werkzeuge und Upgrades) wird unwiderruflich gelöscht. Einstellungen bleiben erhalten.", "Zurücksetzen")
	confirm_dialog.confirmed.connect(func():
		confirm_dialog = null
		close_menus()
		Game.reset_game()
		_restore_hint()
		toast.show_message("Neues Spiel gestartet", true))
	confirm_dialog.cancelled.connect(func(): confirm_dialog = null)


func close_menus() -> void:
	for m in [settings_menu, pause_menu, confirm_dialog]:
		if m and is_instance_valid(m):
			m.queue_free()
	settings_menu = null
	pause_menu = null
	confirm_dialog = null
	Game.set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if confirm_dialog:
		confirm_dialog.cancel_button.pressed.emit()
	elif settings_menu:
		settings_menu.close()
	elif pause_menu:
		close_menus()
	else:
		open_pause_menu()


# --- Construction ---------------------------------------------------------------------

func _build_logo() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(28, 20)
	box.add_theme_constant_override("separation", -6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(box)
	var title := UiKit.label("TIMBER TYCOON", 44, Palette.UI_GOLD, 14)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	title.add_theme_constant_override("shadow_offset_y", 5)
	box.add_child(title)
	box.add_child(UiKit.label("by Grimoire Interactive", 18))


func _build_top_buttons() -> void:
	var row := HBoxContainer.new()
	row.name = "TopButtons"
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_right = -24
	row.offset_top = 22
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.add_theme_constant_override("separation", 12)
	_root.add_child(row)
	var settings_btn := UiKit.icon_button(ResourceIcon.Kind.GEAR, "Einstellungen")
	settings_btn.name = "SettingsButton"
	settings_btn.pressed.connect(open_settings)
	row.add_child(settings_btn)
	var pause_btn := UiKit.icon_button(ResourceIcon.Kind.PAUSE, "Pause (Esc)")
	pause_btn.name = "PauseButton"
	pause_btn.pressed.connect(open_pause_menu)
	row.add_child(pause_btn)


func _build_hint() -> void:
	_hint = PanelContainer.new()
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 24
	_hint.offset_bottom = -24
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_hint.add_child(row)
	row.add_child(ResourceIcon.new(ResourceIcon.Kind.AXE, 40))
	row.add_child(UiKit.label("Klicke auf einen Baum, um ihn zu fällen.\nGedrückt halten = weiterhacken.", 19))
	var tw := _hint.create_tween().set_loops()
	tw.tween_property(_hint, "modulate", Color(1, 1, 1, 0.75), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_hint, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)


func _dismiss_hint() -> void:
	if _hint.has_meta("dismissed"):
		return
	_hint.set_meta("dismissed", true)
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(_hint, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_hint.hide)


func _restore_hint() -> void:
	_hint.remove_meta("dismissed")
	_hint.show()


func _build_banner() -> void:
	_banner = UiKit.label("", 64, Palette.UI_GOLD, 18)
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_top = 150
	_banner.offset_left = -400
	_banner.offset_right = 400
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	_banner.add_theme_constant_override("shadow_offset_y", 6)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_root.add_child(_banner)


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.pivot_offset = Vector2(400, 40)
	_banner.scale = Vector2(0.3, 0.3)
	_banner.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)


func _show_offline_popup(summary: Dictionary) -> void:
	var parts := UiKit.modal(_menu_layer, 540, "Willkommen zurück!")
	var dim: Control = parts[0]
	var v: VBoxContainer = parts[1]
	var body := UiKit.label(offline_summary_text(summary), 21)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(body)
	var ok := Button.new()
	ok.text = "Weiter fällen"
	ok.pressed.connect(dim.queue_free)
	v.add_child(ok)
	UiKit.pop_in.call_deferred(parts[2])


## Text of the welcome-back popup: away time, worker earnings and the share
## of production earned offline.
static func offline_summary_text(summary: Dictionary) -> String:
	var mins := int(summary.get("seconds", 0.0) / 60.0)
	var away := "%d Std. %d Min." % [mins / 60, mins % 60] if mins >= 60 else "%d Minuten" % mins
	var lines := PackedStringArray(["Du warst %s weg." % away])
	var gains: Dictionary = summary.get("gains", {})
	var wood: float = gains.get(ResourceIds.WOOD, 0.0)
	var coins: float = gains.get(ResourceIds.COINS, 0.0)
	if wood > 0.0 or coins > 0.0:
		var parts := PackedStringArray()
		if wood >= 1.0:
			parts.append("+%s Holz" % EconomyMath.format_number(wood))
		if coins >= 1.0:
			parts.append("+%s Münzen" % EconomyMath.format_number(coins))
		lines.append("Deine Arbeiter haben verdient: %s" % ", ".join(parts))
		var factor: float = summary.get("factor", 0.0)
		lines.append("(Offline-Ertrag: %d %%%s)" % [roundi(factor * 100.0), " – mehr mit der Nachtwache" if factor < 0.999 else ""])
	else:
		lines.append("Gefällte Bäume sind in der Zwischenzeit nachgewachsen.")
	return "\n".join(lines)

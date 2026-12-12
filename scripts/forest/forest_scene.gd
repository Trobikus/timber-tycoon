class_name ForestScene
extends Node2D
## Builds and runs the central forest scene. It owns no game rules: it turns
## player input into GameState actions and GameState signals into visuals.

## Presentation events other systems (audio) can react to.
signal tree_landed
signal wood_collected

const SKY_SHADER := preload("res://shaders/sky.gdshader")
const TREE_SCENE := preload("res://scenes/forest/tree_view.tscn")
const LUMBERJACK_SCENE := preload("res://scenes/characters/lumberjack.tscn")

## Ground positions of the forest slots (x, y). y also defines depth.
const SLOT_POSITIONS: Array[Vector2] = [
	Vector2(530, 800), Vector2(745, 822), Vector2(960, 794), Vector2(1175, 818), Vector2(1385, 802),
]
const DEPTH_NEAR_Y := 900.0
const DEPTH_FAR_Y := 760.0
const CABIN_POS := Vector2(150, 800)
const WOODPILE_POS := Vector2(345, 812)
const HOME_POS := Vector2(420, 890)
## The lumberjack stands slightly in front of the trunk so he is never hidden.
const STAND_OFFSET := Vector2(-92.0, 26.0)

var state: GameState
var tree_views: Array[TreeView] = []
var lumberjack: Lumberjack
var crew: WorkerCrew

var _camera: Camera2D
var _parallax_layers: Array[Node2D] = []
var _world: Node2D
var _fx: FxSpawner
var _woodpile: WoodpileView
var _held_slot := -1
var _shake_tween: Tween


func _ready() -> void:
	_build_background()
	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	add_child(_world)
	_fx = FxSpawner.new()
	_fx.name = "Fx"
	add_child(_fx)
	_build_props()
	crew = WorkerCrew.new()
	crew.name = "WorkerCrew"
	add_child(crew)
	_build_foreground()
	_camera = Camera2D.new()
	_camera.position = Vector2(960, 540)
	add_child(_camera)
	_camera.make_current()
	Game.state_ready.connect(_bind_state)
	if Game.state:
		_bind_state(Game.state)


static func depth_scale(y: float) -> float:
	return lerpf(0.86, 1.06, clampf(inverse_lerp(DEPTH_FAR_Y, DEPTH_NEAR_Y, y), 0.0, 1.0))


func _bind_state(new_state: GameState) -> void:
	if state:
		_disconnect_state()
	state = new_state
	for v in tree_views:
		v.queue_free()
	tree_views.clear()
	for slot in state.forest.slots:
		var view: TreeView = TREE_SCENE.instantiate()
		var pos := SLOT_POSITIONS[slot.index % SLOT_POSITIONS.size()]
		view.position = pos
		view.scale = Vector2.ONE * depth_scale(pos.y)
		_world.add_child(view)
		view.setup(slot, state.forest.species_of(slot))
		view.fall_landed.connect(_on_tree_landed)
		view.fall_finished.connect(_on_tree_fall_finished)
		tree_views.append(view)
	if lumberjack == null:
		lumberjack = LUMBERJACK_SCENE.instantiate()
		_world.add_child(lumberjack)
		lumberjack.impact.connect(_on_impact)
		lumberjack.swing_finished.connect(_on_swing_finished)
	lumberjack.reset_to(HOME_POS, depth_scale(HOME_POS.y))
	_held_slot = -1
	lumberjack.set_tool(state.tools.current())
	_apply_stats()
	state.stats_changed.connect(_apply_stats)
	state.tree_chopped.connect(_on_tree_chopped)
	state.forest.tree_felled.connect(_on_tree_felled)
	state.forest.tree_sprouted.connect(_on_tree_sprouted)
	state.forest.tree_regrown.connect(_on_tree_regrown)
	state.tools.tool_changed.connect(_on_tool_changed)
	state.ledger.changed.connect(_on_resource_changed)
	_woodpile.set_wood(state.ledger.get_amount(ResourceIds.WOOD))
	crew.clear()
	crew.bind(state, _world)


func _apply_stats() -> void:
	lumberjack.move_speed = state.move_speed()
	lumberjack.swing_speed_scale = state.swing_speed_multiplier()


func _disconnect_state() -> void:
	for c in state.tree_chopped.get_connections():
		state.tree_chopped.disconnect(c.callable)
	for sig in [state.stats_changed, state.forest.tree_felled, state.forest.tree_sprouted, state.forest.tree_regrown, state.tools.tool_changed, state.ledger.changed]:
		for c in sig.get_connections():
			if c.callable.get_object() == self:
				sig.disconnect(c.callable)


# --- Input ----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	var released := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
	if released:
		_held_slot = -1
		return
	if not pressed:
		return
	var idx := tree_at(get_global_mouse_position() if event is InputEventMouseButton else _screen_to_world(event.position))
	if idx >= 0:
		_held_slot = idx
		chop_slot(idx)
		get_viewport().set_input_as_handled()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


## Front-most choppable tree under a world position, or -1.
func tree_at(world_pos: Vector2) -> int:
	var best := -1
	var best_y := -INF
	for v in tree_views:
		if not v.is_choppable():
			continue
		var local := v.to_local(world_pos)
		if v.hit_rect().has_point(local) and v.position.y > best_y:
			best = v.slot.index
			best_y = v.position.y
	return best


## Sends the lumberjack to chop a slot (also used by tests and the capture tool).
func chop_slot(idx: int) -> void:
	var view := tree_views[idx]
	if not view.is_choppable():
		return
	view.fall_direction = 1.0
	var s := depth_scale(view.position.y)
	var stand := view.position + Vector2(STAND_OFFSET.x * s, STAND_OFFSET.y)
	lumberjack.request_chop(idx, stand, s)


# --- State -> visuals -------------------------------------------------------------

func _on_impact(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= tree_views.size():
		return
	if not tree_views[slot_index].is_choppable():
		lumberjack.cancel_swings()
		return
	state.chop(slot_index)


func _on_swing_finished(slot_index: int) -> void:
	if _held_slot == slot_index and slot_index >= 0 and tree_views[slot_index].is_choppable() and lumberjack.is_idle():
		chop_slot(slot_index)


func _on_tree_chopped(slot_index: int, damage: float, felled: bool) -> void:
	var view := tree_views[slot_index]
	var hit_pos := view.trunk_hit_global_position()
	_fx.wood_chips(hit_pos, view.fall_direction, view.species.trunk_color)
	_fx.leaves(view.crown_global_position(), view.species.foliage_dark, view.species.foliage_light, 3 + int(damage))
	if not felled:
		view.play_hit(damage)
		_shake(2.5, 0.12)


func _on_tree_felled(slot: TreeSlot, species: TreeSpecies) -> void:
	var view := tree_views[slot.index]
	lumberjack.cancel_swings()
	_held_slot = -1
	view.play_fall()
	_fx.leaves(view.crown_global_position(), species.foliage_dark, species.foliage_light, 14)


func _on_tree_landed(view: TreeView, crown_pos: Vector2) -> void:
	var ground := Vector2(crown_pos.x, view.global_position.y)
	_fx.dust(ground, view.species.crown_width * 0.8 * view.scale.x)
	_fx.dust(view.global_position + Vector2(view.species.height * 0.35 * view.scale.x, 0), 120)
	_shake(9.0, 0.35)
	tree_landed.emit()


func _on_tree_fall_finished(view: TreeView) -> void:
	var sp := view.species
	var mid := view.global_position + Vector2(sp.height * 0.45 * view.scale.x * view.fall_direction, -20)
	_fx.logs(mid, int(sp.wood_yield) + 2)
	wood_collected.emit()
	_fx.floating_text(mid + Vector2(0, -60), "+%s Holz" % EconomyMath.format_number(sp.wood_yield), Palette.WOOD_LIGHT, 40)
	_fx.floating_text(mid + Vector2(0, -10), "+%s XP" % EconomyMath.format_number(sp.xp_yield), Palette.XP_BAR, 28)


func _on_tree_sprouted(slot: TreeSlot) -> void:
	tree_views[slot.index].play_sprout()


func _on_tree_regrown(slot: TreeSlot) -> void:
	var view := tree_views[slot.index]
	view.play_regrow(state.forest.species_of(slot))
	_fx.sparkles(view.global_position + Vector2(0, -60), view.species.foliage_light)


func _on_tool_changed(tool: ToolDefinition) -> void:
	lumberjack.set_tool(tool)
	_fx.sparkles(lumberjack.global_position + Vector2(30, -120), tool.edge_color)


func _on_resource_changed(id: StringName, amount: float, _delta: float) -> void:
	if id == ResourceIds.WOOD:
		_woodpile.set_wood(amount)


func _shake(strength: float, duration: float) -> void:
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 6
	for i in steps:
		var falloff := 1.0 - float(i) / steps
		_shake_tween.tween_property(_camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * falloff, duration / steps)
	_shake_tween.tween_property(_camera, "offset", Vector2.ZERO, duration / steps)


# --- Parallax ---------------------------------------------------------------------

func _process(_delta: float) -> void:
	# One cheap loop for the whole background: subtle parallax from the pointer.
	var vp := get_viewport_rect().size
	if vp.x <= 0.0:
		return
	var m := (get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.5)) * 2.0
	m = m.clamp(Vector2(-1, -1), Vector2(1, 1))
	for layer in _parallax_layers:
		var f: float = layer.get_meta("parallax", 0.0)
		layer.position = layer.position.lerp(Vector2(-m.x * 40.0 * f, -m.y * 10.0 * f), 0.06)


# --- Scene construction -------------------------------------------------------------

func _build_background() -> void:
	var sky := ColorRect.new()
	sky.name = "Sky"
	sky.position = Vector2(-900, -400)
	sky.size = Vector2(3720, 1300)
	var mat := ShaderMaterial.new()
	mat.shader = SKY_SHADER
	mat.set_shader_parameter("aspect", sky.size.x / sky.size.y)
	mat.set_shader_parameter("sun_uv", Vector2((1460.0 + 900.0) / 3720.0, (250.0 + 400.0) / 1300.0))
	sky.material = mat
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var clouds := CloudLayer.new()
	clouds.name = "Clouds"
	clouds.set_meta("parallax", 0.08)
	add_child(clouds)
	_parallax_layers.append(clouds)
	var birds := BirdFlock.new()
	birds.name = "Birds"
	add_child(birds)
	_add_landscape({"base_y": 600.0, "amplitude": 210.0, "frequency": 1.0, "color": Palette.MOUNTAIN, "peaks": true, "seed_value": 4, "parallax": 0.15, "rim_color": Color(1, 1, 1, 0.25)})
	_add_landscape({"base_y": 610.0, "amplitude": 34.0, "frequency": 1.2, "color": Palette.HILL_FAR, "seed_value": 9, "parallax": 0.3, "tree_color": Palette.HILL_FAR.darkened(0.12), "tree_height": 34.0, "tree_density": 1.4})
	_add_landscape({"base_y": 660.0, "amplitude": 26.0, "frequency": 1.6, "color": Palette.HILL_MID, "seed_value": 21, "parallax": 0.5, "tree_color": Palette.HILL_MID.darkened(0.15), "tree_height": 58.0, "tree_density": 1.1})
	_add_landscape({"base_y": 690.0, "amplitude": 14.0, "frequency": 2.0, "color": Palette.HILL_NEAR, "seed_value": 33, "parallax": 0.7, "tree_color": Palette.HILL_NEAR.darkened(0.12), "tree_height": 86.0, "tree_density": 0.9})
	var ground := GroundLayer.new()
	ground.name = "Ground"
	add_child(ground)


func _add_landscape(props: Dictionary) -> void:
	var layer := LandscapeLayer.new()
	for key in props:
		layer.set(key, props[key])
	layer.set_meta("parallax", props.get("parallax", 0.0))
	add_child(layer)
	_parallax_layers.append(layer)


func _build_props() -> void:
	var cabin := CabinView.new()
	cabin.name = "Cabin"
	cabin.position = CABIN_POS
	_world.add_child(cabin)
	_woodpile = WoodpileView.new()
	_woodpile.name = "Woodpile"
	_woodpile.position = WOODPILE_POS
	_world.add_child(_woodpile)
	var chopping_block := DrawNode.new(_paint_chopping_block)
	chopping_block.position = Vector2(300, 905)
	_world.add_child(chopping_block)
	for data in [[Vector2(1640, 790), 240.0, 130.0, 5, true], [Vector2(1880, 860), 200.0, 110.0, 6, false], [Vector2(-30, 780), 240.0, 120.0, 8, false]]:
		var bush := FoliageCluster.new()
		bush.position = data[0]
		bush.width = data[1]
		bush.height = data[2]
		bush.seed_value = data[3]
		bush.berries = data[4]
		_world.add_child(bush)


func _build_foreground() -> void:
	var fg := Node2D.new()
	fg.name = "Foreground"
	fg.z_index = 30
	add_child(fg)
	for data in [[Vector2(-60, 1130), 520.0, 190.0, 13], [Vector2(2000, 1140), 560.0, 200.0, 17], [Vector2(980, 1215), 700.0, 120.0, 19]]:
		var bush := FoliageCluster.new()
		bush.position = data[0]
		bush.width = data[1]
		bush.height = data[2]
		bush.seed_value = data[3]
		bush.dark = Color(0.11, 0.3, 0.15)
		bush.mid = Color(0.18, 0.42, 0.2)
		bush.light = Color(0.32, 0.58, 0.26)
		fg.add_child(bush)
	var ambient := CPUParticles2D.new()
	ambient.name = "AmbientLeaves"
	ambient.texture = TextureFactory.get_texture(&"leaf")
	ambient.position = Vector2(960, 260)
	ambient.amount = 12
	ambient.lifetime = 9.0
	ambient.preprocess = 9.0
	ambient.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ambient.emission_rect_extents = Vector2(1100, 40)
	ambient.direction = Vector2(1, 0.4)
	ambient.spread = 30.0
	ambient.initial_velocity_min = 20.0
	ambient.initial_velocity_max = 50.0
	ambient.gravity = Vector2(10, 45)
	ambient.angular_velocity_min = -90.0
	ambient.angular_velocity_max = 90.0
	ambient.angle_max = 360.0
	ambient.scale_amount_min = 0.5
	ambient.scale_amount_max = 0.9
	ambient.color_initial_ramp = FxSpawner._ramp(Color(0.85, 0.65, 0.25), Color(0.55, 0.75, 0.3))
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.1, Color.WHITE)
	fade.add_point(0.85, Color.WHITE)
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	ambient.color_ramp = fade
	fg.add_child(ambient)


func _paint_chopping_block(ci: CanvasItem) -> void:
	ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(4, 4), 42, 9), Palette.SHADOW)
	var body := PackedVector2Array([Vector2(-34, 2), Vector2(-30, -36), Vector2(30, -36), Vector2(34, 2)])
	DrawUtils.outlined_polygon(ci, body, Palette.WOOD_MID, Palette.OUTLINE, 4.0)
	ci.draw_line(Vector2(-14, -30), Vector2(-16, -2), Palette.WOOD_DARK, 2.0)
	ci.draw_line(Vector2(12, -32), Vector2(14, -4), Palette.WOOD_DARK, 2.0)
	DrawUtils.outlined_ellipse(ci, Vector2(0, -36), 30, 10, Palette.WOOD_LIGHT, Palette.OUTLINE, 3.0)
	ci.draw_arc(Vector2(0, -36), 18, 0, TAU, 20, Palette.WOOD_RING, 2.0)
	ci.draw_arc(Vector2(0, -36), 8, 0, TAU, 14, Palette.WOOD_RING, 2.0)

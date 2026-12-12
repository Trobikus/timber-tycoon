class_name WorkerCrew
extends Node2D
## Shows the hired workers in the forest scene: woodcutters split logs next to
## the trees, foresters plant saplings, carriers haul logs along the path to the
## woodpile. The number of figures follows WorkerSystem (capped per role); the
## figures are presentation only and never touch the simulation.
## Children are added to the scene's y-sorted world so depth stays correct.

const MAX_FIGURES := {
	WorkerDefinition.Role.CUTTER: 3,
	WorkerDefinition.Role.FORESTER: 2,
	WorkerDefinition.Role.CARRIER: 3,
}
## Work spots right of the tree trunks: the player's lumberjack always stands
## on the left side of a tree, so these never overlap him.
const CUTTER_SPOTS: Array[Vector2] = [Vector2(805, 860), Vector2(590, 838), Vector2(1020, 832)]
## Foresters plant on the side facing away from the lumberjack's stand points.
const FORESTER_SPOTS: Array[Vector2] = [Vector2(1240, 858), Vector2(165, 872)]
const FORESTER_FACING: Array[float] = [-1.0, 1.0]
const SPOT_SCALE := 0.6
## Carrier route along the path: from the back woods to the woodpile.
const ROUTE_START := Vector2(1480, 944)
const ROUTE_END := Vector2(440, 918)
const CARRIER_SCALE := 0.72
const CARRIER_SPEED := 120.0

var world: Node2D
var figures := {}  # Role -> Array[Node2D] (each entry is a group root)
var _state: GameState


func bind(state: GameState, target_world: Node2D) -> void:
	world = target_world
	if _state and _state.workers.workers_hired.is_connected(_on_hired):
		_state.workers.workers_hired.disconnect(_on_hired)
	_state = state
	_state.workers.workers_hired.connect(_on_hired)
	sync()


## Number of figures shown for a role (for tests and the HUD).
func visible_count(role: WorkerDefinition.Role) -> int:
	return (figures.get(role, []) as Array).size()


func sync() -> void:
	if _state == null or world == null:
		return
	for role in MAX_FIGURES:
		var want := mini(_state.workers.count_by_role(role), MAX_FIGURES[role])
		var list: Array = figures.get(role, [])
		while list.size() > want:
			(list.pop_back() as Node).queue_free()
		while list.size() < want:
			list.append(_spawn(role, list.size()))
		figures[role] = list


func clear() -> void:
	for role in figures:
		for n in figures[role]:
			(n as Node).queue_free()
	figures.clear()


func _on_hired(_def: WorkerDefinition, _count: int, _total: int) -> void:
	sync()


func _spawn(role: WorkerDefinition.Role, index: int) -> Node2D:
	match role:
		WorkerDefinition.Role.CUTTER:
			return _spawn_spot_worker(WorkerFigure.Look.CUTTER, CUTTER_SPOTS[index], index, true)
		WorkerDefinition.Role.FORESTER:
			var g := _spawn_spot_worker(WorkerFigure.Look.FORESTER, FORESTER_SPOTS[index], index, false)
			g.scale.x *= FORESTER_FACING[index]
			return g
	return _spawn_carrier(index)


func _spawn_spot_worker(look: WorkerFigure.Look, spot: Vector2, index: int, with_tree: bool) -> Node2D:
	var group := Node2D.new()
	group.name = "Crew_%s_%d" % [WorkerFigure.Look.keys()[look], index]
	group.position = spot
	group.scale = Vector2.ONE * SPOT_SCALE
	world.add_child(group)
	var prop := DrawNode.new(_paint_chopping_block if with_tree else _paint_sapling)
	prop.position = Vector2(36, 0) if with_tree else Vector2(48, 0)
	group.add_child(prop)
	var fig := WorkerFigure.new(look)
	group.add_child(fig)
	fig.desync(index * 0.37)
	return group


func _spawn_carrier(index: int) -> Node2D:
	var fig := WorkerFigure.new(WorkerFigure.Look.CARRIER)
	fig.name = "Crew_CARRIER_%d" % index
	fig.scale = Vector2.ONE * CARRIER_SCALE
	world.add_child(fig)
	var length := ROUTE_START.distance_to(ROUTE_END)
	var leg := length / CARRIER_SPEED
	# Stagger carriers along the route so they never overlap.
	var offset := fmod(index * 0.37, 1.0)
	fig.position = ROUTE_START.lerp(ROUTE_END, offset)
	fig.carrying = true
	fig.face(-1.0)
	var tw := fig.create_tween().set_loops()
	tw.tween_property(fig, "position", ROUTE_END, leg * (1.0 - offset))
	tw.tween_callback(func(): fig.carrying = false; fig.face(1.0))
	tw.tween_property(fig, "position", ROUTE_START, leg)
	tw.tween_callback(func(): fig.carrying = true; fig.face(-1.0))
	tw.tween_property(fig, "position", ROUTE_START.lerp(ROUTE_END, offset), leg * offset + 0.01)
	return fig


func _paint_chopping_block(ci: CanvasItem) -> void:
	ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(0, 2), 30, 7), Palette.SHADOW)
	var stump := DrawUtils.rounded_rect_points(Rect2(-22, -20, 44, 22), 5)
	DrawUtils.outlined_polygon(ci, stump, Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
	DrawUtils.outlined_ellipse(ci, Vector2(0, -20), 22, 7, Palette.WOOD_LIGHT, Palette.OUTLINE, 3.0)
	ci.draw_arc(Vector2(0, -20), 12, 0, TAU, 16, Palette.WOOD_RING, 2.0)
	# Split halves beside the block.
	for side in [-1.0, 1.0]:
		var half := DrawUtils.rounded_rect_points(Rect2(side * 30 - 9, -12, 18, 12), 4)
		DrawUtils.outlined_polygon(ci, half, Palette.WOOD_MID, Palette.OUTLINE, 2.5)


func _paint_sapling(ci: CanvasItem) -> void:
	DrawUtils.outlined_polygon(ci, DrawUtils.ellipse_points(Vector2(0, 0), 26, 8), Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
	ci.draw_line(Vector2(0, -2), Vector2(0, -34), Palette.OUTLINE, 6.0)
	ci.draw_line(Vector2(0, -2), Vector2(0, -34), Palette.GRASS_DARK, 3.0)
	for side in [-1.0, 1.0]:
		var leaf := Transform2D(side * -0.5, Vector2(side * 12, -30)) * DrawUtils.ellipse_points(Vector2.ZERO, 13, 7, 14)
		DrawUtils.outlined_polygon(ci, leaf, Palette.GRASS_LIGHT, Palette.OUTLINE, 2.5)

class_name Lumberjack
extends Node2D
## The player's lumberjack: a procedural vector rig animated by an
## AnimationPlayer whose animations are generated in code.
## Origin = between the feet. Facing right = rig.scale.x positive.

signal impact(slot_index: int)
signal swing_finished(slot_index: int)
signal arrived(slot_index: int)

const MAX_QUEUED_SWINGS := 3
const HIP := Vector2(0, -56)

var tool_def: ToolDefinition
## Walking speed in px/s and swing animation speed; set from GameState stats.
var move_speed := 360.0
var swing_speed_scale := 1.0
var target_slot := -1
var _queued_swings := 0
var _busy := false
var _walking := false
var _move_tween: Tween

var _rig: Node2D
var _torso: DrawNode
var _head: DrawNode
var _arm_front: DrawNode
var _arm_back: DrawNode
var _leg_front: DrawNode
var _leg_back: DrawNode
var _axe: DrawNode
var _shadow: DrawNode
var _anim: AnimationPlayer


func _ready() -> void:
	_build_rig()
	_build_animations()
	_anim.play(&"idle")


func set_tool(def: ToolDefinition) -> void:
	tool_def = def
	if _axe:
		_axe.queue_redraw()
		var tw := create_tween()
		tw.tween_property(_axe, "scale", Vector2.ONE * 1.35, 0.12)
		tw.tween_property(_axe, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func face(direction: float) -> void:
	_rig.scale.x = absf(_rig.scale.x) * signf(direction if direction != 0.0 else 1.0)


func facing() -> float:
	return signf(_rig.scale.x)


## Requests a chop on a slot. Walks there first if needed; swings are queued.
func request_chop(slot_index: int, stand_position: Vector2, depth_scale: float) -> void:
	if slot_index != target_slot or position.distance_to(stand_position) > 4.0:
		_queued_swings = 1
		target_slot = slot_index
		_walk_to(stand_position, depth_scale)
		return
	_queued_swings = mini(_queued_swings + 1, MAX_QUEUED_SWINGS)
	if not _busy and not _walking:
		_start_swing()


func cancel_swings() -> void:
	_queued_swings = 0


## Immediately returns to an idle pose at `pos` (used after a game reset).
func reset_to(pos: Vector2, depth_scale: float) -> void:
	if _move_tween:
		_move_tween.kill()
	_queued_swings = 0
	_busy = false
	_walking = false
	target_slot = -1
	position = pos
	scale = Vector2.ONE * depth_scale
	face(1.0)
	_anim.play(&"idle")


func is_idle() -> bool:
	return not _busy and not _walking


func _walk_to(dest: Vector2, depth_scale: float) -> void:
	if _move_tween:
		_move_tween.kill()
	_walking = true
	face(dest.x - position.x)
	_anim.play(&"walk")
	var dur := maxf(position.distance_to(dest) / move_speed, 0.12)
	_move_tween = create_tween().set_parallel(true)
	_move_tween.tween_property(self, "position", dest, dur)
	_move_tween.tween_property(self, "scale", Vector2.ONE * depth_scale, dur)
	_move_tween.chain().tween_callback(_on_arrived)


func _on_arrived() -> void:
	_walking = false
	face(1.0)
	arrived.emit(target_slot)
	if _queued_swings > 0:
		_start_swing()
	else:
		_anim.play(&"idle")


func _start_swing() -> void:
	_busy = true
	_queued_swings -= 1
	_anim.stop()
	_anim.play(&"chop", -1, swing_speed_scale)


## Called from the chop animation's method track at the moment of contact.
func _on_chop_impact() -> void:
	impact.emit(target_slot)


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name != &"chop":
		return
	_busy = false
	swing_finished.emit(target_slot)
	if _queued_swings > 0 and not _walking:
		_start_swing()
	elif not _walking and not _busy:
		_anim.play(&"idle")


# --- Rig construction ---------------------------------------------------------

func _build_rig() -> void:
	_shadow = DrawNode.new(func(ci): ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(4, 2), 40, 8), Palette.SHADOW))
	add_child(_shadow)
	_rig = Node2D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_leg_back = _part("LegBack", _rig, HIP + Vector2(-8, 0), _paint_leg.bind(true))
	_arm_back = null
	_torso = _part("Torso", _rig, HIP, _paint_torso)
	_arm_back = _part("ArmBack", _torso, Vector2(-14, -50), _paint_arm.bind(true))
	_arm_back.show_behind_parent = true
	_leg_front = _part("LegFront", _rig, HIP + Vector2(8, 0), _paint_leg.bind(false))
	_rig.move_child(_leg_front, 1)
	_head = _part("Head", _torso, Vector2(2, -60), _paint_head)
	_arm_front = _part("ArmFront", _torso, Vector2(10, -50), _paint_arm.bind(false))
	_axe = _part("Axe", _arm_front, Vector2(0, 40), _paint_axe)
	_axe.show_behind_parent = true
	_anim = AnimationPlayer.new()
	_anim.name = "AnimationPlayer"
	add_child(_anim)
	_anim.animation_finished.connect(_on_animation_finished)


func _part(part_name: String, parent: Node, pos: Vector2, painter: Callable) -> DrawNode:
	var n := DrawNode.new(painter)
	n.name = part_name
	n.position = pos
	parent.add_child(n)
	return n


func _paint_leg(ci: CanvasItem, back: bool) -> void:
	var jeans := Palette.JEANS_DARK if back else Palette.JEANS
	DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2(0, 0), Vector2(0, 40), 10), jeans, Palette.OUTLINE, 3.5)
	var boot := PackedVector2Array([Vector2(-11, 38), Vector2(10, 38), Vector2(22, 48), Vector2(22, 56), Vector2(-12, 56)])
	DrawUtils.outlined_polygon(ci, boot, Palette.BOOTS.darkened(0.25 if back else 0.0), Palette.OUTLINE, 3.5)
	ci.draw_line(Vector2(-11, 52), Vector2(22, 52), Palette.BOOTS.darkened(0.45), 3.0)


func _paint_torso(ci: CanvasItem) -> void:
	# Body (plaid shirt) – slightly pear shaped.
	var body := PackedVector2Array([
		Vector2(-22, 4), Vector2(-25, -20), Vector2(-21, -52), Vector2(-10, -62),
		Vector2(12, -62), Vector2(23, -52), Vector2(27, -20), Vector2(24, 4),
	])
	DrawUtils.outlined_polygon(ci, body, Palette.SHIRT, Palette.OUTLINE, 4.0)
	# Plaid: dark stripes clipped to the body polygon.
	for x in [-14.0, 0.0, 14.0]:
		var stripe := PackedVector2Array([Vector2(x - 3, 6), Vector2(x + 3, 6), Vector2(x + 3, -64), Vector2(x - 3, -64)])
		for poly in Geometry2D.intersect_polygons(stripe, body):
			ci.draw_colored_polygon(poly, Palette.SHIRT_DARK)
	for y in [-46.0, -30.0, -14.0]:
		var band := PackedVector2Array([Vector2(-30, y - 2.5), Vector2(30, y - 2.5), Vector2(30, y + 2.5), Vector2(-30, y + 2.5)])
		for poly in Geometry2D.intersect_polygons(band, body):
			ci.draw_colored_polygon(poly, Color(Palette.SHIRT_DARK, 0.75))
	# Suspenders.
	ci.draw_line(Vector2(-12, -60), Vector2(-9, 2), Palette.JEANS_DARK, 5.0)
	ci.draw_line(Vector2(13, -60), Vector2(11, 2), Palette.JEANS_DARK, 5.0)
	ci.draw_circle(Vector2(-9, -6), 2.5, Palette.UI_GOLD)
	ci.draw_circle(Vector2(11, -6), 2.5, Palette.UI_GOLD)
	# Belt.
	var belt := PackedVector2Array([Vector2(-23, -4), Vector2(25, -4), Vector2(25, 4), Vector2(-23, 4)])
	DrawUtils.outlined_polygon(ci, belt, Palette.BOOTS, Palette.OUTLINE, 2.5)
	DrawUtils.outlined_polygon(ci, PackedVector2Array([Vector2(-2, -5), Vector2(8, -5), Vector2(8, 5), Vector2(-2, 5)]), Palette.UI_GOLD, Palette.OUTLINE, 2.0)


func _paint_head(ci: CanvasItem) -> void:
	# Neck/face.
	DrawUtils.outlined_circle(ci, Vector2(2, -20), 21, Palette.SKIN, Palette.OUTLINE, 4.0)
	# Ear.
	DrawUtils.outlined_circle(ci, Vector2(-14, -18), 6, Palette.SKIN_SHADE, Palette.OUTLINE, 3.0)
	# Beard: big fluffy shape below and around the jaw.
	var beard := PackedVector2Array([
		Vector2(-14, -22), Vector2(-16, -8), Vector2(-10, 6), Vector2(0, 13), Vector2(12, 12),
		Vector2(22, 4), Vector2(25, -10), Vector2(22, -18), Vector2(14, -13), Vector2(4, -12), Vector2(-6, -16),
	])
	DrawUtils.outlined_polygon(ci, beard, Palette.BEARD, Palette.OUTLINE, 3.5)
	ci.draw_polyline(PackedVector2Array([Vector2(-6, -4), Vector2(0, 2), Vector2(8, 3)]), Palette.BEARD_LIGHT, 3.0)
	ci.draw_polyline(PackedVector2Array([Vector2(4, 6), Vector2(12, 6), Vector2(18, 0)]), Palette.BEARD_LIGHT, 3.0)
	# Moustache.
	DrawUtils.outlined_ellipse(ci, Vector2(14, -14), 9, 4.5, Palette.BEARD_LIGHT, Palette.OUTLINE, 2.5)
	# Nose, cheek, eye.
	DrawUtils.outlined_circle(ci, Vector2(20, -20), 5.5, Palette.SKIN_SHADE, Palette.OUTLINE, 2.5)
	ci.draw_circle(Vector2(10, -19), 5, Color(0.95, 0.5, 0.45, 0.45))
	ci.draw_circle(Vector2(12, -28), 3.4, Palette.OUTLINE)
	ci.draw_circle(Vector2(13, -29.2), 1.2, Color.WHITE)
	ci.draw_line(Vector2(7, -35), Vector2(16, -35.5), Palette.BEARD.darkened(0.2), 3.0)
	# Beanie with fold and pompom.
	var cap := PackedVector2Array([
		Vector2(-19, -30), Vector2(-17, -44), Vector2(-6, -53), Vector2(8, -54), Vector2(20, -46), Vector2(24, -32),
	])
	DrawUtils.outlined_polygon(ci, cap, Palette.BEANIE, Palette.OUTLINE, 3.5)
	ci.draw_line(Vector2(-4, -50), Vector2(-2, -34), Palette.BEANIE.darkened(0.2), 2.0)
	ci.draw_line(Vector2(8, -51), Vector2(9, -34), Palette.BEANIE.darkened(0.2), 2.0)
	var fold := DrawUtils.rounded_rect_points(Rect2(-21, -36, 47, 10), 4)
	DrawUtils.outlined_polygon(ci, fold, Palette.BEANIE_LIGHT, Palette.OUTLINE, 3.0)
	DrawUtils.outlined_circle(ci, Vector2(-8, -55), 7, Palette.UI_TEXT, Palette.OUTLINE, 3.0)


func _paint_arm(ci: CanvasItem, back: bool) -> void:
	var sleeve := Palette.SHIRT_DARK if back else Palette.SHIRT
	DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2(0, 0), Vector2(0, 30), 9), sleeve, Palette.OUTLINE, 3.5)
	if not back:
		ci.draw_line(Vector2(-5, 8), Vector2(5, 8), Palette.SHIRT_DARK, 3.0)
		ci.draw_line(Vector2(-6, 20), Vector2(6, 20), Palette.SHIRT_DARK, 3.0)
	DrawUtils.outlined_circle(ci, Vector2(0, 38), 8.5, Palette.SKIN_SHADE if back else Palette.SKIN, Palette.OUTLINE, 3.0)


func _paint_axe(ci: CanvasItem) -> void:
	var handle_c := tool_def.handle_color if tool_def else Palette.WOOD_MID
	var head_c := tool_def.head_color if tool_def else Palette.ROCK
	var edge_c := tool_def.edge_color if tool_def else Color.WHITE
	# Handle runs along the arm direction (+y), a bit longer than the forearm.
	var handle := DrawUtils.capsule(Vector2(0, -10), Vector2(0, 62), 4.5)
	DrawUtils.outlined_polygon(ci, handle, handle_c, Palette.OUTLINE, 3.0)
	ci.draw_line(Vector2(1.5, -6), Vector2(1.5, 58), handle_c.lightened(0.25), 1.5)
	# Head: blade towards +x (the swing direction).
	var head := PackedVector2Array([
		Vector2(-8, 46), Vector2(6, 46), Vector2(22, 38), Vector2(30, 46), Vector2(30, 70),
		Vector2(22, 76), Vector2(6, 66), Vector2(-8, 66),
	])
	DrawUtils.outlined_polygon(ci, head, head_c, Palette.OUTLINE, 3.5)
	var edge := PackedVector2Array([Vector2(24, 41), Vector2(30, 46), Vector2(30, 70), Vector2(24, 74), Vector2(26, 58)])
	ci.draw_colored_polygon(edge, edge_c)
	ci.draw_line(Vector2(4, 50), Vector2(16, 47), head_c.lightened(0.35), 2.0)


# --- Animations ----------------------------------------------------------------

func _build_animations() -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation(&"idle", _make_idle())
	lib.add_animation(&"walk", _make_walk())
	lib.add_animation(&"chop", _make_chop())
	_anim.add_animation_library(&"", lib)


func _track(anim: Animation, path: String, keys: Array, transitions: Array = []) -> void:
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, NodePath(path))
	anim.value_track_set_update_mode(t, Animation.UPDATE_CONTINUOUS)
	for i in keys.size():
		var trans: float = transitions[i] if i < transitions.size() else 1.0
		anim.track_insert_key(t, keys[i][0], keys[i][1], trans)


func _make_idle() -> Animation:
	var a := Animation.new()
	a.length = 2.4
	a.loop_mode = Animation.LOOP_LINEAR
	_track(a, "Rig/Torso:scale", [[0.0, Vector2.ONE], [1.2, Vector2(1.015, 1.03)], [2.4, Vector2.ONE]], [-2.0, -2.0, 1.0])
	_track(a, "Rig/Torso:rotation", [[0.0, 0.0], [1.2, -0.02], [2.4, 0.0]], [-2.0, -2.0])
	_track(a, "Rig/Torso/Head:rotation", [[0.0, 0.0], [0.8, 0.05], [1.8, -0.03], [2.4, 0.0]], [-2.0, -2.0, -2.0])
	_track(a, "Rig/Torso/ArmFront:rotation", [[0.0, 0.32], [1.2, 0.38], [2.4, 0.32]], [-2.0, -2.0])
	_track(a, "Rig/Torso/ArmBack:rotation", [[0.0, 0.12], [1.2, 0.18], [2.4, 0.12]], [-2.0, -2.0])
	_track(a, "Rig/LegFront:rotation", [[0.0, 0.0]])
	_track(a, "Rig/LegBack:rotation", [[0.0, 0.0]])
	_track(a, "Rig/Torso:position", [[0.0, HIP]])
	return a


func _make_walk() -> Animation:
	var a := Animation.new()
	a.length = 0.56
	a.loop_mode = Animation.LOOP_LINEAR
	var s := -2.0
	_track(a, "Rig/LegFront:rotation", [[0.0, -0.5], [0.28, 0.5], [0.56, -0.5]], [s, s])
	_track(a, "Rig/LegBack:rotation", [[0.0, 0.5], [0.28, -0.5], [0.56, 0.5]], [s, s])
	_track(a, "Rig/Torso/ArmBack:rotation", [[0.0, -0.45], [0.28, 0.45], [0.56, -0.45]], [s, s])
	_track(a, "Rig/Torso/ArmFront:rotation", [[0.0, 0.55], [0.28, 0.15], [0.56, 0.55]], [s, s])
	_track(a, "Rig/Torso:position", [[0.0, HIP], [0.14, HIP + Vector2(0, -5)], [0.28, HIP], [0.42, HIP + Vector2(0, -5)], [0.56, HIP]], [s, s, s, s])
	_track(a, "Rig/Torso:rotation", [[0.0, 0.06]])
	_track(a, "Rig/Torso:scale", [[0.0, Vector2.ONE]])
	_track(a, "Rig/Torso/Head:rotation", [[0.0, 0.0], [0.28, 0.04], [0.56, 0.0]])
	return a


func _make_chop() -> Animation:
	var a := Animation.new()
	a.length = 0.6
	# Wind-up (ease out), powerful swing (ease in), follow-through, recover.
	_track(a, "Rig/Torso/ArmFront:rotation", [[0.0, 0.35], [0.22, 2.75], [0.33, -1.25], [0.42, -1.05], [0.6, 0.35]], [0.4, 2.6, 0.6, -2.0])
	_track(a, "Rig/Torso/ArmBack:rotation", [[0.0, 0.15], [0.22, 2.55], [0.33, -1.0], [0.42, -0.85], [0.6, 0.15]], [0.4, 2.6, 0.6, -2.0])
	_track(a, "Rig/Torso:rotation", [[0.0, 0.0], [0.22, -0.16], [0.33, 0.2], [0.45, 0.14], [0.6, 0.0]], [0.5, 2.2, 1.0, -2.0])
	_track(a, "Rig/Torso/Head:rotation", [[0.0, 0.0], [0.22, -0.12], [0.33, 0.1], [0.6, 0.0]])
	_track(a, "Rig/Torso:scale", [[0.0, Vector2.ONE], [0.22, Vector2(0.97, 1.05)], [0.33, Vector2(1.05, 0.95)], [0.6, Vector2.ONE]])
	_track(a, "Rig/Torso:position", [[0.0, HIP], [0.33, HIP + Vector2(3, 3)], [0.6, HIP]])
	_track(a, "Rig/LegFront:rotation", [[0.0, 0.0], [0.33, -0.12], [0.6, 0.0]])
	_track(a, "Rig/LegBack:rotation", [[0.0, 0.0], [0.33, 0.1], [0.6, 0.0]])
	var m := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(m, NodePath("."))
	a.track_insert_key(m, 0.33, {"method": &"_on_chop_impact", "args": []})
	return a

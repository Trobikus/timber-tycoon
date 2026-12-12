class_name WorkerFigure
extends Node2D
## Small procedurally drawn helper for the forest scene. Purely cosmetic: the
## number of figures follows WorkerSystem, but production is computed as
## rate × count in the simulation. Animations are generated AnimationPlayer
## loops; there is no per-figure _process.

enum Look { CUTTER, FORESTER, CARRIER }

const OUTFITS := {
	Look.CUTTER: {"shirt": Color(0.93, 0.55, 0.2), "hat": Color(0.98, 0.78, 0.29), "pants": Color(0.3, 0.33, 0.4)},
	Look.FORESTER: {"shirt": Color(0.36, 0.55, 0.3), "hat": Color(0.45, 0.33, 0.2), "pants": Color(0.4, 0.33, 0.24)},
	Look.CARRIER: {"shirt": Color(0.3, 0.45, 0.7), "hat": Color(0.75, 0.2, 0.18), "pants": Color(0.36, 0.26, 0.18)},
}

var look: Look = Look.CUTTER
var carrying := false:
	set(v):
		carrying = v
		if _load:
			_load.visible = v

var _rig: Node2D
var _torso: DrawNode
var _leg_front: DrawNode
var _leg_back: DrawNode
var _arm_front: DrawNode
var _arm_back: DrawNode
var _load: DrawNode
var _anim: AnimationPlayer


func _init(figure_look: Look = Look.CUTTER) -> void:
	look = figure_look


func _ready() -> void:
	_build_rig()
	_build_animations()
	play(&"walk" if look == Look.CARRIER else &"work")


func play(anim: StringName, speed: float = 1.0) -> void:
	if _anim and _anim.current_animation != anim:
		_anim.play(anim, -1, speed)


## Offsets the animation phase so a group of helpers does not move in lockstep.
func desync(fraction: float) -> void:
	if _anim and _anim.current_animation != "":
		_anim.seek(fmod(fraction, 1.0) * _anim.current_animation_length, true)


func face(direction: float) -> void:
	_rig.scale.x = signf(direction) if direction != 0.0 else 1.0


func _build_rig() -> void:
	var o: Dictionary = OUTFITS[look]
	add_child(DrawNode.new(func(ci): ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(2, 2), 30, 7), Palette.SHADOW)))
	_rig = Node2D.new()
	add_child(_rig)
	_leg_back = _part(Vector2(-6, -44), func(ci): _paint_leg(ci, o.pants.darkened(0.25)))
	_arm_back = _part(Vector2(-8, -92), func(ci): _paint_arm(ci, o.shirt.darkened(0.3)))
	_leg_front = _part(Vector2(6, -44), func(ci): _paint_leg(ci, o.pants))
	_torso = _part(Vector2(0, -46), func(ci): _paint_torso(ci, o))
	_load = DrawNode.new(_paint_load)
	_load.position = Vector2(4, -104)
	_load.visible = carrying
	_rig.add_child(_load)
	_arm_front = _part(Vector2(10, -92), func(ci): _paint_arm(ci, o.shirt, true))


func _part(pos: Vector2, painter: Callable) -> DrawNode:
	var n := DrawNode.new(painter)
	n.position = pos
	_rig.add_child(n)
	return n


func _paint_leg(ci: CanvasItem, color: Color) -> void:
	DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2.ZERO, Vector2(0, 36), 8), color, Palette.OUTLINE, 3.0)
	DrawUtils.outlined_polygon(ci, DrawUtils.rounded_rect_points(Rect2(-8, 34, 20, 10), 4), Palette.BOOTS, Palette.OUTLINE, 3.0)


func _paint_torso(ci: CanvasItem, o: Dictionary) -> void:
	var body := DrawUtils.rounded_rect_points(Rect2(-16, -52, 32, 54), 12)
	DrawUtils.outlined_polygon(ci, body, o.shirt, Palette.OUTLINE, 3.5)
	ci.draw_line(Vector2(-15, -4), Vector2(15, -4), Palette.BOOTS, 4.0)
	# Head with role-specific hat.
	DrawUtils.outlined_circle(ci, Vector2(2, -68), 15, Palette.SKIN, Palette.OUTLINE, 3.0)
	ci.draw_circle(Vector2(9, -70), 2.4, Palette.OUTLINE)
	DrawUtils.outlined_circle(ci, Vector2(14, -64), 3.6, Palette.SKIN_SHADE, Palette.OUTLINE, 2.0)
	match look:
		Look.CUTTER:
			var helmet := PackedVector2Array()
			for i in 11:
				var a := PI + PI * i / 10.0
				helmet.append(Vector2(2, -74) + Vector2(cos(a) * 17, sin(a) * 15))
			DrawUtils.outlined_polygon(ci, helmet, o.hat, Palette.OUTLINE, 3.0)
			DrawUtils.outlined_polygon(ci, DrawUtils.rounded_rect_points(Rect2(-17, -77, 40, 6), 3), o.hat.darkened(0.15), Palette.OUTLINE, 2.5)
		Look.FORESTER:
			DrawUtils.outlined_polygon(ci, DrawUtils.rounded_rect_points(Rect2(-20, -78, 44, 6), 3), o.hat, Palette.OUTLINE, 2.5)
			DrawUtils.outlined_polygon(ci, DrawUtils.rounded_rect_points(Rect2(-10, -94, 24, 18), 6), o.hat, Palette.OUTLINE, 2.5)
			ci.draw_line(Vector2(-9, -80), Vector2(13, -80), Palette.UI_GREEN, 3.0)
		Look.CARRIER:
			var cap := PackedVector2Array([Vector2(-13, -74), Vector2(-10, -86), Vector2(6, -90), Vector2(16, -80), Vector2(26, -76), Vector2(16, -73)])
			DrawUtils.outlined_polygon(ci, cap, o.hat, Palette.OUTLINE, 3.0)


func _paint_arm(ci: CanvasItem, color: Color, front: bool = false) -> void:
	DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2.ZERO, Vector2(0, 26), 7), color, Palette.OUTLINE, 3.0)
	DrawUtils.outlined_circle(ci, Vector2(0, 31), 6.5, Palette.SKIN, Palette.OUTLINE, 2.5)
	if not front:
		return
	match look:
		Look.CUTTER:
			DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2(0, 31), Vector2(0, 74), 3.5), Palette.WOOD_MID, Palette.OUTLINE, 2.5)
			var head := PackedVector2Array([Vector2(-3, 62), Vector2(16, 58), Vector2(20, 76), Vector2(-3, 72)])
			DrawUtils.outlined_polygon(ci, head, Palette.ROCK, Palette.OUTLINE, 3.0)
		Look.FORESTER:
			DrawUtils.outlined_polygon(ci, DrawUtils.capsule(Vector2(0, 20), Vector2(0, 70), 3.5), Palette.WOOD_MID, Palette.OUTLINE, 2.5)
			var blade := PackedVector2Array([Vector2(-9, 68), Vector2(9, 68), Vector2(7, 86), Vector2(0, 92), Vector2(-7, 86)])
			DrawUtils.outlined_polygon(ci, blade, Palette.ROCK.lightened(0.1), Palette.OUTLINE, 3.0)


func _paint_load(ci: CanvasItem) -> void:
	var log := DrawUtils.rounded_rect_points(Rect2(-34, -10, 62, 20), 9)
	DrawUtils.outlined_polygon(ci, log, Palette.WOOD_DARK, Palette.OUTLINE, 3.0)
	ci.draw_line(Vector2(-26, -2), Vector2(14, -2), Palette.WOOD_MID, 2.0)
	DrawUtils.log_end(ci, Vector2(28, 0), 10, 2.5)


func _build_animations() -> void:
	_anim = AnimationPlayer.new()
	add_child(_anim)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"walk", _walk_anim())
	lib.add_animation(&"work", _work_anim())
	_anim.add_animation_library(&"", lib)


func _track(anim: Animation, node: Node, prop: String, keys: Array) -> void:
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, NodePath("%s:%s" % [get_path_to(node), prop]))
	anim.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
	for k in keys:
		anim.track_insert_key(t, k[0], k[1])


func _walk_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.6
	a.loop_mode = Animation.LOOP_LINEAR
	_track(a, _leg_front, "rotation", [[0.0, 0.45], [0.3, -0.45], [0.6, 0.45]])
	_track(a, _leg_back, "rotation", [[0.0, -0.45], [0.3, 0.45], [0.6, -0.45]])
	var arm_swing := 0.15 if carrying or look == Look.CARRIER else 0.5
	_track(a, _arm_front, "rotation", [[0.0, -arm_swing - (2.6 if look == Look.CARRIER else 0.0)], [0.3, arm_swing - (2.6 if look == Look.CARRIER else 0.0)], [0.6, -arm_swing - (2.6 if look == Look.CARRIER else 0.0)]])
	_track(a, _arm_back, "rotation", [[0.0, 0.5], [0.3, -0.5], [0.6, 0.5]])
	_track(a, _rig, "position", [[0.0, Vector2.ZERO], [0.15, Vector2(0, -4)], [0.3, Vector2.ZERO], [0.45, Vector2(0, -4)], [0.6, Vector2.ZERO]])
	return a


func _work_anim() -> Animation:
	var a := Animation.new()
	if look == Look.FORESTER:
		# Digging: push the spade down, lever it back.
		a.length = 1.4
		a.loop_mode = Animation.LOOP_LINEAR
		_track(a, _arm_front, "rotation", [[0.0, -0.9], [0.5, -0.2], [0.8, -1.2], [1.4, -0.9]])
		_track(a, _arm_back, "rotation", [[0.0, -0.6], [0.5, -0.1], [0.8, -0.9], [1.4, -0.6]])
		_track(a, _torso, "rotation", [[0.0, 0.05], [0.5, 0.22], [0.8, -0.05], [1.4, 0.05]])
		_track(a, _rig, "position", [[0.0, Vector2.ZERO], [0.5, Vector2(0, 5)], [0.8, Vector2(0, -2)], [1.4, Vector2.ZERO]])
		return a
	# Chopping: wind up over the head, strike forward.
	a.length = 1.1
	a.loop_mode = Animation.LOOP_LINEAR
	_track(a, _arm_front, "rotation", [[0.0, -2.6], [0.55, -2.9], [0.75, -0.3], [0.85, -0.2], [1.1, -2.6]])
	_track(a, _arm_back, "rotation", [[0.0, -2.2], [0.55, -2.5], [0.75, -0.6], [1.1, -2.2]])
	_track(a, _torso, "rotation", [[0.0, -0.1], [0.55, -0.16], [0.75, 0.14], [1.1, -0.1]])
	return a

class_name TreeView
extends Node2D
## Presentation of one TreeSlot: stump, swaying body, hit reactions,
## the felling animation and regrowth. Driven purely by forest signals.

signal fall_landed(view: TreeView, crown_world_pos: Vector2)
signal fall_finished(view: TreeView)

const CUT_H := 22.0
const SWAY_SHADER := preload("res://shaders/wind_sway.gdshader")

var slot: TreeSlot
var species: TreeSpecies
var fall_direction := 1.0

var _body: DrawNode
var _stump: DrawNode
var _shadow: DrawNode
var _hit_tween: Tween
var _falling := false
static var _sway_material: ShaderMaterial


func setup(tree_slot: TreeSlot, tree_species: TreeSpecies) -> void:
	slot = tree_slot
	species = tree_species
	if _sway_material == null:
		_sway_material = ShaderMaterial.new()
		_sway_material.shader = SWAY_SHADER
	_shadow = DrawNode.new(_paint_shadow)
	add_child(_shadow)
	_stump = DrawNode.new(func(ci): TreeArt.paint_stump(ci, species, not slot.is_standing() or _falling))
	_stump.position = Vector2(0, -CUT_H)
	add_child(_stump)
	_body = DrawNode.new(func(ci): TreeArt.paint(ci, species, slot.visual_seed))
	_body.position = Vector2(0, -CUT_H)
	_body.material = _sway_material
	add_child(_body)
	_sync_static()


## Rectangle (local) used for click / tap detection.
func hit_rect() -> Rect2:
	var w := maxf(species.crown_width * 0.7, 90.0)
	return Rect2(-w * 0.5, -species.height * 1.02, w, species.height * 1.02 + 10.0)


func crown_global_position() -> Vector2:
	return _body.to_global(TreeArt.crown_center(species))


func trunk_hit_global_position() -> Vector2:
	return to_global(Vector2(-species.trunk_width * 0.45 * fall_direction, -68.0))


func is_choppable() -> bool:
	return slot.is_standing() and not _falling


func play_hit(damage: float) -> void:
	if _hit_tween:
		_hit_tween.kill()
	_body.rotation = 0.0
	_hit_tween = create_tween()
	var amp := clampf(0.035 + damage * 0.006, 0.035, 0.08) * fall_direction
	_hit_tween.tween_property(_body, "rotation", amp, 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(_body, "rotation", -amp * 0.6, 0.09).set_trans(Tween.TRANS_SINE)
	_hit_tween.tween_property(_body, "rotation", amp * 0.25, 0.08).set_trans(Tween.TRANS_SINE)
	_hit_tween.tween_property(_body, "rotation", 0.0, 0.1).set_trans(Tween.TRANS_SINE)
	# A quick squash gives the hit some weight.
	var sq := create_tween()
	sq.tween_property(_body, "scale", Vector2(1.04, 0.97), 0.05)
	sq.tween_property(_body, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func play_fall() -> void:
	if _hit_tween:
		_hit_tween.kill()
	_falling = true
	_stump.queue_redraw()
	_body.material = null  # no wind while falling
	var tw := create_tween()
	# A short creak backwards, then gravity takes over (ease-in).
	tw.tween_property(_body, "rotation", -0.05 * fall_direction, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_body, "rotation", 1.52 * fall_direction, 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): fall_landed.emit(self, crown_global_position()))
	tw.tween_property(_body, "rotation", 1.4 * fall_direction, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body, "rotation", 1.52 * fall_direction, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_property(_body, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_on_fall_done)


func _on_fall_done() -> void:
	_falling = false
	_body.visible = false
	_body.rotation = 0.0
	_body.modulate.a = 1.0
	_body.material = _sway_material
	_stump.queue_redraw()
	fall_finished.emit(self)
	# If the slot already regrew during the animation (fast-forward), show it.
	if slot.is_standing():
		play_regrow()
	elif slot.regrow_progress() >= ForestSystem.SPROUT_THRESHOLD:
		play_sprout()


func play_sprout() -> void:
	if _falling:
		return
	_body.queue_redraw()
	_body.visible = true
	_body.scale = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector2.ONE * 0.28, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_regrow(new_species: TreeSpecies = null) -> void:
	if new_species:
		species = new_species
	if _falling:
		return
	_body.queue_redraw()
	_stump.queue_redraw()
	_shadow.queue_redraw()
	_body.visible = true
	if _body.scale.x < 0.05:
		_body.scale = Vector2.ONE * 0.1
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(_stump.queue_redraw)


func _sync_static() -> void:
	if slot.is_standing():
		_body.visible = true
		_body.scale = Vector2.ONE
	elif slot.regrow_progress() >= ForestSystem.SPROUT_THRESHOLD:
		_body.visible = true
		_body.scale = Vector2.ONE * 0.28
	else:
		_body.visible = false
	_stump.queue_redraw()


func _paint_shadow(ci: CanvasItem) -> void:
	var w := species.crown_width * 0.55
	ci.draw_colored_polygon(DrawUtils.ellipse_points(Vector2(8, 4), w, w * 0.16, 28), Palette.SHADOW)

class_name CounterLabel
extends Label
## Label that counts smoothly toward its target value and pops on gain.

var _shown := 0.0
var _target := 0.0
var _tween: Tween


func set_value(v: float, animate: bool = true) -> void:
	var gained := v > _target + 0.001
	_target = v
	if not animate or not is_inside_tree():
		_shown = v
		text = EconomyMath.format_number(v)
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_apply, _shown, v, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if gained:
		pivot_offset = size * 0.5
		var pop := create_tween()
		pop.tween_property(self, "scale", Vector2.ONE * 1.18, 0.08)
		pop.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply(v: float) -> void:
	_shown = v
	text = EconomyMath.format_number(v)

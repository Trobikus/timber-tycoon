class_name DrawNode
extends Node2D
## A Node2D whose drawing is delegated to a Callable(canvas_item).
## Lets rigs and composite views build many independently animated parts
## without one script per part.

var painter: Callable


func _init(paint: Callable = Callable()) -> void:
	painter = paint


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)

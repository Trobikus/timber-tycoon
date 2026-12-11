class_name ToolDefinition
extends Resource
## One tier of the axe progression.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var tier: int = 0
@export var damage: float = 1.0
@export var price: float = 0.0
@export var required_level: int = 1
@export_group("Art")
@export var head_color: Color = Color(0.7, 0.72, 0.74)
@export var edge_color: Color = Color(0.92, 0.94, 0.96)
@export var handle_color: Color = Color(0.62, 0.42, 0.24)

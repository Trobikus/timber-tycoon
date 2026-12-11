class_name TreeSpecies
extends Resource
## Data definition of a tree species. Gameplay values and procedural art
## parameters live together so a new species is a single .tres file.

enum Shape { ROUND, CONIFER, SLENDER }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("Gameplay")
@export var max_hp: float = 3.0
@export var wood_yield: float = 2.0
@export var xp_yield: float = 2.0
@export var regrow_seconds: float = 12.0
## Relative chance of appearing in a forest slot.
@export var spawn_weight: float = 1.0
## Player level needed before this species appears.
@export var unlock_level: int = 1

@export_group("Art")
@export var shape: Shape = Shape.ROUND
@export var height: float = 300.0
@export var crown_width: float = 200.0
@export var trunk_width: float = 34.0
@export var trunk_color: Color = Color(0.45, 0.29, 0.17)
@export var trunk_detail_color: Color = Color(0.32, 0.2, 0.12)
@export var foliage_dark: Color = Color(0.16, 0.42, 0.25)
@export var foliage_mid: Color = Color(0.24, 0.58, 0.31)
@export var foliage_light: Color = Color(0.48, 0.76, 0.38)

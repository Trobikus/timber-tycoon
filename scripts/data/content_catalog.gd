class_name ContentCatalog
extends Resource
## Explicit list of all data resources. Explicit references are export-safe
## (no DirAccess scanning of remapped files) and catch missing files at load time.

@export var species: Array[TreeSpecies] = []
@export var tools: Array[ToolDefinition] = []


func get_species(id: StringName) -> TreeSpecies:
	for s in species:
		if s.id == id:
			return s
	return null


func get_tool_by_tier(tier: int) -> ToolDefinition:
	for t in tools:
		if t.tier == tier:
			return t
	return null


func max_tool_tier() -> int:
	var best := 0
	for t in tools:
		best = maxi(best, t.tier)
	return best

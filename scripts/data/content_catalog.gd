class_name ContentCatalog
extends Resource
## Explicit list of all data resources. Explicit references are export-safe
## (no DirAccess scanning of remapped files) and catch missing files at load time.

@export var species: Array[TreeSpecies] = []
@export var tools: Array[ToolDefinition] = []
@export var upgrades: Array[UpgradeDefinition] = []
@export var workers: Array[WorkerDefinition] = []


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


func get_upgrade(id: StringName) -> UpgradeDefinition:
	for u in upgrades:
		if u.id == id:
			return u
	return null


func get_worker(id: StringName) -> WorkerDefinition:
	for w in workers:
		if w.id == id:
			return w
	return null


func max_tool_tier() -> int:
	var best := 0
	for t in tools:
		best = maxi(best, t.tier)
	return best

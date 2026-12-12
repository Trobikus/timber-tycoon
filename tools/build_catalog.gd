extends SceneTree
## Regenerates res://resources/catalog.tres from the content folders.
## Run: godot --headless --path . -s res://tools/build_catalog.gd

func _init() -> void:
	var catalog := ContentCatalog.new()
	for file in _list("res://resources/trees"):
		catalog.species.append(load(file) as TreeSpecies)
	for file in _list("res://resources/tools"):
		catalog.tools.append(load(file) as ToolDefinition)
	catalog.tools.sort_custom(func(a, b): return a.tier < b.tier)
	for file in _list("res://resources/upgrades"):
		catalog.upgrades.append(load(file) as UpgradeDefinition)
	catalog.upgrades.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	for file in _list("res://resources/workers"):
		catalog.workers.append(load(file) as WorkerDefinition)
	catalog.workers.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	var err := ResourceSaver.save(catalog, "res://resources/catalog.tres")
	print("catalog: %d species, %d tools, %d upgrades, %d workers -> %s" % [catalog.species.size(), catalog.tools.size(), catalog.upgrades.size(), catalog.workers.size(), error_string(err)])
	quit(0 if err == OK else 1)


func _list(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".tres"):
			out.append(dir_path.path_join(f))
	out.sort()
	return out

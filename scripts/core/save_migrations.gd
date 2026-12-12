class_name SaveMigrations
extends RefCounted
## Upgrades older save dictionaries step by step to the current version.
## Add one `_vN_to_vN+1` function per format change; never edit old ones.

const CURRENT := 2


static func migrate(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	var version := int(out.get("version", 1))
	if version < 1:
		version = 1
	if version == 1:
		out = _v1_to_v2(out)
		version = 2
	# Saves from a newer game version are loaded best-effort (unknown keys are ignored).
	out["version"] = version
	return out


## v2 (Phase 3): adds the upgrade system. Existing players start with level 0
## in every upgrade; nothing else changes.
static func _v1_to_v2(data: Dictionary) -> Dictionary:
	if typeof(data.get("upgrades")) != TYPE_DICTIONARY:
		data["upgrades"] = {}
	data["version"] = 2
	return data

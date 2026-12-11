class_name SaveMigrations
extends RefCounted
## Upgrades older save dictionaries step by step to the current version.
## Add one `_v<N>_to_v<N+1>` function per format change; never edit old ones.


static func migrate(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", 1))
	# Example for future versions:
	# if version == 1:
	# 	data = _v1_to_v2(data)
	# 	version = 2
	data["version"] = version
	return data

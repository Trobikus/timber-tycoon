class_name SaveService
extends RefCounted
## Robust JSON persistence.
##
## * Atomic writes: data goes to a temp file first, then replaces the save.
## * One rolling backup: the previous good save is kept as `.bak`.
## * Integrity check: a hash of the payload detects truncated/corrupted files;
##   a broken primary save falls back to the backup automatically.

const FORMAT := "timber-tycoon-save"

var path: String


func _init(save_path: String = "user://savegame.json") -> void:
	path = save_path


func backup_path() -> String:
	return path + ".bak"


func save(data: Dictionary) -> Error:
	var payload := JSON.stringify(data)
	var envelope := {"format": FORMAT, "hash": payload.sha256_text(), "payload": payload}
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(envelope))
	file.close()
	if FileAccess.file_exists(path):
		# Keep the previous save only if it is itself valid.
		if not _read_file(path).is_empty():
			DirAccess.copy_absolute(_abs(path), _abs(backup_path()))
	var err := DirAccess.rename_absolute(_abs(tmp), _abs(path))
	return err


## Returns the stored dictionary, the backup if the primary is corrupt,
## or an empty dictionary when nothing valid exists.
func load_data() -> Dictionary:
	var data := _read_file(path)
	if data.is_empty():
		data = _read_file(backup_path())
	return data


func has_save() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(backup_path())


func delete_all() -> void:
	for p in [path, backup_path(), path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))


func _read_file(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var text := FileAccess.get_file_as_string(p)
	var envelope: Variant = _parse_quiet(text)
	if typeof(envelope) != TYPE_DICTIONARY:
		return {}
	if envelope.get("format", "") != FORMAT:
		return {}
	var payload: String = str(envelope.get("payload", ""))
	if payload.sha256_text() != envelope.get("hash", ""):
		return {}
	var data: Variant = _parse_quiet(payload)
	return data if typeof(data) == TYPE_DICTIONARY else {}


## Parses JSON without logging engine errors for expected corruption cases.
static func _parse_quiet(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)

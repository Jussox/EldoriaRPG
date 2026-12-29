extends RefCounted

const PATH := "user://eldoria_save.json"

static func save(data: Dictionary) -> void:
	var tmp_path := PATH + ".tmp"
	var bak_path := PATH + ".bak"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(PATH):
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_path)
		DirAccess.copy_absolute(PATH, bak_path)
		DirAccess.remove_absolute(PATH)
	DirAccess.rename_absolute(tmp_path, PATH)

static func load_data() -> Dictionary:
	var data := _read_file(PATH)
	if not data.is_empty():
		return data
	var bak_data := _read_file(PATH + ".bak")
	if not bak_data.is_empty():
		return bak_data
	return {}

static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var content := FileAccess.get_file_as_string(path)
	if content.is_empty():
		return {}
	var json := JSON.new()
	var error := json.parse(content)
	if error == OK and json.data is Dictionary:
		return json.data
	return {}


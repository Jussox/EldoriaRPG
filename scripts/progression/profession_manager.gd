extends Node
# Gestión de las 6 profesiones, experiencia, recetas, estaciones y especializaciones (PENDIENTE).

signal changed

const DATA_PATH := "res://scripts/data/professions.json"

var definitions: Array = []
var defs_by_id: Dictionary = {}
var learned: Dictionary = {}  # prof_id -> {"level": int, "exp": int}
var active_profession: String = "herrero"

func _ready() -> void:
	_load_definitions()

func _load_definitions() -> void:
	definitions.clear()
	defs_by_id.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró el archivo de profesiones: %s" % DATA_PATH)
		return
	var content := FileAccess.get_file_as_string(DATA_PATH)
	var json := JSON.new()
	if json.parse(content) != OK or not (json.data is Dictionary):
		push_error("Error al leer JSON de profesiones: %s" % DATA_PATH)
		return
	for raw in json.data.get("professions", []):
		if raw is Dictionary:
			var d: Dictionary = raw
			var pid := str(d.get("id", ""))
			if not pid.is_empty():
				definitions.append(d)
				defs_by_id[pid] = d

func get_def(prof_id: String) -> Dictionary:
	return defs_by_id.get(prof_id, {})

func is_learned(prof_id: String) -> bool:
	return learned.has(prof_id)

func get_level(prof_id: String) -> int:
	if not learned.has(prof_id):
		return 0
	return int(learned[prof_id].get("level", 1))

func get_exp(prof_id: String) -> int:
	if not learned.has(prof_id):
		return 0
	return int(learned[prof_id].get("exp", 0))

func next_level_exp(lvl: int) -> int:
	return maxi(1, lvl) * 40

func set_active(prof_id: String) -> void:
	if defs_by_id.has(prof_id):
		active_profession = prof_id
		changed.emit()

func learn(prof_id: String, inventory: Node = null) -> bool:
	if not defs_by_id.has(prof_id):
		return false
	if not learned.has(prof_id):
		learned[prof_id] = {"level": 1, "exp": 0}
	active_profession = prof_id
	var tool_id := str(defs_by_id[prof_id].get("tool", ""))
	if not tool_id.is_empty() and inventory != null and inventory.ITEMS.has(tool_id):
		if inventory.count(tool_id) == 0:
			inventory.add(tool_id, 1)
	changed.emit()
	return true

func add_exp(prof_id: String, amount: int) -> bool:
	if not learned.has(prof_id) or amount <= 0:
		return false
	var entry: Dictionary = learned[prof_id]
	var lvl := int(entry.get("level", 1))
	var xp := int(entry.get("exp", 0)) + amount
	var leveled := false
	while xp >= next_level_exp(lvl):
		xp -= next_level_exp(lvl)
		lvl += 1
		leveled = true
	entry["level"] = lvl
	entry["exp"] = xp
	changed.emit()
	return leveled

func professions_for_npc(npc_id: String) -> Array:
	var result: Array = []
	for d in definitions:
		if str(d.get("npc_id", "")) == npc_id:
			result.append(d)
	return result

func station_near(pos: Vector2, max_dist: float = 60.0) -> Dictionary:
	for d in definitions:
		var st: Dictionary = d.get("station", {})
		if st.is_empty() or bool(st.get("inside", false)) or not st.has("x"):
			continue
		var st_pos := Vector2(float(st.get("x", 0.0)), float(st.get("y", 0.0)))
		if pos.distance_to(st_pos) <= max_dist:
			return d
	return {}

func craft(prof_id: String, recipe: Dictionary, inventory: Node) -> Dictionary:
	if inventory == null:
		return {"ok": false, "reason": "Sin inventario."}
	if not is_learned(prof_id):
		return {"ok": false, "reason": "Aún no aprendiste esta profesión."}
	var req_lvl := int(recipe.get("level", 1))
	if get_level(prof_id) < req_lvl:
		return {"ok": false, "reason": "Requiere nivel %d de profesión." % req_lvl}
	var result_id := str(recipe.get("result", ""))
	var result_q := int(recipe.get("q", 1))
	if not inventory.can_receive(result_id, result_q):
		return {"ok": false, "reason": "Inventario lleno: no se consumieron materiales."}
	for mat in recipe.get("materials", []):
		if mat is Dictionary:
			var mid := str(mat.get("id", ""))
			var mq := int(mat.get("q", 1))
			if inventory.count(mid) < mq:
				return {"ok": false, "reason": "Faltan materiales."}
	for mat in recipe.get("materials", []):
		if mat is Dictionary:
			var mid := str(mat.get("id", ""))
			var mq := int(mat.get("q", 1))
			for _i in mq:
				inventory.consume(mid)
	inventory.add(result_id, result_q)
	var leveled := add_exp(prof_id, int(recipe.get("exp", 10)))
	return {"ok": true, "leveled": leveled, "result": result_id, "q": result_q}

func to_data() -> Dictionary:
	return {
		"learned": learned,
		"active": active_profession,
	}

func from_data(data: Dictionary) -> void:
	if defs_by_id.is_empty():
		_load_definitions()
	learned.clear()
	active_profession = "herrero"
	var pdata = data.get("professions", {})
	if pdata is Dictionary and not pdata.is_empty():
		var l_dict = pdata.get("learned", {})
		if l_dict is Dictionary:
			for k in l_dict.keys():
				if defs_by_id.has(str(k)) and l_dict[k] is Dictionary:
					learned[str(k)] = {
						"level": int(l_dict[k].get("level", 1)),
						"exp": int(l_dict[k].get("exp", 0)),
					}
		var act := str(pdata.get("active", "herrero"))
		if defs_by_id.has(act):
			active_profession = act
	changed.emit()

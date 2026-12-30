extends Node
# Gestión de mascotas: especies desde pets.json, captura, huevos, niveles y 1 activa.

signal changed

const DATA_PATH := "res://scripts/data/pets.json"
const PET_ACTOR_SCRIPT = preload("res://scripts/pets/pet_actor.gd")

var species_defs: Dictionary = {}
var owned: Array = []  # [{uid, species, level, exp, source}]
var active_uid: int = -1
var _next_uid: int = 1

var _active_actor: Node2D
var _world_parent: Node2D
var _player: Node2D
var _combat_manager: Node

func _ready() -> void:
	_load_definitions()

func _load_definitions() -> void:
	species_defs.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró el archivo de mascotas: %s" % DATA_PATH)
		return
	var content := FileAccess.get_file_as_string(DATA_PATH)
	var json := JSON.new()
	if json.parse(content) != OK or not (json.data is Dictionary):
		push_error("Error al leer JSON de mascotas: %s" % DATA_PATH)
		return
	var sp = json.data.get("species", {})
	if sp is Dictionary:
		species_defs = sp

func setup(world_parent: Node2D, player: Node2D, combat_manager: Node) -> void:
	_world_parent = world_parent
	_player = player
	_combat_manager = combat_manager
	_sync_actor()

func get_species(species_id: String) -> Dictionary:
	return species_defs.get(species_id, {})

func get_pet(uid: int) -> Dictionary:
	for p in owned:
		if int(p.get("uid", -1)) == uid:
			return p
	return {}

func get_active_pet() -> Dictionary:
	return get_pet(active_uid)

func next_level_exp(lvl: int) -> int:
	return maxi(1, lvl) * 30

func add_pet(species_id: String, source: String = "captura") -> Dictionary:
	if not species_defs.has(species_id):
		return {}
	var pet := {
		"uid": _next_uid,
		"species": species_id,
		"level": 1,
		"exp": 0,
		"source": source,
	}
	_next_uid += 1
	owned.append(pet)
	if active_uid == -1:
		active_uid = int(pet["uid"])
	_sync_actor()
	changed.emit()
	return pet

func set_active(uid: int) -> void:
	if uid != -1 and get_pet(uid).is_empty():
		return
	active_uid = uid
	_sync_actor()
	changed.emit()

func grant_from_event(species_id: String, event_name: String = "evento") -> Dictionary:
	return add_pet(species_id, "evento:" + event_name)

func hatch_egg(item_id: String, inventory: Node) -> Dictionary:
	if inventory == null or not inventory.ITEMS.has(item_id):
		return {"ok": false, "reason": "Huevo no válido."}
	var species_id := str(inventory.ITEMS[item_id].get("egg_species", ""))
	if species_id.is_empty() or not species_defs.has(species_id):
		return {"ok": false, "reason": "Este objeto no es un huevo de mascota."}
	if not inventory.consume(item_id):
		return {"ok": false, "reason": "No tienes ese huevo."}
	var pet := add_pet(species_id, "huevo")
	return {"ok": true, "pet": pet, "name": str(species_defs[species_id].get("name", species_id))}

func try_capture(enemy: Node) -> Dictionary:
	if not is_instance_valid(enemy) or not enemy.has_method("can_capture"):
		return {"ok": false, "reason": "No hay objetivo capturable."}
	if bool(enemy.get("is_boss")):
		return {"ok": false, "reason": "No puedes capturar a un jefe."}
	if not enemy.can_capture():
		return {"ok": false, "reason": "Debilita más a la criatura para capturarla."}
	var sp_id := str(enemy.get("pet_species"))
	if not species_defs.has(sp_id):
		return {"ok": false, "reason": "Esta criatura no puede ser mascota."}
	var rate := float(species_defs[sp_id].get("capture_rate", 0.5))
	if randf() <= rate:
		var pet := add_pet(sp_id, "captura")
		if enemy.has_method("remove_from_group"):
			enemy.remove_from_group("enemies")
		enemy.queue_free()
		return {"ok": true, "pet": pet, "name": str(species_defs[sp_id].get("name", sp_id))}
	enemy.provoked = true
	return {"ok": false, "reason": "¡La captura falló! Inténtalo de nuevo."}

func grant_active_exp(amount: int) -> bool:
	if active_uid == -1 or amount <= 0:
		return false
	var pet := get_pet(active_uid)
	if pet.is_empty():
		return false
	var lvl := int(pet.get("level", 1))
	var xp := int(pet.get("exp", 0)) + amount
	var leveled := false
	while xp >= next_level_exp(lvl):
		xp -= next_level_exp(lvl)
		lvl += 1
		leveled = true
	pet["level"] = lvl
	pet["exp"] = xp
	if leveled:
		_sync_actor()
	changed.emit()
	return leveled

func on_zone_changed() -> void:
	if is_instance_valid(_active_actor) and is_instance_valid(_player):
		_active_actor.position = _player.position + Vector2(-34, 16)

func _sync_actor() -> void:
	if is_instance_valid(_active_actor):
		_active_actor.queue_free()
		_active_actor = null
	if active_uid == -1 or _world_parent == null or not is_instance_valid(_player):
		return
	var pet := get_pet(active_uid)
	if pet.is_empty():
		active_uid = -1
		return
	var sp := get_species(str(pet.get("species", "")))
	if sp.is_empty():
		return
	_active_actor = PET_ACTOR_SCRIPT.new()
	_world_parent.add_child(_active_actor)
	_active_actor.configure(pet, sp, _player, _combat_manager)

func to_data() -> Dictionary:
	return {
		"owned": owned,
		"active_uid": active_uid,
		"next_uid": _next_uid,
	}

func from_data(data: Dictionary) -> void:
	if species_defs.is_empty():
		_load_definitions()
	owned.clear()
	active_uid = -1
	_next_uid = 1
	var pblock = data.get("pets", {})
	if pblock is Dictionary and not pblock.is_empty():
		for raw in pblock.get("owned", []):
			if raw is Dictionary and species_defs.has(str(raw.get("species", ""))):
				var p := {
					"uid": int(raw.get("uid", _next_uid)),
					"species": str(raw.get("species", "")),
					"level": maxi(1, int(raw.get("level", 1))),
					"exp": maxi(0, int(raw.get("exp", 0))),
					"source": str(raw.get("source", "captura")),
				}
				owned.append(p)
				_next_uid = maxi(_next_uid, int(p["uid"]) + 1)
		_next_uid = maxi(_next_uid, int(pblock.get("next_uid", _next_uid)))
		var act_uid := int(pblock.get("active_uid", -1))
		if not get_pet(act_uid).is_empty():
			active_uid = act_uid
	_sync_actor()
	changed.emit()

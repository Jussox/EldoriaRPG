extends Node
# Interacciones con NPC, misiones desde datos, pistas del bosque, hierbas y diálogos con opciones.

signal message_requested(message: String, portrait: Texture2D, choices: Array)
signal message_hidden
signal save_requested
signal clues_changed
signal quest_rewarded(exp_reward: int, gold_reward: int)
signal pet_rewarded(species_id: String)
signal sleep_requested
signal class_master_requested
signal station_requested(prof_id: String)

const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const CLASSES_DATA = preload("res://scripts/data/classes.gd")
const HERB_SPOTS: Array[Vector2] = [Vector2(240, 540), Vector2(1405, 190), Vector2(508, 530)]
const ORE_SPOTS_TOWN: Array[Vector2] = [Vector2(150, 440)]
const ORE_SPOTS_FOREST: Array[Vector2] = [Vector2(360, 620), Vector2(1480, 440)]
const HERB_RESPAWN_SECONDS := 60.0
const ORE_RESPAWN_SECONDS := 60.0

var clue_positions: Array[Vector2] = [Vector2(520, 270), Vector2(1080, 710), Vector2(1430, 260)]
var clue_found: Array[bool] = [false, false, false]
var herb_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var ore_cooldowns_town: Array[float] = [0.0]
var ore_cooldowns_forest: Array[float] = [0.0, 0.0]
var message_timer: float = 0.0
var inventory: Node
var progression: Node
var profession_manager: Node
var day_night: Node
var interior_manager: Node2D

var _player: CharacterBody2D
var _npc_manager: Node
var _zone_manager: Node2D
var _quest_manager: Node

func setup(player: CharacterBody2D, npc_manager: Node, zone_manager: Node2D, quest_manager: Node) -> void:
	_player = player
	_npc_manager = npc_manager
	_zone_manager = zone_manager
	_quest_manager = quest_manager

func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_hidden.emit()
			if _npc_manager != null:
				_npc_manager.reset_facing()
	for i in range(herb_cooldowns.size()):
		if herb_cooldowns[i] > 0.0:
			herb_cooldowns[i] = maxf(0.0, herb_cooldowns[i] - delta)
	for i in range(ore_cooldowns_town.size()):
		if ore_cooldowns_town[i] > 0.0:
			ore_cooldowns_town[i] = maxf(0.0, ore_cooldowns_town[i] - delta)
	for i in range(ore_cooldowns_forest.size()):
		if ore_cooldowns_forest[i] > 0.0:
			ore_cooldowns_forest[i] = maxf(0.0, ore_cooldowns_forest[i] - delta)

func load_clues(data: Dictionary) -> void:
	var loaded_clues = data.get("clue_found", [])
	if loaded_clues is Array and loaded_clues.size() == clue_found.size():
		for i in range(clue_found.size()):
			clue_found[i] = bool(loaded_clues[i])

func interact() -> void:
	var p: Vector2 = _player.position
	if interior_manager != null and interior_manager.is_inside():
		var door: Dictionary = interior_manager.door_portal_at(p)
		if not door.is_empty():
			if door.has("occupied_message"):
				show_message(str(door.get("occupied_message", "Habitación ocupada.")))
			elif door.has("target"):
				_zone_manager.enter_portal(door)
			return
		if interior_manager.hud_mode() == "pasillo":
			show_message("Acércate a una puerta o baja por la escalera.")
			return
		if interior_manager.near_sleep_spot(p):
			sleep_requested.emit()
			return
		var int_station: String = interior_manager.station_near(p)
		if not int_station.is_empty():
			station_requested.emit(int_station)
			return
		var int_npc: Node2D = _npc_manager.find_nearest(p, 95.0)
		if int_npc != null:
			if int_npc.has_method("face_player"):
				int_npc.face_player(_player.global_position)
			_interact_with_npc(str(int_npc.get("npc_id")), str(int_npc.get("display_name")), str(int_npc.get("dialogue")))
			return
		show_message("No hay nada con lo que interactuar cerca.")
		return
	if _zone_manager.in_forest:
		if _try_investigation_clue(p):
			return
		var f_ore := _nearest_spot(p, ORE_SPOTS_FOREST, 60.0)
		if f_ore != -1:
			_gather_ore(f_ore, ore_cooldowns_forest)
			return
		show_message("No hay nada con lo que interactuar cerca.")
		return
	var st_near: Dictionary = profession_manager.station_near(p, 55.0) if profession_manager != null else {}
	if not st_near.is_empty():
		station_requested.emit(str(st_near.get("id", "")))
		return
	var nearest_npc: Node2D = _npc_manager.find_nearest(p, 80.0)
	if nearest_npc != null:
		if nearest_npc.has_method("face_player"):
			nearest_npc.face_player(_player.global_position)
		var nid := str(nearest_npc.get("npc_id"))
		if nid == "maestro_clases":
			_interact_with_class_master()
		else:
			_interact_with_npc(nid, str(nearest_npc.get("display_name")), str(nearest_npc.get("dialogue")))
	elif _try_investigation_clue(p):
		pass
	elif _nearest_herb_spot(p) != -1:
		_gather_herb(_nearest_herb_spot(p))
	elif _nearest_spot(p, ORE_SPOTS_TOWN, 60.0) != -1:
		_gather_ore(_nearest_spot(p, ORE_SPOTS_TOWN, 60.0), ore_cooldowns_town)
	elif p.distance_to(Vector2(1255, 325)) < 100.0:
		show_message("Tienda general: aquí podrás comprar pociones y provisiones.")
	elif p.distance_to(Vector2(1248, 830)) < 100.0:
		show_message("Alcaldía: el bosque está inquieto. Pronto necesitaremos ayuda.")
	else:
		show_message("No hay nada con lo que interactuar cerca.")

func _gather_herb(herb_index: int) -> void:
	if profession_manager == null or not profession_manager.is_learned("recolector"):
		show_message("Necesitas aprender la profesión Recolector con Elara.")
		return
	if inventory == null or inventory.count("hoz") <= 0:
		show_message("Necesitas una Hoz de recolector para recoger hierbas.")
		return
	if herb_cooldowns[herb_index] > 0.0:
		show_message("Esta hierba aún está creciendo. Vuelve en %d s." % ceili(herb_cooldowns[herb_index]))
		return
	herb_cooldowns[herb_index] = HERB_RESPAWN_SECONDS
	inventory.add("hierba", 1)
	profession_manager.add_exp("recolector", 8)
	save_requested.emit()
	show_message("Hierba silvestre ×1 añadida. Total: %d" % inventory.count("hierba"))

func _gather_ore(ore_index: int, cooldowns: Array[float]) -> void:
	if profession_manager == null or not profession_manager.is_learned("minero"):
		show_message("Necesitas aprender la profesión Minero con el Instructor de oficios.")
		return
	if inventory == null or inventory.count("pico") <= 0:
		show_message("Necesitas un Pico de minero para extraer minerales.")
		return
	if cooldowns[ore_index] > 0.0:
		show_message("Esta veta está agotada. Vuelve en %d s." % ceili(cooldowns[ore_index]))
		return
	cooldowns[ore_index] = ORE_RESPAWN_SECONDS
	inventory.add("mineral_hierro", 1)
	profession_manager.add_exp("minero", 10)
	save_requested.emit()
	show_message("Mineral de hierro ×1 extraído. Total: %d" % inventory.count("mineral_hierro"))

func _nearest_spot(p: Vector2, spots: Array[Vector2], radius: float) -> int:
	for i in range(spots.size()):
		if p.distance_to(spots[i]) < radius:
			return i
	return -1

func get_context() -> Dictionary:
	if _player == null:
		return {"enabled": false, "label": "Interactuar"}
	var p: Vector2 = _player.position
	if interior_manager != null and interior_manager.is_inside():
		if not interior_manager.door_portal_at(p).is_empty():
			return {"enabled": true, "label": "Entrar"}
		if interior_manager.hud_mode() == "pasillo":
			return {"enabled": false, "label": "Entrar"}
		if interior_manager.near_sleep_spot(p):
			return {"enabled": true, "label": "Dormir"}
		if not interior_manager.station_near(p).is_empty():
			return {"enabled": true, "label": "Cocinar"}
		if _npc_manager.find_nearest(p, 95.0) != null:
			return {"enabled": true, "label": "Hablar"}
		return {"enabled": false, "label": "Interactuar"}
	if _zone_manager.in_forest:
		if _quest_manager != null and _quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
			for i in range(clue_positions.size()):
				if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
					return {"enabled": true, "label": "Examinar"}
		if _nearest_spot(p, ORE_SPOTS_FOREST, 60.0) != -1:
			return {"enabled": true, "label": "Picar"}
		return {"enabled": false, "label": "Interactuar"}
	if profession_manager != null and not profession_manager.station_near(p, 55.0).is_empty():
		return {"enabled": true, "label": "Fabricar"}
	if _npc_manager.find_nearest(p, 80.0) != null:
		return {"enabled": true, "label": "Hablar"}
	if _nearest_herb_spot(p) != -1:
		return {"enabled": true, "label": "Recoger"}
	if _nearest_spot(p, ORE_SPOTS_TOWN, 60.0) != -1:
		return {"enabled": true, "label": "Picar"}
	if p.distance_to(Vector2(1255, 325)) < 100.0 or p.distance_to(Vector2(1248, 830)) < 100.0:
		return {"enabled": true, "label": "Examinar"}
	return {"enabled": false, "label": "Interactuar"}

func show_message(message: String, portrait: Texture2D = null, choices: Array = []) -> void:
	if _npc_manager != null:
		_npc_manager.reset_facing()
	message_requested.emit(message, portrait, choices)
	message_timer = 15.0 if not choices.is_empty() else 5.0

func show_npc_message(npc_id: String, npc_name: String, message: String, choices: Array = []) -> void:
	# A generic message closes the previous speaker before opening this dialogue.
	_npc_manager.reset_facing()
	var portrait_path := "res://assets/characters/npcs/%s/portrait_256.png" % npc_id.to_lower()
	var portrait := load(portrait_path) as Texture2D
	show_message("%s: «%s»" % [npc_name, message], portrait, choices)
	# show_message resets any previous speaker, so assign the current one afterwards.
	_npc_manager.focus_speaker(npc_id, _player.global_position)

func _nearest_herb_spot(p: Vector2) -> int:
	for i in range(HERB_SPOTS.size()):
		if p.distance_to(HERB_SPOTS[i]) < 75.0:
			return i
	return -1

func _interact_with_class_master() -> void:
	if progression == null:
		return
	if progression.job != "Aprendiz":
		show_message("Maestro de clases: «Ya elegiste el camino de %s. Tu elección es permanente.»" % progression.job)
		return
	if progression.level() < CLASSES_DATA.CLASS_LEVEL:
		show_message("Maestro de clases: «Vuelve cuando alcances el nivel %d para elegir tu clase.»" % CLASSES_DATA.CLASS_LEVEL)
		return
	class_master_requested.emit()

func _interact_with_npc(npc_id: String, npc_name: String, default_dialogue: String) -> void:
	if _quest_manager == null:
		show_npc_message(npc_id, npc_name, default_dialogue)
		return
	var lvl: int = progression.level() if progression != null else 1
	var day: int = day_night.day_number if day_night != null else 1
	var qinfo: Dictionary = _quest_manager.get_npc_quests(npc_id, lvl, day)

	if not qinfo["ready"].is_empty():
		var qid := str(qinfo["ready"][0])
		var d: Dictionary = _quest_manager.get_def(qid)
		var dlg := str(d.get("dialogues", {}).get("ready", "¡Buen trabajo!"))
		show_npc_message(npc_id, npc_name, dlg, [
			{"label": "Entregar misión", "action": func(): _complete_npc_quest(qid, npc_id, npc_name, day)},
			{"label": "Más tarde", "action": func(): show_npc_message(npc_id, npc_name, "Vuelve cuando quieras entregar la misión.")},
		])
		return

	if not qinfo["available"].is_empty():
		var qid := str(qinfo["available"][0])
		var d: Dictionary = _quest_manager.get_def(qid)
		var dlg := str(d.get("dialogues", {}).get("offer", default_dialogue))
		show_npc_message(npc_id, npc_name, dlg, [
			{"label": "Aceptar misión", "action": func():
				if _quest_manager.accept_quest(qid, lvl, day):
					save_requested.emit()
					show_npc_message(npc_id, npc_name, "Misión aceptada: %s." % str(d.get("title", qid)))},
			{"label": "Ahora no", "action": func(): show_npc_message(npc_id, npc_name, "Cuando estés listo, habla conmigo.")},
		])
		return

	if not qinfo["hidden"].is_empty():
		var qid := str(qinfo["hidden"][0])
		var d: Dictionary = _quest_manager.get_def(qid)
		var dlg := str(d.get("dialogues", {}).get("offer", default_dialogue))
		show_npc_message(npc_id, npc_name, default_dialogue, [
			{"label": "Preguntar por el pasado", "action": func():
				_quest_manager.discover_hidden(qid)
				show_npc_message(npc_id, npc_name, dlg, [
					{"label": "Aceptar misión oculta", "action": func():
						if _quest_manager.accept_quest(qid, lvl, day):
							save_requested.emit()
							show_npc_message(npc_id, npc_name, "Misión aceptada: %s." % str(d.get("title", qid)))},
					{"label": "Quizá luego", "action": func(): show_npc_message(npc_id, npc_name, "Aquí estaré, joven.")},
				])},
			{"label": "Despedirse", "action": func(): show_npc_message(npc_id, npc_name, "Cuídate en el camino.")},
		])
		return

	if not qinfo["active"].is_empty():
		var qid := str(qinfo["active"][0])
		var d: Dictionary = _quest_manager.get_def(qid)
		var dlg := str(d.get("dialogues", {}).get("active", default_dialogue))
		var choices: Array = _profession_choices(npc_id)
		show_npc_message(npc_id, npc_name, dlg, choices)
		return

	var prof_choices := _profession_choices(npc_id)
	if not prof_choices.is_empty():
		var intro := "Puedo enseñarte un oficio si lo deseas." if default_dialogue.is_empty() else default_dialogue
		show_npc_message(npc_id, npc_name, intro, prof_choices)
		return

	show_npc_message(npc_id, npc_name, default_dialogue)

func _profession_choices(npc_id: String) -> Array:
	var choices: Array = []
	if profession_manager == null:
		return choices
	for d in profession_manager.professions_for_npc(npc_id):
		var pid := str(d.get("id", ""))
		var pname := str(d.get("name", pid))
		if not profession_manager.is_learned(pid):
			choices.append({
				"label": "Aprender %s" % pname,
				"action": func():
					if profession_manager.learn(pid, inventory):
						save_requested.emit()
						var tool_id := str(d.get("tool", ""))
						var extra := " (Recibiste tu herramienta)" if not tool_id.is_empty() else ""
						show_message("¡Aprendiste la profesión %s!%s" % [pname, extra])
			})
	return choices

func _complete_npc_quest(qid: String, npc_id: String, npc_name: String, day: int) -> void:
	var rw: Dictionary = _quest_manager.complete_quest(qid, day)
	if rw.is_empty():
		return
	var exp_rw := int(rw.get("exp", 0))
	var gold_rw := int(rw.get("gold", 0))
	quest_rewarded.emit(exp_rw, gold_rw)
	var pet_rw := str(rw.get("pet", ""))
	if not pet_rw.is_empty():
		pet_rewarded.emit(pet_rw)
	var d: Dictionary = _quest_manager.get_def(qid)
	var msg := str(d.get("dialogues", {}).get("complete", "¡Misión completada!"))
	show_npc_message(npc_id, npc_name, "%s (+%d EXP, +%d oro)" % [msg, exp_rw, gold_rw])
	save_requested.emit()

func _try_investigation_clue(p: Vector2) -> bool:
	if not _zone_manager.in_forest or _quest_manager.state != QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		return false
	for i in range(clue_positions.size()):
		if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
			clue_found[i] = true
			_quest_manager.register_clue()
			show_message("Encontraste un rastro extraño (%d/3). Parece que algo grande pasó por aquí." % _quest_manager.clues_found)
			clues_changed.emit()
			save_requested.emit()
			return true
	return false

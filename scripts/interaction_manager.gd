extends Node
# Interacciones con NPC, misiones desde datos, pistas del bosque, hierbas y diálogos con opciones.

signal message_requested(message: String, portrait: Texture2D, choices: Array)
signal message_hidden
signal save_requested
signal clues_changed
signal quest_rewarded(exp_reward: int, gold_reward: int)
signal sleep_requested
signal class_master_requested

const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const CLASSES_DATA = preload("res://scripts/data/classes.gd")
const HERB_SPOTS: Array[Vector2] = [Vector2(240, 540), Vector2(1405, 190), Vector2(508, 530)]
const HERB_RESPAWN_SECONDS := 60.0
const INN_BED_POS := Vector2(395, 365)
const INN_BED_RADIUS := 60.0

var clue_positions: Array[Vector2] = [Vector2(520, 270), Vector2(1080, 710), Vector2(1430, 260)]
var clue_found: Array[bool] = [false, false, false]
var herb_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var message_timer: float = 0.0
var inventory: Node
var progression: Node
var day_night: Node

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

func load_clues(data: Dictionary) -> void:
	var loaded_clues = data.get("clue_found", [])
	if loaded_clues is Array and loaded_clues.size() == clue_found.size():
		for i in range(clue_found.size()):
			clue_found[i] = bool(loaded_clues[i])

func interact() -> void:
	var p: Vector2 = _player.position
	if _zone_manager.in_forest:
		if not _try_investigation_clue(p):
			show_message("No hay nada con lo que interactuar cerca.")
		return
	if p.distance_to(INN_BED_POS) <= INN_BED_RADIUS:
		sleep_requested.emit()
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
		var herb_index := _nearest_herb_spot(p)
		if herb_cooldowns[herb_index] > 0.0:
			show_message("Esta hierba aún está creciendo. Vuelve en %d s." % ceili(herb_cooldowns[herb_index]))
		else:
			herb_cooldowns[herb_index] = HERB_RESPAWN_SECONDS
			inventory.add("hierba", 1)
			show_message("Hierba silvestre ×1 añadida. Total: %d" % inventory.count("hierba"))
	elif p.distance_to(Vector2(1255, 325)) < 100.0:
		show_message("Tienda general: aquí podrás comprar pociones y provisiones.")
	elif p.distance_to(Vector2(1248, 830)) < 100.0:
		show_message("Alcaldía: el bosque está inquieto. Pronto necesitaremos ayuda.")
	else:
		show_message("No hay nada con lo que interactuar cerca.")

func get_context() -> Dictionary:
	if _player == null:
		return {"enabled": false, "label": "Interactuar"}
	var p: Vector2 = _player.position
	if _zone_manager.in_forest:
		if _quest_manager != null and _quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
			for i in range(clue_positions.size()):
				if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
					return {"enabled": true, "label": "Examinar"}
		return {"enabled": false, "label": "Interactuar"}
	if p.distance_to(INN_BED_POS) <= INN_BED_RADIUS:
		return {"enabled": true, "label": "Dormir"}
	if _npc_manager.find_nearest(p, 80.0) != null:
		return {"enabled": true, "label": "Hablar"}
	if _nearest_herb_spot(p) != -1:
		return {"enabled": true, "label": "Recoger"}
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
		show_npc_message(npc_id, npc_name, dlg)
		return

	show_npc_message(npc_id, npc_name, default_dialogue)

func _complete_npc_quest(qid: String, npc_id: String, npc_name: String, day: int) -> void:
	var rw: Dictionary = _quest_manager.complete_quest(qid, day)
	if rw.is_empty():
		return
	var exp_rw := int(rw.get("exp", 0))
	var gold_rw := int(rw.get("gold", 0))
	quest_rewarded.emit(exp_rw, gold_rw)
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

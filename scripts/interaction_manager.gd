extends Node
# Interacciones con NPC, misión de Alden, pistas del bosque, hierbas y mensajes de diálogo.

signal message_requested(message: String, portrait: Texture2D)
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
		if nid == "alden":
			_interact_with_alden()
		elif nid == "maestro_clases":
			_interact_with_class_master()
		else:
			show_npc_message(nid, str(nearest_npc.get("display_name")), str(nearest_npc.get("dialogue")))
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

func show_message(message: String, portrait: Texture2D = null) -> void:
	if _npc_manager != null:
		_npc_manager.reset_facing()
	message_requested.emit(message, portrait)
	message_timer = 5.0

func show_npc_message(npc_id: String, npc_name: String, message: String) -> void:
	# A generic message closes the previous speaker before opening this dialogue.
	_npc_manager.reset_facing()
	var portrait_path := "res://assets/characters/npcs/%s/portrait_256.png" % npc_id.to_lower()
	var portrait := load(portrait_path) as Texture2D
	show_message("%s: «%s»" % [npc_name, message], portrait)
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

func _interact_with_alden() -> void:
	if _quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.NOT_STARTED:
		_quest_manager.start_forest_investigation()
		show_npc_message("alden", "Alden", "Algo está asustando a los animales. Busca tres rastros extraños en el bosque, cruzando el puente del este y vuelve a contarme qué encontraste.")
		save_requested.emit()
	elif _quest_manager.can_complete():
		if _quest_manager.complete_forest_investigation():
			quest_rewarded.emit(_quest_manager.experience_reward, _quest_manager.gold_reward)
			show_npc_message("alden", "Alden", "Esto confirma mis sospechas. Gracias por ayudar al pueblo. Misión completada: +50 EXP, +25 oro.")
			save_requested.emit()
	elif _quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		show_npc_message("alden", "Alden", "Busca tres rastros extraños en el bosque, cruzando el puente del este. Después vuelve conmigo.")
	else:
		show_npc_message("alden", "Alden", "El pueblo te agradece tu ayuda. Mantente alerta, viajero.")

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

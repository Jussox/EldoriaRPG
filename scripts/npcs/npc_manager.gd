extends Node
# Carga y gestiona los NPC desde scripts/npcs/npc_data.json.

const NPC_SCENE: PackedScene = preload("res://scenes/NPC.tscn")
const CLASS_MASTER_SCRIPT = preload("res://scripts/npcs/class_master_marker.gd")
const DATA_PATH := "res://scripts/npcs/npc_data.json"

var npcs: Array[Node2D] = []
var _exterior_positions := {}
var current_dialogue_npc: Node2D = null

func create_npcs(parent: Node) -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró el archivo de NPC: %s" % DATA_PATH)
		return
	var content := FileAccess.get_file_as_string(DATA_PATH)
	var json := JSON.new()
	if json.parse(content) != OK or not (json.data is Array):
		push_error("Error al leer JSON de NPC: %s" % DATA_PATH)
		return

	for raw in json.data:
		if not (raw is Dictionary):
			continue
		var data: Dictionary = raw
		var npc: Node2D = NPC_SCENE.instantiate()
		npc.set("npc_id", str(data.get("id", "")))
		npc.set("display_name", str(data.get("name", "")))
		npc.set("role", str(data.get("role", "")))
		npc.set("dialogue", str(data.get("dialogue", "")))
		npc.set("outfit_color", _parse_color(data.get("color", "#ffffff")))
		npc.position = _parse_position(data.get("position", {}))
		_exterior_positions[str(data.get("id", ""))] = npc.position
		parent.add_child(npc)
		npcs.append(npc)

	# NPC provisional en la plaza de Villa Roble (sin imágenes)
	var master := CLASS_MASTER_SCRIPT.new()
	master.position = Vector2(855, 505)
	parent.add_child(master)
	npcs.append(master)

	# NPC provisional para Minero y Sastre
	var prof_npc := CLASS_MASTER_SCRIPT.new()
	prof_npc.npc_id = "maestro_oficios"
	prof_npc.display_name = "Instructor de oficios"
	prof_npc.role = "Oficios"
	prof_npc.outfit_color = Color("#4a6b53")
	prof_npc.position = Vector2(640, 295)
	parent.add_child(prof_npc)
	npcs.append(prof_npc)

func _parse_position(raw_pos) -> Vector2:
	if raw_pos is Dictionary:
		return Vector2(float(raw_pos.get("x", 0.0)), float(raw_pos.get("y", 0.0)))
	if raw_pos is Array and raw_pos.size() >= 2:
		return Vector2(float(raw_pos[0]), float(raw_pos[1]))
	return Vector2.ZERO

func _parse_color(raw_color) -> Color:
	if raw_color is String and not raw_color.is_empty():
		return Color(raw_color)
	return Color.WHITE

func set_active(active: bool, interior_manager: Node = null) -> void:
	var inside: bool = interior_manager != null and interior_manager.is_inside()
	var char_scale: float = interior_manager.character_scale() if inside else 1.0
	for npc in npcs:
		var nid := str(npc.get("npc_id"))
		if inside:
			var ipos = interior_manager.interior_npc_pos(nid)
			if ipos is Vector2:
				npc.position = ipos
				npc.visible = true
				npc.process_mode = Node.PROCESS_MODE_INHERIT
				if npc.has_method("set_character_scale"):
					npc.set_character_scale(char_scale)
			else:
				npc.visible = false
				npc.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			if _exterior_positions.has(nid):
				npc.position = _exterior_positions[nid]
			if npc.has_method("set_character_scale"):
				npc.set_character_scale(1.0)
			var hide_outside: bool = interior_manager != null and interior_manager.is_npc_inside_any(nid)
			var show_npc: bool = active and not hide_outside
			npc.visible = show_npc
			npc.process_mode = Node.PROCESS_MODE_INHERIT if show_npc else Node.PROCESS_MODE_DISABLED

func update_depth(feet_offset: int) -> void:
	for npc in npcs:
		npc.z_index = int(npc.position.y) + feet_offset

func find_nearest(pos: Vector2, max_distance: float = 80.0) -> Node2D:
	var nearest_npc: Node2D = null
	var nearest_distance := max_distance
	for npc in npcs:
		if not npc.visible:
			continue
		var distance := pos.distance_to(npc.position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_npc = npc
	return nearest_npc

func focus_speaker(npc_id: String, player_global_pos: Vector2) -> void:
	var target_id := npc_id.to_lower()
	for npc in npcs:
		if str(npc.get("npc_id")) == target_id:
			current_dialogue_npc = npc
			if npc.has_method("face_player"):
				npc.face_player(player_global_pos)
			break

func reset_facing() -> void:
	if current_dialogue_npc != null and is_instance_valid(current_dialogue_npc):
		if current_dialogue_npc.has_method("return_to_default"):
			current_dialogue_npc.return_to_default()
	current_dialogue_npc = null

func refresh_quest_indicators(quest_manager: Node, player_level: int = 1, current_day: int = 1) -> void:
	if quest_manager == null:
		return
	for npc in npcs:
		if is_instance_valid(npc) and npc.has_method("set_quest_indicator"):
			var nid := str(npc.get("npc_id"))
			var symbol: String = quest_manager.get_npc_indicator(nid, player_level, current_day)
			npc.set_quest_indicator(symbol)

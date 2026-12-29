extends Node
# Gestor de misiones basado en datos (quests.json), amistad por NPC y reputación por reino.

signal quest_updated

enum QuestState { NOT_STARTED, ACTIVE, COMPLETED }

const DATA_PATH := "res://scripts/data/quests.json"
const REQUIRED_CLUES := 3
const MAIN_QUEST_ID := "ecos_bosque"

var definitions: Array = []  # Array[Dictionary]
var defs_by_id: Dictionary = {}
var active_quests: Dictionary = {}     # quest_id -> {"progress": int}
var completed_quests: Dictionary = {}  # quest_id -> {"count": int, "last_day": int, "last_week": int}
var abandoned_quests: Dictionary = {}  # quest_id -> {"progress": int}
var discovered_hidden: Array[String] = []

var friendship: Dictionary = {}        # npc_id -> int
var reputation: Dictionary = {"Eldoria": 0}

var inventory: Node

# Compatibilidad con código existente (Ecos en el Bosque)
var state: QuestState:
	get:
		if completed_quests.has(MAIN_QUEST_ID):
			return QuestState.COMPLETED
		if active_quests.has(MAIN_QUEST_ID):
			return QuestState.ACTIVE
		return QuestState.NOT_STARTED
	set(value):
		active_quests.erase(MAIN_QUEST_ID)
		completed_quests.erase(MAIN_QUEST_ID)
		abandoned_quests.erase(MAIN_QUEST_ID)
		if value == QuestState.ACTIVE:
			active_quests[MAIN_QUEST_ID] = {"progress": 0}
		elif value == QuestState.COMPLETED:
			completed_quests[MAIN_QUEST_ID] = {"count": 1, "last_day": 1, "last_week": 0}

var clues_found: int:
	get:
		if completed_quests.has(MAIN_QUEST_ID):
			return REQUIRED_CLUES
		if active_quests.has(MAIN_QUEST_ID):
			return int(active_quests[MAIN_QUEST_ID].get("progress", 0))
		if abandoned_quests.has(MAIN_QUEST_ID):
			return int(abandoned_quests[MAIN_QUEST_ID].get("progress", 0))
		return 0
	set(value):
		if active_quests.has(MAIN_QUEST_ID):
			active_quests[MAIN_QUEST_ID]["progress"] = value

var experience_reward: int = 50
var gold_reward: int = 25

func _ready() -> void:
	_load_definitions()

func _load_definitions() -> void:
	definitions.clear()
	defs_by_id.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró el archivo de misiones: %s" % DATA_PATH)
		return
	var content := FileAccess.get_file_as_string(DATA_PATH)
	var json := JSON.new()
	if json.parse(content) != OK or not (json.data is Array):
		push_error("Error al leer JSON de misiones: %s" % DATA_PATH)
		return
	for raw in json.data:
		if raw is Dictionary:
			var d: Dictionary = raw
			var qid := str(d.get("id", ""))
			if not qid.is_empty():
				definitions.append(d)
				defs_by_id[qid] = d

func get_def(qid: String) -> Dictionary:
	return defs_by_id.get(qid, {})

func is_active(qid: String) -> bool:
	return active_quests.has(qid)

func is_abandoned(qid: String) -> bool:
	return abandoned_quests.has(qid)

func is_completed(qid: String, current_day: int = 1) -> bool:
	if not completed_quests.has(qid):
		return false
	var d: Dictionary = get_def(qid)
	var qtype := str(d.get("type", "secundaria"))
	var info: Dictionary = completed_quests[qid]
	if qtype == "diaria":
		return int(info.get("last_day", -1)) == current_day
	if qtype == "semanal":
		var current_week := int((current_day - 1) / 7)
		return int(info.get("last_week", -1)) == current_week
	return true

func is_available(qid: String, player_level: int = 1, current_day: int = 1, include_hidden: bool = false) -> bool:
	var d: Dictionary = get_def(qid)
	if d.is_empty():
		return false
	if is_active(qid) or is_abandoned(qid) or is_completed(qid, current_day):
		return false
	if bool(d.get("hidden", false)) and not include_hidden and not discovered_hidden.has(qid):
		return false
	if player_level < int(d.get("min_level", 1)):
		return false
	for req in d.get("requires", []):
		if not completed_quests.has(str(req)):
			return false
	return true

func discover_hidden(qid: String) -> void:
	if not discovered_hidden.has(qid):
		discovered_hidden.append(qid)
		quest_updated.emit()

func accept_quest(qid: String, player_level: int = 1, current_day: int = 1) -> bool:
	var d: Dictionary = get_def(qid)
	if d.is_empty():
		return false
	if bool(d.get("hidden", false)):
		discover_hidden(qid)
	if not is_available(qid, player_level, current_day, true):
		return false
	active_quests[qid] = {"progress": 0}
	quest_updated.emit()
	return true

func abandon_quest(qid: String) -> bool:
	if not active_quests.has(qid):
		return false
	abandoned_quests[qid] = active_quests[qid].duplicate(true)
	active_quests.erase(qid)
	quest_updated.emit()
	return true

func resume_quest(qid: String) -> bool:
	if not abandoned_quests.has(qid):
		return false
	active_quests[qid] = abandoned_quests[qid].duplicate(true)
	abandoned_quests.erase(qid)
	quest_updated.emit()
	return true

func get_progress(qid: String) -> int:
	if not defs_by_id.has(qid):
		return 0
	var d: Dictionary = defs_by_id[qid]
	var obj: Dictionary = d.get("objective", {})
	if str(obj.get("type", "")) == "item" and inventory != null:
		return inventory.count(str(obj.get("target", "")))
	if active_quests.has(qid):
		return int(active_quests[qid].get("progress", 0))
	if abandoned_quests.has(qid):
		return int(abandoned_quests[qid].get("progress", 0))
	if completed_quests.has(qid):
		return int(obj.get("required", 1))
	return 0

func get_required(qid: String) -> int:
	var d: Dictionary = get_def(qid)
	return maxi(1, int(d.get("objective", {}).get("required", 1)))

func can_turn_in(qid: String) -> bool:
	if not is_active(qid):
		return false
	return get_progress(qid) >= get_required(qid)

func complete_quest(qid: String, current_day: int = 1) -> Dictionary:
	if not can_turn_in(qid):
		return {}
	var d: Dictionary = get_def(qid)
	var obj: Dictionary = d.get("objective", {})
	if str(obj.get("type", "")) == "item" and inventory != null:
		var req := get_required(qid)
		var item_id := str(obj.get("target", ""))
		for _i in req:
			inventory.consume(item_id)
	active_quests.erase(qid)
	var prev: Dictionary = completed_quests.get(qid, {"count": 0})
	completed_quests[qid] = {
		"count": int(prev.get("count", 0)) + 1,
		"last_day": current_day,
		"last_week": int((current_day - 1) / 7),
	}
	var rewards: Dictionary = d.get("rewards", {})
	var npc_id := str(d.get("npc_id", ""))
	if not npc_id.is_empty():
		friendship[npc_id] = int(friendship.get(npc_id, 0)) + int(rewards.get("friendship", 0))
	var kingdom := str(d.get("kingdom", "Eldoria"))
	if not kingdom.is_empty():
		reputation[kingdom] = int(reputation.get(kingdom, 0)) + int(rewards.get("reputation", 0))
	if inventory != null:
		for item_rw in rewards.get("items", []):
			if item_rw is Dictionary:
				var iid := str(item_rw.get("id", ""))
				var qty := int(item_rw.get("q", 1))
				if inventory.ITEMS.has(iid) and qty > 0:
					inventory.add(iid, qty)
	quest_updated.emit()
	return rewards

func on_enemy_killed(enemy_name: String, enemy_family: String = "") -> void:
	var changed := false
	for qid in active_quests.keys():
		var obj: Dictionary = get_def(qid).get("objective", {})
		if str(obj.get("type", "")) == "kill":
			var target := str(obj.get("target", ""))
			if target == enemy_name or (not enemy_family.is_empty() and target == enemy_family):
				var req := get_required(qid)
				var cur := int(active_quests[qid].get("progress", 0))
				if cur < req:
					active_quests[qid]["progress"] = cur + 1
					changed = true
	if changed:
		quest_updated.emit()

func get_npc_indicator(npc_id: String, player_level: int = 1, current_day: int = 1) -> String:
	for qid in active_quests.keys():
		var d: Dictionary = get_def(qid)
		if str(d.get("npc_id", "")) == npc_id and can_turn_in(qid):
			return "?"
	for d in definitions:
		var qid := str(d.get("id", ""))
		if str(d.get("npc_id", "")) == npc_id and is_available(qid, player_level, current_day, false):
			return "!"
	return ""

func get_npc_quests(npc_id: String, player_level: int = 1, current_day: int = 1) -> Dictionary:
	var ready_list: Array[String] = []
	var active_list: Array[String] = []
	var avail_list: Array[String] = []
	var hidden_list: Array[String] = []
	for d in definitions:
		var qid := str(d.get("id", ""))
		if str(d.get("npc_id", "")) != npc_id:
			continue
		if can_turn_in(qid):
			ready_list.append(qid)
		elif is_active(qid):
			active_list.append(qid)
		elif is_available(qid, player_level, current_day, false):
			avail_list.append(qid)
		elif bool(d.get("hidden", false)) and is_available(qid, player_level, current_day, true):
			hidden_list.append(qid)
	return {"ready": ready_list, "active": active_list, "available": avail_list, "hidden": hidden_list}

# Métodos de compatibilidad para Ecos en el Bosque
func start_forest_investigation() -> bool:
	return accept_quest(MAIN_QUEST_ID, 99, 1)

func register_clue() -> bool:
	if not is_active(MAIN_QUEST_ID):
		return false
	var cur := int(active_quests[MAIN_QUEST_ID].get("progress", 0))
	if cur >= REQUIRED_CLUES:
		return false
	active_quests[MAIN_QUEST_ID]["progress"] = cur + 1
	quest_updated.emit()
	return true

func can_complete() -> bool:
	return can_turn_in(MAIN_QUEST_ID)

func complete_forest_investigation(current_day: int = 1) -> bool:
	return not complete_quest(MAIN_QUEST_ID, current_day).is_empty()

func get_tracker_text() -> String:
	if active_quests.is_empty():
		if completed_quests.has(MAIN_QUEST_ID):
			return "ECOS EN EL BOSQUE\nCompletada  ✓"
		return "MISIÓN\nHabla con Alden"
	var qid: String = MAIN_QUEST_ID if active_quests.has(MAIN_QUEST_ID) else str(active_quests.keys()[0])
	var d: Dictionary = get_def(qid)
	var title := str(d.get("title", qid)).to_upper()
	var cur := mini(get_progress(qid), get_required(qid))
	var req := get_required(qid)
	if cur >= req:
		return "%s\nLista (%d/%d) ✓" % [title, cur, req]
	return "%s\nProgreso: %d/%d" % [title, cur, req]

func to_data() -> Dictionary:
	return {
		"state": state,
		"clues_found": clues_found,
		"active": active_quests,
		"completed": completed_quests,
		"abandoned": abandoned_quests,
		"discovered_hidden": discovered_hidden,
		"friendship": friendship,
		"reputation": reputation,
	}

func from_data(data: Dictionary) -> void:
	if defs_by_id.is_empty():
		_load_definitions()
	active_quests.clear()
	completed_quests.clear()
	abandoned_quests.clear()
	discovered_hidden.clear()

	var q_block = data.get("quests", {})
	if q_block is Dictionary and not q_block.is_empty() and (q_block.has("active") or q_block.has("completed") or q_block.has("abandoned")):
		var act = q_block.get("active", {})
		if act is Dictionary:
			active_quests = act.duplicate(true)
		var comp = q_block.get("completed", {})
		if comp is Dictionary:
			completed_quests = comp.duplicate(true)
		var aban = q_block.get("abandoned", {})
		if aban is Dictionary:
			abandoned_quests = aban.duplicate(true)
		for hid in q_block.get("discovered_hidden", []):
			discovered_hidden.append(str(hid))
		var fr = q_block.get("friendship", {})
		if fr is Dictionary:
			friendship = fr.duplicate(true)
		var rep = q_block.get("reputation", {"Eldoria": 0})
		if rep is Dictionary:
			reputation = rep.duplicate(true)
	else:
		# Migración automática de partidas antiguas ("quest": {"state", "clues_found"})
		var old_q: Dictionary = data.get("quest", {})
		var old_state := int(old_q.get("state", data.get("quest_state", QuestState.NOT_STARTED)))
		var old_clues := int(old_q.get("clues_found", data.get("clues_found", 0)))
		if old_state == QuestState.ACTIVE:
			active_quests[MAIN_QUEST_ID] = {"progress": old_clues}
		elif old_state == QuestState.COMPLETED:
			completed_quests[MAIN_QUEST_ID] = {"count": 1, "last_day": 1, "last_week": 0}
	if not reputation.has("Eldoria"):
		reputation["Eldoria"] = 0
	quest_updated.emit()

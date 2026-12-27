extends Node

signal quest_updated

enum QuestState { NOT_STARTED, ACTIVE, COMPLETED }

const REQUIRED_CLUES := 3

var state: QuestState = QuestState.NOT_STARTED
var clues_found: int = 0
var experience_reward: int = 50
var gold_reward: int = 25

func start_forest_investigation() -> bool:
	if state != QuestState.NOT_STARTED:
		return false
	state = QuestState.ACTIVE
	clues_found = 0
	quest_updated.emit()
	return true

func register_clue() -> bool:
	if state != QuestState.ACTIVE or clues_found >= REQUIRED_CLUES:
		return false
	clues_found += 1
	quest_updated.emit()
	return true

func can_complete() -> bool:
	return state == QuestState.ACTIVE and clues_found >= REQUIRED_CLUES

func complete_forest_investigation() -> bool:
	if not can_complete():
		return false
	state = QuestState.COMPLETED
	quest_updated.emit()
	return true

func get_tracker_text() -> String:
	match state:
		QuestState.NOT_STARTED:
			return "MISIÓN\nHabla con Alden"
		QuestState.ACTIVE:
			return "ECOS EN EL BOSQUE\nPistas: %d/%d" % [clues_found, REQUIRED_CLUES]
		QuestState.COMPLETED:
			return "ECOS EN EL BOSQUE\nCompletada  ✓"
	return ""

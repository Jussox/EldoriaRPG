extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const COMBAT_MANAGER_SCRIPT = preload("res://scripts/combat_manager.gd")
const INVENTORY = preload("res://scripts/inventory.gd")
const INVENTORY_UI = preload("res://scripts/inventory_ui.gd")
const SAVE = preload("res://scripts/save_manager.gd")
const PROGRESSION = preload("res://scripts/progression/progression.gd")
const HUD = preload("res://scripts/ui/hud.gd")
const CHARACTER_UI = preload("res://scripts/ui/character_ui.gd")
const CLASS_MASTER_UI = preload("res://scripts/ui/class_master_ui.gd")
const QUESTS_UI = preload("res://scripts/ui/quests_ui.gd")
const PROFESSIONS_MANAGER_SCRIPT = preload("res://scripts/progression/profession_manager.gd")
const PROFESSIONS_UI = preload("res://scripts/ui/professions_ui.gd")
const PET_MANAGER_SCRIPT = preload("res://scripts/pets/pet_manager.gd")
const PETS_UI = preload("res://scripts/ui/pets_ui.gd")
const DAY_NIGHT_SCRIPT = preload("res://scripts/world/day_night.gd")
const INTERIOR_MANAGER_SCRIPT = preload("res://scripts/world/interior_manager.gd")
const NPC_MANAGER_SCRIPT = preload("res://scripts/npcs/npc_manager.gd")
const ENEMY_SPAWNER_SCRIPT = preload("res://scripts/enemies/enemy_spawner.gd")
const ZONE_MANAGER_SCRIPT = preload("res://scripts/world/zone_manager.gd")
const INTERACTION_MANAGER_SCRIPT = preload("res://scripts/interaction_manager.gd")
const START_SCREEN_SCRIPT = preload("res://scripts/ui/start_screen.gd")
const SAVE_VERSION := 1
const DEFAULT_CHARACTER := {
	"name": "Aventurero",
	"gender": "Masculino",
	"face": "Rostro 1",
	"eyes": "Ojos 1",
	"hair": "Corto",
	"hair_color": "Castaño",
	"skin_tone": "Claro",
	"outfit": "Túnica",
	"accessory": "Ninguno",
}

var player: CharacterBody2D
var day_night: Node
var npc_manager: Node
var enemy_spawner: Node
var zone_manager: Node2D
var interior_manager: Node2D
var interaction_manager: Node
var enemies: Array[Node2D]:
	get:
		return enemy_spawner.enemies
var quest_manager: Node
var profession_manager: Node
var pet_manager: Node
var combat_manager: Node
var experience: int = 0
var gold: int = 0
var inventory: Node
var inventory_ui: Node
var progression: Node
var hud: Node
var base_attack_cooldown: float
var base_health: int
var base_attack: int
var test_feathers := false
var character_data: Dictionary = DEFAULT_CHARACTER.duplicate(true)
var character_name: String:
	get:
		var n := str(character_data.get("name", "Aventurero")).strip_edges()
		return n if not n.is_empty() else "Aventurero"
var _game_started: bool = false
var _start_screen: CanvasLayer

func _ready() -> void:
	_start_screen = START_SCREEN_SCRIPT.new()
	_start_screen.has_existing_save = SAVE.has_save()
	_start_screen.continue_requested.connect(_on_continue_requested)
	_start_screen.new_game_confirmed.connect(_on_new_game_confirmed)
	add_child(_start_screen)

func _on_continue_requested() -> void:
	_start_screen.queue_free()
	_start_screen = null
	_start_game(SAVE.load_data(), {})

func _on_new_game_confirmed(new_character: Dictionary) -> void:
	if SAVE.has_save():
		SAVE.archive_save_for_new_game()
	_start_screen.queue_free()
	_start_screen = null
	_start_game({}, new_character)

func _start_game(save_data: Dictionary, new_character: Dictionary) -> void:
	_game_started = true
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.position = Vector2(850, 575)
	quest_manager = QUEST_MANAGER_SCRIPT.new()
	add_child(quest_manager)
	quest_manager.quest_updated.connect(_refresh_quest_tracker)
	profession_manager = PROFESSIONS_MANAGER_SCRIPT.new()
	add_child(profession_manager)
	pet_manager = PET_MANAGER_SCRIPT.new()
	add_child(pet_manager)
	day_night = DAY_NIGHT_SCRIPT.new()
	add_child(day_night)
	combat_manager = COMBAT_MANAGER_SCRIPT.new()
	add_child(combat_manager)
	combat_manager.register_player(player)
	combat_manager.combat_message.connect(_show_message)
	combat_manager.rewards_gained.connect(_on_rewards_gained)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_on_player_defeated)
	npc_manager = NPC_MANAGER_SCRIPT.new()
	add_child(npc_manager)
	npc_manager.create_npcs(self)
	enemy_spawner = ENEMY_SPAWNER_SCRIPT.new()
	add_child(enemy_spawner)
	enemy_spawner.setup(self, player, combat_manager)
	enemy_spawner.enemy_killed.connect(_on_enemy_quest_killed)
	interaction_manager = INTERACTION_MANAGER_SCRIPT.new()
	add_child(interaction_manager)
	interior_manager = INTERIOR_MANAGER_SCRIPT.new()
	add_child(interior_manager)
	interior_manager.setup(self)
	zone_manager = ZONE_MANAGER_SCRIPT.new()
	add_child(zone_manager)
	zone_manager.setup(self, player, npc_manager, enemy_spawner, quest_manager, interaction_manager.clue_positions, interaction_manager.clue_found, interior_manager)
	zone_manager.message_requested.connect(_show_message)
	zone_manager.save_requested.connect(_save_game)
	interaction_manager.setup(player, npc_manager, zone_manager, quest_manager)
	interaction_manager.clues_changed.connect(zone_manager.queue_redraw)
	interaction_manager.save_requested.connect(_save_game)
	interaction_manager.sleep_requested.connect(_sleep_at_inn)
	interaction_manager.quest_rewarded.connect(func(exp_reward: int, gold_reward: int):
		experience += exp_reward
		gold += gold_reward)
	interaction_manager.pet_rewarded.connect(func(species_id: String):
		if pet_manager != null:
			var p: Dictionary = pet_manager.add_pet(species_id, "mision")
			if not p.is_empty():
				var sp_name := str(pet_manager.get_species(species_id).get("name", species_id))
				_show_message("¡Obtuviste una mascota: %s!" % sp_name))

	if not new_character.is_empty():
		character_data = _merge_character(new_character)
	_load_game_data(save_data)
	_setup_inventory(save_data)
	quest_manager.inventory = inventory
	quest_manager.from_data(save_data)
	profession_manager.from_data(save_data)
	pet_manager.setup(self, player, combat_manager)
	pet_manager.from_data(save_data)
	interaction_manager.inventory = inventory
	interaction_manager.progression = progression
	interaction_manager.profession_manager = profession_manager
	interaction_manager.day_night = day_night
	interaction_manager.interior_manager = interior_manager
	enemy_spawner.inventory = inventory
	combat_manager.progression = progression
	_setup_hud()
	inventory.changed.connect(_refresh_npc_indicators)
	quest_manager.quest_updated.connect(_refresh_npc_indicators)
	day_night.time_changed.connect(func(_d, _h, _m): _refresh_npc_indicators())
	interaction_manager.message_requested.connect(hud.show_message)
	interaction_manager.message_hidden.connect(hud.hide_message)
	zone_manager.zone_changed.connect(hud.set_zone_name)
	zone_manager.hud_mode_changed.connect(hud.set_hud_mode)
	zone_manager.zone_changed.connect(func(_z): pet_manager.on_zone_changed())
	day_night.time_changed.connect(hud.set_time)
	zone_manager.apply_zone_state()
	_refresh_quest_tracker()
	_refresh_npc_indicators()
	day_night.emit_current()
	if save_data.is_empty():
		_show_message("¡Bienvenido a Villa Roble, %s! Muévete con el joystick, interactúa con E y combate con ⚔." % character_name)

func _merge_character(raw: Dictionary) -> Dictionary:
	var result := DEFAULT_CHARACTER.duplicate(true)
	for k in DEFAULT_CHARACTER.keys():
		if raw.has(k):
			result[k] = raw[k]
	var trimmed := str(result["name"]).strip_edges()
	result["name"] = trimmed if not trimmed.is_empty() else "Aventurero"
	return result

func _sleep_at_inn() -> void:
	if player.is_defeated:
		return
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)
	progression.mp = progression.max_mp()
	day_night.sleep_until_morning()
	_save_game()
	_show_message("Has descansado en la posada. PV y PM recuperados. Día %d · 06:00." % day_night.day_number)

func _load_game_data(data: Dictionary) -> void:
	if data.is_empty():
		zone_manager.apply_zone_state()
		_refresh_quest_tracker()
		return

	zone_manager.in_forest = bool(data.get("in_forest", false))
	var pos = data.get("position", data.get("player_position", null))
	if pos is Dictionary:
		player.position = Vector2(float(pos.get("x", 850.0)), float(pos.get("y", 575.0)))
	elif pos is Array and pos.size() >= 2:
		player.position = Vector2(float(pos[0]), float(pos[1]))

	day_night.from_data(data)
	interaction_manager.load_clues(data)
	var saved_character = data.get("character", {})
	if saved_character is Dictionary and not saved_character.is_empty():
		character_data = _merge_character(saved_character)

	quest_manager.from_data(data)
	var saved_interior := str(data.get("current_interior", ""))
	if not saved_interior.is_empty() and interior_manager.interiors.has(saved_interior):
		interior_manager.enter(saved_interior)
		player.position = interior_manager.validate_position(player.position)
	zone_manager.apply_zone_state()
	_refresh_quest_tracker()

func _refresh_npc_indicators() -> void:
	if npc_manager == null or quest_manager == null:
		return
	var lvl: int = progression.level() if progression != null else 1
	var day: int = day_night.day_number if day_night != null else 1
	npc_manager.refresh_quest_indicators(quest_manager, lvl, day)

func _unhandled_key_input(event: InputEvent) -> void:
	if not _game_started or _has_open_window():
		return
	if event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("attack"):
		combat_manager.attack()

func _has_open_window() -> bool:
	for w in get_tree().get_nodes_in_group("ventanas"):
		if is_instance_valid(w) and w.visible:
			return true
	return false

func _interact() -> void:
	interaction_manager.interact()

func get_interact_context() -> Dictionary:
	return interaction_manager.get_context()

func _refresh_quest_tracker() -> void:
	if hud != null:
		hud.set_quest_text(quest_manager.get_tracker_text())
	if zone_manager != null:
		zone_manager.queue_redraw()

func _on_rewards_gained(exp_reward: int, gold_reward: int) -> void:
	experience += exp_reward
	gold += gold_reward

func _on_enemy_quest_killed(enemy: EldoriaEnemy) -> void:
	if quest_manager != null:
		quest_manager.on_enemy_killed(enemy.enemy_name, enemy.family)
	if pet_manager != null:
		if pet_manager.grant_active_exp(enemy.experience_reward):
			var ap: Dictionary = pet_manager.get_active_pet()
			var sp_name := str(pet_manager.get_species(str(ap.get("species", ""))).get("name", "Mascota"))
			_show_message("¡Tu mascota %s subió al nivel %d!" % [sp_name, int(ap.get("level", 1))])
		if not enemy.pet_drop.is_empty():
			var drop_sp := str(enemy.pet_drop.get("species", ""))
			var drop_ch := float(enemy.pet_drop.get("chance", 0.0))
			if not drop_sp.is_empty() and randf() <= drop_ch:
				var added: Dictionary = pet_manager.add_pet(drop_sp, "jefe")
				if not added.is_empty():
					var boss_pet_name := str(pet_manager.get_species(drop_sp).get("name", drop_sp))
					_show_message("¡El jefe soltó una mascota: %s!" % boss_pet_name)
	_save_game()

func try_capture_target() -> void:
	if pet_manager == null or combat_manager == null:
		return
	var res: Dictionary = pet_manager.try_capture(combat_manager.current_target)
	if bool(res.get("ok", false)):
		_save_game()
		_show_message("¡Capturaste un %s!" % str(res.get("name", "Slime")))
	else:
		_show_message(str(res.get("reason", "No se pudo capturar.")))

func hatch_egg_item(item_id: String) -> void:
	if pet_manager == null or inventory == null:
		return
	var res: Dictionary = pet_manager.hatch_egg(item_id, inventory)
	if bool(res.get("ok", false)):
		_save_game()
		_show_message("¡Del huevo nació un %s!" % str(res.get("name", "Dragón pequeño")))
	else:
		_show_message(str(res.get("reason", "No se pudo eclosionar.")))

func _on_player_health_changed(_current: int, _maximum: int) -> void:
	pass

func _on_player_defeated() -> void:
	if hud != null:
		hud.show_revive(inventory.count("pluma"))
	_show_message("Has caído. No pierdes experiencia ni objetos.")

func _show_message(message: String, portrait: Texture2D = null) -> void:
	if hud == null:
		return
	interaction_manager.show_message(message, portrait)

func _setup_inventory(data: Dictionary = {}) -> void:
	inventory = INVENTORY.new()
	add_child(inventory)
	base_health = player.max_health
	base_attack = combat_manager.attack_damage
	base_attack_cooldown = combat_manager.attack_cooldown
	if data.is_empty():
		for id in ["espada", "escudo", "tunica", "anillo"]:
			inventory.add(id)
		inventory.add("pocion", 3)
	else:
		inventory.from_data(data.get("inventory", {}))
		var legacy_herbs := int(data.get("collected_herbs", 0))
		if legacy_herbs > 0:
			inventory.add("hierba", legacy_herbs)
		experience = int(data.get("experience", 0))
		gold = int(data.get("gold", 0))
		test_feathers = data.get("test_feathers", false)
	if not test_feathers and OS.is_debug_build():  # entrega provisional, una sola vez, para probar
		test_feathers = true
		inventory.add("pluma", 2)
	progression = PROGRESSION.new()
	progression.game = self
	progression.from_data(data.get("progression", {}))
	add_child(progression)
	inventory_ui = INVENTORY_UI.new()
	inventory_ui.inv = inventory
	inventory_ui.player = player
	inventory_ui.game = self
	inventory_ui.progression = progression
	add_child(inventory_ui)
	inventory.changed.connect(_apply_equipment)
	progression.changed.connect(_apply_equipment)
	progression.leveled_up.connect(_on_leveled_up)
	_apply_equipment()
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)

func _apply_equipment() -> void:  # equipo + clase + atributos
	combat_manager.attack_damage = base_attack + inventory.bonus("atk") + progression.attack_bonus()
	combat_manager.attack_range = progression.attack_range()
	combat_manager.attack_cooldown = base_attack_cooldown * progression.attack_speed()
	combat_manager.crit_chance = progression.crit_chance()
	player.defense = inventory.bonus("def") + progression.defense_bonus()
	player.max_health = base_health + inventory.bonus("hp") + progression.health_bonus()
	player.health = mini(player.health, player.max_health)
	player.health_changed.emit(player.health, player.max_health)
	_save_game()

func _on_leveled_up(new_level: int) -> void:
	if not player.is_defeated:
		player.health = player.max_health
		player.health_changed.emit(player.health, player.max_health)
	_show_message("¡Subiste al nivel %d! Abre Personaje para repartir tus puntos." % new_level)

func _save_game() -> void:
	var save_dict := {
		"save_version": SAVE_VERSION,
		"character": character_data,
		"inventory": inventory.to_data() if inventory != null else {},
		"experience": experience,
		"gold": gold,
		"test_feathers": test_feathers,
		"progression": progression.to_data() if progression != null else {},
		"quest": {
			"state": quest_manager.state if quest_manager != null else 0,
			"clues_found": quest_manager.clues_found if quest_manager != null else 0,
		},
		"quests": quest_manager.to_data() if quest_manager != null else {},
		"professions": profession_manager.to_data() if profession_manager != null else {},
		"pets": pet_manager.to_data() if pet_manager != null else {},
		"clues_found": quest_manager.clues_found if quest_manager != null else 0,
		"clue_found": interaction_manager.clue_found if interaction_manager != null else [false, false, false],
		"in_forest": zone_manager.in_forest if zone_manager != null else false,
		"current_interior": interior_manager.current_id if interior_manager != null else "",
		"position": {
			"x": player.position.x if player != null else 850.0,
			"y": player.position.y if player != null else 575.0,
		},
	}
	save_dict.merge(day_night.to_data() if day_night != null else {"game_minutes": 8.0 * 60.0, "day_number": 1})
	SAVE.save(save_dict)

func _notification(what: int) -> void:
	if _game_started and inventory != null and what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_save_game()

func _revive(to_town: bool) -> void:
	if hud != null:
		hud.hide_revive()
	player.is_defeated = false
	if player.has_method("clear_statuses"):
		player.clear_statuses()
	player.health = player.max_health
	player.hurt_cooldown = 3.0
	player.health_changed.emit(player.health, player.max_health)
	if to_town:
		if zone_manager.in_forest:
			zone_manager.change_zone(false, Vector2(850, 575))
		else:
			player.position = Vector2(850, 575)

func _unhandled_input(event: InputEvent) -> void:
	if not _game_started or _has_open_window():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		enemy_spawner.select_at(get_global_mouse_position())
	elif event is InputEventScreenTouch and event.pressed and event.index > 0:  # segundo dedo
		enemy_spawner.select_at(get_canvas_transform().affine_inverse() * event.position)

func _setup_hud() -> void:
	var character := CHARACTER_UI.new()
	character.progression = progression
	add_child(character)
	var class_master := CLASS_MASTER_UI.new()
	class_master.progression = progression
	class_master.inventory = inventory
	class_master.game = self
	add_child(class_master)
	interaction_manager.class_master_requested.connect(class_master.open_window)
	var quests_ui := QUESTS_UI.new()
	quests_ui.quest_manager = quest_manager
	quests_ui.progression = progression
	quests_ui.day_night = day_night
	quests_ui.game = self
	add_child(quests_ui)
	var professions_ui := PROFESSIONS_UI.new()
	professions_ui.profession_manager = profession_manager
	professions_ui.inventory = inventory
	professions_ui.game = self
	add_child(professions_ui)
	interaction_manager.station_requested.connect(professions_ui.open_station)
	var pets_ui := PETS_UI.new()
	pets_ui.pet_manager = pet_manager
	pets_ui.inventory = inventory
	pets_ui.game = self
	add_child(pets_ui)
	hud = HUD.new()
	hud.game = self
	hud.progression = progression
	hud.inventory_ui = inventory_ui
	hud.character_ui = character
	hud.quests_ui = quests_ui
	hud.professions_ui = professions_ui
	hud.pets_ui = pets_ui
	add_child(hud)

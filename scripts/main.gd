extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")
const NPC_SCENE: PackedScene = preload("res://scenes/NPC.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const COMBAT_MANAGER_SCRIPT = preload("res://scripts/combat_manager.gd")
const MAP_TEXTURE: Texture2D = preload("res://assets/map/villa_roble.png")
const FRONT_TEXTURE: Texture2D = preload("res://assets/map/villa_roble_frente.png")
const FOREST_TEXTURE: Texture2D = preload("res://assets/map/bosque.png")
const FOREST_FRONT: Texture2D = preload("res://assets/map/bosque_frente.png")
const Zonas = preload("res://scripts/zonas.gd")
const INVENTORY = preload("res://scripts/inventory.gd")
const INVENTORY_UI = preload("res://scripts/inventory_ui.gd")
const SAVE = preload("res://scripts/save_manager.gd")
const PROGRESSION = preload("res://scripts/progression/progression.gd")
const HUD = preload("res://scripts/ui/hud.gd")
const CHARACTER_UI = preload("res://scripts/ui/character_ui.gd")
const FEET := 18
const WORLD_SIZE := Vector2(1672.0, 941.0)
const SAVE_VERSION := 1
const HERB_SPOTS: Array[Vector2] = [Vector2(240, 540), Vector2(1405, 190), Vector2(508, 530)]
const HERB_RESPAWN_SECONDS := 60.0

var player: CharacterBody2D
var current_dialogue_npc: Node2D
var day_number: int = 1
var game_minutes: float = 8.0 * 60.0
var message_timer: float = 0.0
var herb_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var npcs: Array[Node2D] = []
var enemies: Array[Node2D] = []
var quest_manager: Node
var combat_manager: Node
var clue_positions: Array[Vector2] = [Vector2(520, 270), Vector2(1080, 710), Vector2(1430, 260)]
var clue_found: Array[bool] = [false, false, false]
var experience: int = 0
var gold: int = 0
var in_forest: bool = false
var zone_nodes: Array[Node] = []
var dead_enemies: Array[String] = []
var inventory: Node
var inventory_ui: Node
var progression: Node
var hud: Node
var base_attack_cooldown: float
var base_health: int
var base_attack: int
var test_feathers := false

func _ready() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.position = Vector2(850, 575)
	quest_manager = QUEST_MANAGER_SCRIPT.new()
	add_child(quest_manager)
	quest_manager.quest_updated.connect(_refresh_quest_tracker)
	combat_manager = COMBAT_MANAGER_SCRIPT.new()
	add_child(combat_manager)
	combat_manager.register_player(player)
	combat_manager.combat_message.connect(_show_message)
	combat_manager.rewards_gained.connect(_on_rewards_gained)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_on_player_defeated)
	_create_npcs()

	var save_data := SAVE.load_data()
	_load_game_data(save_data)
	_setup_inventory(save_data)
	_setup_combat_ui()
	_setup_hud()
	_apply_zone_state()
	_refresh_quest_tracker()
	_update_day_label()
	if save_data.is_empty():
		_show_message("¡Bienvenido a Villa Roble! Muévete con el joystick, interactúa con E y combate con ⚔.")

func _load_game_data(data: Dictionary) -> void:
	if data.is_empty():
		_apply_zone_state()
		_refresh_quest_tracker()
		_update_day_label()
		return

	in_forest = bool(data.get("in_forest", false))
	var pos = data.get("position", data.get("player_position", null))
	if pos is Dictionary:
		player.position = Vector2(float(pos.get("x", 850.0)), float(pos.get("y", 575.0)))
	elif pos is Array and pos.size() >= 2:
		player.position = Vector2(float(pos[0]), float(pos[1]))

	game_minutes = float(data.get("game_minutes", 8.0 * 60.0))
	day_number = int(data.get("day_number", 1))

	var loaded_clues = data.get("clue_found", [])
	if loaded_clues is Array and loaded_clues.size() == clue_found.size():
		for i in range(clue_found.size()):
			clue_found[i] = bool(loaded_clues[i])

	var quest_data: Dictionary = data.get("quest", {})
	var q_state = quest_data.get("state", data.get("quest_state", QUEST_MANAGER_SCRIPT.QuestState.NOT_STARTED))
	quest_manager.state = int(q_state) as QUEST_MANAGER_SCRIPT.QuestState
	var q_clues = quest_data.get("clues_found", data.get("clues_found", 0))
	quest_manager.clues_found = int(q_clues)

	_apply_zone_state()
	_refresh_quest_tracker()
	_update_day_label()

func _process(delta: float) -> void:
	game_minutes += delta * (2.0 / 3.0)
	if game_minutes >= 1440.0:
		var days_elapsed := int(game_minutes / 1440.0)
		game_minutes = fmod(game_minutes, 1440.0)
		day_number += days_elapsed
		_update_day_label()
	var hour := int(game_minutes / 60.0)
	var minute := int(game_minutes) % 60
	if hud != null:
		hud.set_time(day_number, hour, minute)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			if hud != null:
				hud.hide_message()
			_reset_dialogue_npc_facing()
	for i in range(herb_cooldowns.size()):
		if herb_cooldowns[i] > 0.0:
			herb_cooldowns[i] = maxf(0.0, herb_cooldowns[i] - delta)

	_update_depth()
	_check_exits()

func _update_day_label() -> void:
	if hud != null:
		var hour := int(game_minutes / 60.0)
		var minute := int(game_minutes) % 60
		hud.set_time(day_number, hour, minute)

func _update_depth() -> void:
	player.z_index = int(player.position.y) + FEET
	for npc in npcs:
		npc.z_index = int(npc.position.y) + FEET
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.z_index = int(enemy.position.y) + 12

func _check_exits() -> void:
	var p: Vector2 = player.position
	if not in_forest and p.x > 1645.0 and p.y > 370.0 and p.y < 475.0:
		_change_zone(true, Vector2(70, p.y))
	elif in_forest and p.x < 25.0 and p.y > 360.0 and p.y < 500.0:
		_change_zone(false, Vector2(1600, clampf(p.y, 385.0, 455.0)))

func _change_zone(to_forest: bool, spawn: Vector2) -> void:
	in_forest = to_forest
	player.position = spawn
	_apply_zone_state()
	_show_message("Entras al Bosque Susurrante. ¡Cuidado con las criaturas!" if in_forest else "Vuelves a Villa Roble.")
	_save_game()

func _apply_zone_state() -> void:
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.reset_smoothing()
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.remove_from_group("enemies")
			enemy.queue_free()
	enemies.clear()
	for npc in npcs:
		npc.visible = not in_forest
		npc.process_mode = Node.PROCESS_MODE_DISABLED if in_forest else Node.PROCESS_MODE_INHERIT
	_build_zone()
	if in_forest:
		_create_enemies()
	if hud != null:
		hud.set_zone_name("Bosque Susurrante" if in_forest else "Villa Roble")
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if _has_open_window():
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

func _build_zone() -> void:
	for node in zone_nodes:
		node.queue_free()
	zone_nodes.clear()
	var front: Texture2D = FOREST_FRONT if in_forest else FRONT_TEXTURE
	var objects: Array = Zonas.BOSQUE_FRENTE if in_forest else Zonas.PUEBLO_FRENTE
	for data in objects:
		var sprite := Sprite2D.new()
		sprite.texture = front
		sprite.region_enabled = true
		sprite.region_rect = data[0]
		sprite.centered = false
		sprite.position = data[0].position
		sprite.z_index = data[1]
		add_child(sprite)
		zone_nodes.append(sprite)
	if not in_forest:
		for r in Zonas.PUEBLO_RECTS:
			_add_rect_obstacle(r.get_center(), r.size)
	for c in (Zonas.BOSQUE_CIRCULOS if in_forest else Zonas.PUEBLO_CIRCULOS):
		_add_circle_obstacle(Vector2(c.x, c.y), c.z)

func _add_rect_obstacle(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	zone_nodes.append(body)

func _add_circle_obstacle(center: Vector2, radius: float) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	zone_nodes.append(body)

func _create_npcs() -> void:
	var npc_data := [
		{"id": "mira", "name": "Mira", "role": "Posadera", "position": Vector2(505, 350), "dialogue": "¡Bienvenido a Villa Roble! Si necesitas descansar, la posada siempre tiene una cama disponible.", "color": Color("#9b5871")},
		{"id": "alden", "name": "Alden", "role": "Alcalde", "position": Vector2(965, 440), "dialogue": "Los animales están huyendo del Bosque Susurrante. Me preocupa que algo los esté asustando.", "color": Color("#8d7447")},
		{"id": "borin", "name": "Borin", "role": "Herrero", "position": Vector2(380, 820), "dialogue": "Tráeme minerales de las cuevas y podré preparar equipo para tu aventura.", "color": Color("#66717c")},
		{"id": "elara", "name": "Elara", "role": "Herbolaria", "position": Vector2(1255, 350), "dialogue": "Las hierbas silvestres crecen cerca del río. Ten cuidado al recolectarlas.", "color": Color("#557d55")},
		{"id": "tomas", "name": "Tomás", "role": "Anciano", "position": Vector2(230, 362), "dialogue": "He vivido aquí toda mi vida. El bosque no siempre fue tan silencioso.", "color": Color("#8a806a")},
		{"id": "lia", "name": "Lía", "role": "Habitante", "position": Vector2(730, 480), "dialogue": "¿Has visto a mi pequeña mascota? Desapareció cerca del bosque…", "color": Color("#bd8b58")}
	]
	for data in npc_data:
		var npc = NPC_SCENE.instantiate()
		npc.set("npc_id", data["id"])
		npc.set("display_name", data["name"])
		npc.set("role", data["role"])
		npc.set("dialogue", data["dialogue"])
		npc.set("outfit_color", data["color"])
		npc.position = data["position"]
		add_child(npc)
		npcs.append(npc)

func _create_enemies() -> void:
	var spawn_data := [
		{"name": "Slime verde", "position": Vector2(580, 260), "color": Color("#79c943"), "health": 30, "damage": 5, "exp": 8, "gold": 2},
		{"name": "Slime azul", "position": Vector2(1040, 660), "color": Color("#48b9e8"), "health": 36, "damage": 6, "exp": 10, "gold": 3},
		{"name": "Conejo salvaje", "position": Vector2(1420, 300), "color": Color("#d7d0c6"), "health": 24, "damage": 4, "exp": 7, "gold": 1}
	]
	for data in spawn_data:
		if dead_enemies.has(data["name"]) or enemies.any(func(e): return is_instance_valid(e) and e.enemy_name == data["name"]):
			continue
		var enemy = ENEMY_SCENE.instantiate()
		enemy.enemy_name = data["name"]
		enemy.behavior = {"Slime azul": "pasivo", "Conejo salvaje": "huidizo"}.get(data["name"], "agresivo")
		enemy.position = data["position"]
		enemy.body_color = data["color"]
		enemy.max_health = data["health"]
		enemy.attack_damage = data["damage"]
		enemy.experience_reward = data["exp"]
		enemy.gold_reward = data["gold"]
		enemy.target = player
		enemy.defeated.connect(combat_manager.on_enemy_defeated)
		enemy.defeated.connect(_on_enemy_killed)
		add_child(enemy)
		enemies.append(enemy)

func _on_enemy_killed(enemy: EldoriaEnemy, _exp: int, _gold: int) -> void:
	dead_enemies.append(enemy.enemy_name)

func _draw() -> void:
	draw_texture_rect(FOREST_TEXTURE if in_forest else MAP_TEXTURE, Rect2(Vector2.ZERO, WORLD_SIZE), false)
	if in_forest and quest_manager != null and quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		for i in range(clue_positions.size()):
			if not clue_found[i]:
				draw_circle(clue_positions[i], 13.0, Color("#d8c56b"))
				draw_circle(clue_positions[i], 6.0, Color("#fff0a8"))

func _interact() -> void:
	var p: Vector2 = player.position
	var nearest_npc: Node2D = null
	var nearest_distance := 80.0
	if in_forest:
		if not _try_investigation_clue(p):
			_show_message("No hay nada con lo que interactuar cerca.")
		return
	for npc in npcs:
		var distance := p.distance_to(npc.position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_npc = npc
	if nearest_npc != null:
		if nearest_npc.has_method("face_player"):
			nearest_npc.face_player(player.global_position)
		if str(nearest_npc.get("npc_id")) == "alden":
			_interact_with_alden()
		else:
			_show_npc_message(str(nearest_npc.get("npc_id")), str(nearest_npc.get("display_name")), str(nearest_npc.get("dialogue")))
	elif _try_investigation_clue(p):
		pass
	elif _nearest_herb_spot(p) != -1:
		var herb_index := _nearest_herb_spot(p)
		if herb_cooldowns[herb_index] > 0.0:
			_show_message("Esta hierba aún está creciendo. Vuelve en %d s." % ceili(herb_cooldowns[herb_index]))
		else:
			herb_cooldowns[herb_index] = HERB_RESPAWN_SECONDS
			inventory.add("hierba", 1)
			_show_message("Hierba silvestre ×1 añadida. Total: %d" % inventory.count("hierba"))
	elif p.distance_to(Vector2(1255, 325)) < 100.0:
		_show_message("Tienda general: aquí podrás comprar pociones y provisiones.")
	elif p.distance_to(Vector2(1248, 830)) < 100.0:
		_show_message("Alcaldía: el bosque está inquieto. Pronto necesitaremos ayuda.")
	else:
		_show_message("No hay nada con lo que interactuar cerca.")

func _nearest_herb_spot(p: Vector2) -> int:
	for i in range(HERB_SPOTS.size()):
		if p.distance_to(HERB_SPOTS[i]) < 75.0:
			return i
	return -1

func _interact_with_alden() -> void:
	if quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.NOT_STARTED:
		quest_manager.start_forest_investigation()
		_show_npc_message("alden", "Alden", "Algo está asustando a los animales. Busca tres rastros extraños en el bosque, cruzando el puente del este y vuelve a contarme qué encontraste.")
		_save_game()
	elif quest_manager.can_complete():
		if quest_manager.complete_forest_investigation():
			experience += quest_manager.experience_reward
			gold += quest_manager.gold_reward
			_show_npc_message("alden", "Alden", "Esto confirma mis sospechas. Gracias por ayudar al pueblo. Misión completada: +50 EXP, +25 oro.")
			_save_game()
	elif quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		_show_npc_message("alden", "Alden", "Busca tres rastros extraños en el bosque, cruzando el puente del este. Después vuelve conmigo.")
	else:
		_show_npc_message("alden", "Alden", "El pueblo te agradece tu ayuda. Mantente alerta, viajero.")

func get_interact_context() -> Dictionary:
	if player == null:
		return {"enabled": false, "label": "Interactuar"}
	var p: Vector2 = player.position
	if in_forest:
		if quest_manager != null and quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
			for i in range(clue_positions.size()):
				if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
					return {"enabled": true, "label": "Examinar"}
		return {"enabled": false, "label": "Interactuar"}
	for npc in npcs:
		if p.distance_to(npc.position) < 80.0:
			return {"enabled": true, "label": "Hablar"}
	if _nearest_herb_spot(p) != -1:
		return {"enabled": true, "label": "Recoger"}
	if p.distance_to(Vector2(1255, 325)) < 100.0 or p.distance_to(Vector2(1248, 830)) < 100.0:
		return {"enabled": true, "label": "Examinar"}
	return {"enabled": false, "label": "Interactuar"}

func _show_npc_message(npc_id: String, npc_name: String, message: String) -> void:
	# A generic message closes the previous speaker before opening this dialogue.
	_reset_dialogue_npc_facing()
	var portrait_path := "res://assets/characters/npcs/%s/portrait_256.png" % npc_id.to_lower()
	var portrait := load(portrait_path) as Texture2D
	_show_message("%s: «%s»" % [npc_name, message], portrait)
	# _show_message resets any previous speaker, so assign the current one afterwards.
	for npc in npcs:
		if str(npc.get("npc_id")) == npc_id.to_lower():
			current_dialogue_npc = npc
			if npc.has_method("face_player"):
				npc.face_player(player.global_position)
			break

func _reset_dialogue_npc_facing() -> void:
	if current_dialogue_npc != null and is_instance_valid(current_dialogue_npc):
		if current_dialogue_npc.has_method("return_to_default"):
			current_dialogue_npc.return_to_default()
	current_dialogue_npc = null

func _try_investigation_clue(p: Vector2) -> bool:
	if not in_forest or quest_manager.state != QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		return false
	for i in range(clue_positions.size()):
		if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
			clue_found[i] = true
			quest_manager.register_clue()
			_show_message("Encontraste un rastro extraño (%d/3). Parece que algo grande pasó por aquí." % quest_manager.clues_found)
			queue_redraw()
			_save_game()
			return true
	return false

func _refresh_quest_tracker() -> void:
	if hud != null:
		hud.set_quest_text(quest_manager.get_tracker_text())
	queue_redraw()

func _on_rewards_gained(exp_reward: int, gold_reward: int) -> void:
	experience += exp_reward
	gold += gold_reward
	inventory.add("gel")  # botín provisional

func _on_player_health_changed(_current: int, _maximum: int) -> void:
	pass

func _on_player_defeated() -> void:
	if hud != null:
		hud.show_revive(inventory.count("pluma"))
	_show_message("Has caído. No pierdes experiencia ni objetos.")

func _show_message(message: String, portrait: Texture2D = null) -> void:
	if hud == null:
		return
	_reset_dialogue_npc_facing()
	hud.show_message(message, portrait)
	message_timer = 5.0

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
		"inventory": inventory.to_data() if inventory != null else {},
		"experience": experience,
		"gold": gold,
		"test_feathers": test_feathers,
		"progression": progression.to_data() if progression != null else {},
		"quest": {
			"state": quest_manager.state if quest_manager != null else 0,
			"clues_found": quest_manager.clues_found if quest_manager != null else 0,
		},
		"clues_found": quest_manager.clues_found if quest_manager != null else 0,
		"clue_found": clue_found,
		"in_forest": in_forest,
		"position": {
			"x": player.position.x if player != null else 850.0,
			"y": player.position.y if player != null else 575.0,
		},
		"game_minutes": game_minutes,
		"day_number": day_number,
	}
	SAVE.save(save_dict)

func _notification(what: int) -> void:
	if inventory != null and what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_save_game()

func _setup_combat_ui() -> void:
	var timer := Timer.new()  # reaparición provisional de monstruos
	timer.wait_time = 30.0
	timer.autostart = true
	timer.timeout.connect(func():
		dead_enemies.clear()
		if in_forest:
			_create_enemies())
	add_child(timer)

func _revive(to_town: bool) -> void:
	if hud != null:
		hud.hide_revive()
	player.is_defeated = false
	player.health = player.max_health
	player.hurt_cooldown = 3.0
	player.health_changed.emit(player.health, player.max_health)
	if to_town:
		if in_forest:
			_change_zone(false, Vector2(850, 575))
		else:
			player.position = Vector2(850, 575)

func _unhandled_input(event: InputEvent) -> void:
	if _has_open_window():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_enemy_at(get_global_mouse_position())
	elif event is InputEventScreenTouch and event.pressed and event.index > 0:  # segundo dedo
		_select_enemy_at(get_canvas_transform().affine_inverse() * event.position)

func _select_enemy_at(point: Vector2) -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.position.distance_to(point) < 32.0:
			combat_manager.select(enemy)
			return

func _setup_hud() -> void:
	var character := CHARACTER_UI.new()
	character.progression = progression
	add_child(character)
	hud = HUD.new()
	hud.game = self
	hud.progression = progression
	hud.inventory_ui = inventory_ui
	hud.character_ui = character
	add_child(hud)

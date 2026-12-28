extends Node2D

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")
const NPC_SCENE: PackedScene = preload("res://scenes/NPC.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const COMBAT_MANAGER_SCRIPT = preload("res://scripts/combat_manager.gd")
const WORLD_SIZE := Vector2(1800.0, 1200.0)

var player: CharacterBody2D
var message_label: Label
var time_label: Label
var game_minutes: float = 8.0 * 60.0
var message_timer: float = 0.0
var collected_herbs: int = 0
var npcs: Array[Node2D] = []
var enemies: Array[Node2D] = []
var quest_manager: Node
var combat_manager: Node
var quest_tracker_label: Label
var health_label: Label
var clue_positions: Array[Vector2] = [Vector2(1390, 360), Vector2(1510, 590), Vector2(1600, 820)]
var clue_found: Array[bool] = [false, false, false]
var experience: int = 0
var gold: int = 0

func _ready() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.position = Vector2(500.0, 610.0)
	_create_world_collisions()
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
	_create_enemies()
	_make_ui()
	_show_message("¡Bienvenido a Villa Roble! Explora con WASD, interactúa con E y combate con ESPACIO.")

func _process(delta: float) -> void:
	game_minutes += delta * (2.0 / 3.0)
	if game_minutes >= 1440.0:
		game_minutes -= 1440.0
	var hour := int(game_minutes / 60.0)
	var minute := int(game_minutes) % 60
	time_label.text = "%02d:%02d" % [hour, minute]
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("attack"):
		combat_manager.attack()

func _create_world_collisions() -> void:
	_add_rect_obstacle(Vector2(1185, 270), Vector2(130, 540))
	_add_rect_obstacle(Vector2(1185, 945), Vector2(130, 510))
	_add_house_obstacles(Vector2(180, 340))
	_add_house_obstacles(Vector2(690, 340))
	_add_house_obstacles(Vector2(180, 760))
	_add_house_obstacles(Vector2(690, 760))
	_add_circle_obstacle(Vector2(480, 550), 37.0)
	for p in [Vector2(80,120), Vector2(180,130), Vector2(290,160), Vector2(780,120),
		Vector2(900,180), Vector2(1020,130), Vector2(1370,160), Vector2(1510,110),
		Vector2(1600,260), Vector2(150,980), Vector2(300,1080), Vector2(820,1030),
		Vector2(970,940), Vector2(1370,900), Vector2(1510,1050), Vector2(1690,960)]:
		_add_circle_obstacle(p + Vector2(0, 8), 19.0)

func _add_house_obstacles(pos: Vector2) -> void:
	_add_rect_obstacle(pos + Vector2(75, 54), Vector2(150, 12))
	_add_rect_obstacle(pos + Vector2(8, 100), Vector2(12, 104))
	_add_rect_obstacle(pos + Vector2(142, 100), Vector2(12, 104))
	_add_rect_obstacle(pos + Vector2(75, 145), Vector2(150, 10))

func _add_rect_obstacle(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_circle_obstacle(center: Vector2, radius: float) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _create_npcs() -> void:
	var npc_data := [
		{"id": "mira", "name": "Mira", "role": "Posadera", "position": Vector2(250, 520), "dialogue": "¡Bienvenido a Villa Roble! Si necesitas descansar, la posada siempre tiene una cama disponible.", "color": Color("#9b5871")},
		{"id": "alden", "name": "Alden", "role": "Alcalde", "position": Vector2(760, 520), "dialogue": "Los animales están huyendo del Bosque Susurrante. Me preocupa que algo los esté asustando.", "color": Color("#8d7447")},
		{"id": "borin", "name": "Borin", "role": "Herrero", "position": Vector2(250, 940), "dialogue": "Tráeme minerales de las cuevas y podré preparar equipo para tu aventura.", "color": Color("#66717c")},
		{"id": "elara", "name": "Elara", "role": "Herbolaria", "position": Vector2(900, 860), "dialogue": "Las hierbas silvestres crecen cerca del río. Ten cuidado al recolectarlas.", "color": Color("#557d55")},
		{"id": "tomas", "name": "Tomas", "role": "Anciano", "position": Vector2(900, 360), "dialogue": "He vivido aquí toda mi vida. El bosque no siempre fue tan silencioso.", "color": Color("#8a806a")},
		{"id": "lia", "name": "Lía", "role": "Habitante", "position": Vector2(1010, 620), "dialogue": "¿Has visto a mi pequeña mascota? Desapareció cerca del bosque…", "color": Color("#bd8b58")}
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
		{"name": "Slime verde", "position": Vector2(1390, 360), "color": Color("#79c943"), "health": 30, "damage": 5, "exp": 8, "gold": 2},
		{"name": "Slime azul", "position": Vector2(1510, 590), "color": Color("#48b9e8"), "health": 36, "damage": 6, "exp": 10, "gold": 3},
		{"name": "Conejo salvaje", "position": Vector2(1600, 820), "color": Color("#d7d0c6"), "health": 24, "damage": 4, "exp": 7, "gold": 1}
	]
	for data in spawn_data:
		var enemy = ENEMY_SCENE.instantiate()
		enemy.enemy_name = data["name"]
		enemy.position = data["position"]
		enemy.body_color = data["color"]
		enemy.max_health = data["health"]
		enemy.attack_damage = data["damage"]
		enemy.experience_reward = data["exp"]
		enemy.gold_reward = data["gold"]
		enemy.target = player
		enemy.defeated.connect(combat_manager.on_enemy_defeated)
		add_child(enemy)
		enemies.append(enemy)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#6f9d58"))
	for x in range(0, 1800, 48):
		for y in range(0, 1200, 48):
			if ((x / 48) + (y / 48)) % 2 == 0:
				draw_rect(Rect2(x, y, 48, 48), Color("#75a45d"))
			if ((x * 7 + y * 3) % 11) == 0:
				draw_circle(Vector2(x + 17, y + 20), 2.0, Color("#a6bd69"))
	draw_rect(Rect2(0, 560, 1800, 112), Color("#b89a68"))
	draw_rect(Rect2(430, 0, 115, 1200), Color("#b89a68"))
	draw_rect(Rect2(1120, 0, 130, 1200), Color("#4c9db0"))
	for y in range(20, 1200, 75):
		draw_line(Vector2(1135, y), Vector2(1235, y + 20), Color("#80c5cf"), 4.0)
	draw_rect(Rect2(1095, 540, 180, 150), Color("#9b7952"))
	for x in range(1105, 1270, 30):
		draw_line(Vector2(x, 545), Vector2(x, 685), Color("#634c39"), 4.0)
	draw_rect(Rect2(330, 420, 300, 260), Color("#c5a778"))
	draw_circle(Vector2(480, 550), 39.0, Color("#7a6348"))
	draw_circle(Vector2(480, 550), 28.0, Color("#4c9db0"))
	_draw_house(Vector2(180, 340), Color("#a85f45"), "POSADA")
	_draw_house(Vector2(690, 340), Color("#8c6a9f"), "TIENDA")
	_draw_house(Vector2(180, 760), Color("#9b744e"), "HERRERÍA")
	_draw_house(Vector2(690, 760), Color("#bd9a55"), "ALCALDÍA")
	for p in [Vector2(80,120), Vector2(180,130), Vector2(290,160), Vector2(780,120),
		Vector2(900,180), Vector2(1020,130), Vector2(1370,160), Vector2(1510,110),
		Vector2(1600,260), Vector2(150,980), Vector2(300,1080), Vector2(820,1030),
		Vector2(970,940), Vector2(1370,900), Vector2(1510,1050), Vector2(1690,960)]:
		_draw_tree(p)
	for p in [Vector2(850,520), Vector2(940,720), Vector2(1010,820), Vector2(1380,650), Vector2(1580,500)]:
		draw_circle(p, 8.0, Color("#d5c95a"))
		draw_line(p, p + Vector2(-7,-12), Color("#3d7845"), 4.0)
		draw_line(p, p + Vector2(7,-12), Color("#3d7845"), 4.0)
	if quest_manager != null and quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		for i in range(clue_positions.size()):
			if not clue_found[i]:
				draw_circle(clue_positions[i], 13.0, Color("#d8c56b"))
				draw_circle(clue_positions[i], 6.0, Color("#fff0a8"))

func _draw_house(pos: Vector2, roof: Color, sign_text: String) -> void:
	draw_rect(Rect2(pos.x, pos.y + 42, 150, 105), Color("#d6c49a"))
	draw_rect(Rect2(pos.x - 12, pos.y + 20, 174, 48), roof)
	draw_rect(Rect2(pos.x + 57, pos.y + 92, 34, 55), Color("#694a35"))
	draw_rect(Rect2(pos.x + 18, pos.y + 75, 27, 27), Color("#83b7c2"))
	draw_rect(Rect2(pos.x + 105, pos.y + 75, 27, 27), Color("#83b7c2"))
	draw_string(ThemeDB.fallback_font, Vector2(pos.x + 8, pos.y + 12), sign_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff1d2"))

func _draw_tree(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 7, pos.y + 12, 14, 27), Color("#765238"))
	draw_circle(pos, 25.0, Color("#315f3d"))
	draw_circle(pos + Vector2(-12,-8), 17.0, Color("#477d48"))
	draw_circle(pos + Vector2(12,-10), 17.0, Color("#3d7042"))
	draw_rect(Rect2(pos.x - 3, pos.y - 2, 6, 6), Color("#8fb35b"))

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 14)
	panel.custom_minimum_size = Vector2(190, 62)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "VILLA ROBLE  ·  DÍA 1"
	title.add_theme_font_size_override("font_size", 14)
	vbox.add_child(title)
	time_label = Label.new()
	time_label.text = "08:00"
	vbox.add_child(time_label)
	quest_tracker_label = Label.new()
	quest_tracker_label.text = "MISIÓN\nHabla con Alden"
	quest_tracker_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(quest_tracker_label)
	health_label = Label.new()
	health_label.text = "PV: %d/%d" % [player.health, player.max_health]
	vbox.add_child(health_label)
	message_label = Label.new()
	message_label.position = Vector2(220, 18)
	message_label.size = Vector2(520, 54)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_color_override("font_color", Color("#fff5d9"))
	layer.add_child(message_label)
	var help := Label.new()
	help.text = "WASD / flechas: mover   E: interactuar   ESPACIO: atacar"
	help.position = Vector2(14, 510)
	help.add_theme_color_override("font_color", Color("#fff5d9"))
	layer.add_child(help)
	_add_touch_button(layer, "▲", Vector2(92, 390), "move_up")
	_add_touch_button(layer, "▼", Vector2(92, 462), "move_down")
	_add_touch_button(layer, "◀", Vector2(20, 426), "move_left")
	_add_touch_button(layer, "▶", Vector2(164, 426), "move_right")
	var action := Button.new()
	action.text = "E"
	action.position = Vector2(850, 430)
	action.size = Vector2(76, 76)
	action.add_theme_font_size_override("font_size", 24)
	action.pressed.connect(_interact)
	layer.add_child(action)
	var attack_button := Button.new()
	attack_button.text = "⚔"
	attack_button.position = Vector2(760, 430)
	attack_button.size = Vector2(76, 76)
	attack_button.add_theme_font_size_override("font_size", 24)
	attack_button.pressed.connect(combat_manager.attack)
	layer.add_child(attack_button)
	var mini := ColorRect.new()
	mini.position = Vector2(790, 14)
	mini.size = Vector2(155, 100)
	mini.color = Color("#263c32")
	layer.add_child(mini)
	var mini_label := Label.new()
	mini_label.text = "MINIMAPA\n● Tú   ~ Río\nVilla Roble"
	mini_label.position = Vector2(800, 19)
	mini_label.add_theme_font_size_override("font_size", 12)
	mini_label.add_theme_color_override("font_color", Color("#e8e5c6"))
	layer.add_child(mini_label)

func _add_touch_button(layer: CanvasLayer, label_text: String, pos: Vector2, action_name: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.position = pos
	button.size = Vector2(64, 64)
	button.add_theme_font_size_override("font_size", 23)
	button.button_down.connect(func(): Input.action_press(action_name))
	button.button_up.connect(func(): Input.action_release(action_name))
	layer.add_child(button)

func _interact() -> void:
	var p: Vector2 = player.position
	var nearest_npc: Node2D = null
	var nearest_distance := 80.0
	for npc in npcs:
		var distance := p.distance_to(npc.position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_npc = npc
	if nearest_npc != null:
		if str(nearest_npc.get("npc_id")) == "alden":
			_interact_with_alden()
		else:
			_show_message(str(nearest_npc.get("dialogue")))
	elif _try_investigation_clue(p):
		pass
	elif p.distance_to(Vector2(850, 520)) < 75.0 or p.distance_to(Vector2(940, 720)) < 75.0 or p.distance_to(Vector2(1010, 820)) < 75.0:
		collected_herbs += 1
		_show_message("Hierba silvestre ×1 añadida. Total: %d" % collected_herbs)
	elif p.distance_to(Vector2(250, 390)) < 130.0:
		_show_message("Mira, la posadera: «¡Bienvenido a Villa Roble, viajero!»")
	elif p.distance_to(Vector2(760, 390)) < 130.0:
		_show_message("Tienda general: aquí podrás comprar pociones y provisiones.")
	elif p.distance_to(Vector2(250, 810)) < 130.0:
		_show_message("Borin, el herrero: «Cuando tengas minerales, podré fabricar equipo.»")
	elif p.distance_to(Vector2(760, 810)) < 130.0:
		_show_message("Alcaldía: el bosque está inquieto. Pronto necesitaremos ayuda.")
	else:
		_show_message("No hay nada con lo que interactuar cerca.")

func _interact_with_alden() -> void:
	if quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.NOT_STARTED:
		quest_manager.start_forest_investigation()
		_show_message("Alden: «Algo está asustando a los animales. Busca tres rastros extraños al otro lado del puente y vuelve a contarme qué encontraste.»")
	elif quest_manager.can_complete():
		if quest_manager.complete_forest_investigation():
			experience += quest_manager.experience_reward
			gold += quest_manager.gold_reward
			_show_message("Alden: «Esto confirma mis sospechas. Gracias por ayudar al pueblo.» Misión completada: +50 EXP, +25 oro.")
	elif quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		_show_message("Alden: «Busca tres rastros extraños en el bosque, más allá del puente. Después vuelve conmigo.»")
	else:
		_show_message("Alden: «El pueblo te agradece tu ayuda. Mantente alerta, viajero.»")

func _try_investigation_clue(p: Vector2) -> bool:
	if quest_manager.state != QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		return false
	for i in range(clue_positions.size()):
		if not clue_found[i] and p.distance_to(clue_positions[i]) <= 65.0:
			clue_found[i] = true
			quest_manager.register_clue()
			_show_message("Encontraste un rastro extraño (%d/3). Parece que algo grande pasó por aquí." % quest_manager.clues_found)
			queue_redraw()
			return true
	return false

func _refresh_quest_tracker() -> void:
	if quest_tracker_label != null:
		quest_tracker_label.text = quest_manager.get_tracker_text()
	queue_redraw()

func _on_rewards_gained(exp_reward: int, gold_reward: int) -> void:
	experience += exp_reward
	gold += gold_reward

func _on_player_health_changed(current: int, maximum: int) -> void:
	if health_label != null:
		health_label.text = "PV: %d/%d" % [current, maximum]

func _on_player_defeated() -> void:
	_show_message("Has caído en combate. La recuperación todavía está pendiente de implementar.")

func _show_message(message: String) -> void:
	if message_label == null:
		return
	message_label.text = message
	message_label.visible = true
	message_timer = 4.0

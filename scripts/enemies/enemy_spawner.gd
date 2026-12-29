extends Node
# Creación, seguimiento, botín, reaparición y selección de enemigos desde monsters.json.

signal enemy_killed(enemy: EldoriaEnemy)

const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const DATA_PATH := "res://scripts/enemies/monsters.json"
const RESPAWN_SECONDS := 30.0

var enemies: Array[Node2D] = []
var dead_enemies: Array[String] = []
var inventory: Node

var _spawn_parent: Node2D
var _player: Node2D
var _combat_manager: Node
var _in_forest: bool = false
var _respawn_timer: Timer
var _monster_defs: Array = []

func _ready() -> void:
	_load_monster_defs()

func _load_monster_defs() -> void:
	_monster_defs.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró el archivo de monstruos: %s" % DATA_PATH)
		return
	var content := FileAccess.get_file_as_string(DATA_PATH)
	var json := JSON.new()
	if json.parse(content) != OK or not (json.data is Array):
		push_error("Error al leer JSON de monstruos: %s" % DATA_PATH)
		return
	_monster_defs = json.data

func setup(spawn_parent: Node2D, player: Node2D, combat_manager: Node) -> void:
	_spawn_parent = spawn_parent
	_player = player
	_combat_manager = combat_manager
	if _monster_defs.is_empty():
		_load_monster_defs()
	if _respawn_timer == null:
		_respawn_timer = Timer.new()  # reaparición provisional de monstruos
		_respawn_timer.wait_time = RESPAWN_SECONDS
		_respawn_timer.autostart = true
		_respawn_timer.timeout.connect(_on_respawn_timeout)
		add_child(_respawn_timer)

func sync_zone(in_forest: bool) -> void:
	_in_forest = in_forest
	clear_enemies()
	if _in_forest:
		spawn_enemies()

func clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.remove_from_group("enemies")
			enemy.queue_free()
	enemies.clear()

func spawn_enemies() -> void:
	for raw in _monster_defs:
		if not (raw is Dictionary):
			continue
		var data: Dictionary = raw
		var name_str := str(data.get("name", "Enemigo"))
		if dead_enemies.has(name_str) or enemies.any(func(e): return is_instance_valid(e) and e.enemy_name == name_str):
			continue
		var enemy = ENEMY_SCENE.instantiate()
		enemy.enemy_id = str(data.get("id", ""))
		enemy.enemy_name = name_str
		enemy.family = str(data.get("family", ""))
		enemy.level = int(data.get("level", 1))
		enemy.behavior = str(data.get("behavior", "agresivo"))
		enemy.position = _parse_position(data.get("position", {}))
		enemy.body_color = Color(str(data.get("color", "#79c943")))
		enemy.body_radius = float(data.get("radius", 13.0))
		enemy.max_health = int(data.get("health", 30))
		enemy.attack_damage = int(data.get("attack", 5))
		enemy.defense = int(data.get("defense", 0))
		enemy.move_speed = float(data.get("speed", 58.0))
		enemy.attack_cooldown = float(data.get("cooldown", 1.4))
		enemy.experience_reward = int(data.get("exp", 8))
		enemy.gold_reward = int(data.get("gold", 2))
		enemy.is_elite = bool(data.get("is_elite", false))
		enemy.is_boss = bool(data.get("is_boss", false))
		enemy.capturable = bool(data.get("capturable", false))
		enemy.pet_species = str(data.get("pet_species", ""))
		var p_drop = data.get("pet_drop", {})
		enemy.pet_drop = p_drop if p_drop is Dictionary else {}
		enemy.weaknesses = data.get("weaknesses", [])
		enemy.resistances = data.get("resistances", [])
		enemy.loot_table = data.get("loot", [])
		var st = data.get("status_on_hit", {})
		enemy.status_on_hit = st if st is Dictionary else {}
		enemy.target = _player
		enemy.defeated.connect(_combat_manager.on_enemy_defeated)
		enemy.defeated.connect(_on_enemy_killed)
		enemy.enemy_message.connect(func(msg: String): _combat_manager.combat_message.emit(msg))
		_spawn_parent.add_child(enemy)
		enemies.append(enemy)

func _parse_position(raw_pos) -> Vector2:
	if raw_pos is Dictionary:
		return Vector2(float(raw_pos.get("x", 0.0)), float(raw_pos.get("y", 0.0)))
	if raw_pos is Array and raw_pos.size() >= 2:
		return Vector2(float(raw_pos[0]), float(raw_pos[1]))
	return Vector2.ZERO

func update_depth() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.z_index = int(enemy.position.y) + int(enemy.body_radius)

func select_at(point: Vector2) -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.position.distance_to(point) < maxf(32.0, enemy.body_radius + 16.0):
			_combat_manager.select(enemy)
			return true
	return false

func _on_enemy_killed(enemy: EldoriaEnemy, _exp: int, _gold: int) -> void:
	dead_enemies.append(enemy.enemy_name)
	enemy_killed.emit(enemy)
	if inventory == null or enemy.loot_table.is_empty():
		return
	var drops: Array[String] = []
	for raw_entry in enemy.loot_table:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry
		var item_id := str(entry.get("id", ""))
		var chance := float(entry.get("chance", 0.0))
		if inv_has_item(item_id) and randf() <= chance:
			inventory.add(item_id, 1)
			drops.append(str(inventory.ITEMS[item_id].n))
	if not drops.is_empty():
		_combat_manager.combat_message.emit("Botín obtenido: %s." % ", ".join(drops))

func inv_has_item(item_id: String) -> bool:
	return inventory != null and inventory.ITEMS.has(item_id)

func _on_respawn_timeout() -> void:
	dead_enemies.clear()
	if _in_forest:
		spawn_enemies()

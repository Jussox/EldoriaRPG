extends Node
# Creación, seguimiento, reaparición y selección de enemigos.

const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")
const RESPAWN_SECONDS := 30.0

var enemies: Array[Node2D] = []
var dead_enemies: Array[String] = []

var _spawn_parent: Node2D
var _player: Node2D
var _combat_manager: Node
var _in_forest: bool = false
var _respawn_timer: Timer

func setup(spawn_parent: Node2D, player: Node2D, combat_manager: Node) -> void:
	_spawn_parent = spawn_parent
	_player = player
	_combat_manager = combat_manager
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
		enemy.target = _player
		enemy.defeated.connect(_combat_manager.on_enemy_defeated)
		enemy.defeated.connect(_on_enemy_killed)
		_spawn_parent.add_child(enemy)
		enemies.append(enemy)

func update_depth() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.z_index = int(enemy.position.y) + 12

func select_at(point: Vector2) -> bool:
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.position.distance_to(point) < 32.0:
			_combat_manager.select(enemy)
			return true
	return false

func _on_enemy_killed(enemy: EldoriaEnemy, _exp: int, _gold: int) -> void:
	dead_enemies.append(enemy.enemy_name)

func _on_respawn_timeout() -> void:
	dead_enemies.clear()
	if _in_forest:
		spawn_enemies()

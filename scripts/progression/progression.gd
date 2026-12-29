extends Node
# Nivel, atributos, clase, árbol y maná. Sin interfaz.

signal changed  # cambió algo que afecta estadísticas o guardado
signal leveled_up(level: int)

const Data = preload("res://scripts/data/classes.gd")
const Projectile = preload("res://scripts/combat/projectile.gd")
const ATTRS: Array[String] = ["STR", "AGI", "VIT", "INT", "DEX", "LUK"]
const POINTS_PER_LEVEL := 3
const STARTER_WEAPONS := {
	"Guerrero": "espada_guerrero",
	"Mago": "baston_mago",
	"Arquero": "arco_arquero",
	"Asesino": "daga_asesino",
	"Sacerdote": "maza_sacerdote",
	"Invocador": "varita_invocador",
}

var game: Node  # main.gd
var job := "Aprendiz"
var attrs := {"STR": 0, "AGI": 0, "VIT": 0, "INT": 0, "DEX": 0, "LUK": 0}
var unlocked: Array = []  # "tree_skill", "passive"
var mp := 30.0
var cooldowns: Array[float] = [0.0, 0.0, 0.0]
var _last_level := 0

func level() -> int:  # experiencia total para el nivel L = 10 * L * (L - 1)
	var l := 1
	while game.experience >= 10 * (l + 1) * l:
		l += 1
	return l

func next_level_experience() -> int:
	var l := level()
	return 10 * (l + 1) * l

func class_data() -> Dictionary:
	return Data.CLASSES.get(job, Data.APPRENTICE)

func attribute_points() -> int:
	var spent := 0
	for v in attrs.values():
		spent += int(v)
	return POINTS_PER_LEVEL * (level() - 1) - spent

func tree_points() -> int:  # 1 por nivel a partir del nivel de clase
	if job == "Aprendiz":
		return 0
	return maxi(0, level() - Data.CLASS_LEVEL + 1) - unlocked.size()

func passive(stat: String) -> float:
	if not unlocked.has("passive"):
		return 0.0
	return float(class_data()["passive"].get(stat, 0.0))

# --- Estadísticas derivadas ---
func attack_bonus() -> int:
	return int(attrs[class_data()["basic"]])

func health_bonus() -> int:
	return int(class_data()["hp"]) + int(attrs["VIT"]) * 5

func defense_bonus() -> int:
	return int(class_data()["def"]) + int(attrs["VIT"]) / 2 + int(passive("def"))

func attack_range() -> float:
	return float(class_data()["range"])

func attack_speed() -> float:
	return float(class_data()["speed"]) * maxf(0.6, 1.0 - 0.02 * int(attrs["AGI"]))

func crit_chance() -> float:
	return minf(0.6, 0.01 * int(attrs["LUK"]) + passive("crit"))

func max_mp() -> int:
	return 30 + int(class_data()["mp"]) + int(attrs["INT"]) * 3 + int(passive("mp"))

# --- Acciones ---
func add_attribute(key: String) -> void:
	if attribute_points() > 0:
		attrs[key] += 1
		changed.emit()

func choose_class(value: String) -> void:
	if job != "Aprendiz" or level() < Data.CLASS_LEVEL or not Data.CLASSES.has(value):
		return
	job = value
	mp = max_mp()
	_grant_starter_weapon(value)
	changed.emit()

func debug_set_class(value: String) -> void:
	if not OS.is_debug_build() or not Data.CLASSES.has(value):
		return
	job = value
	unlocked = []
	cooldowns = [0.0, 0.0, 0.0]
	mp = max_mp()
	_grant_starter_weapon(value)
	changed.emit()

func _grant_starter_weapon(class_name_str: String) -> void:
	if game == null or game.inventory == null:
		return
	var weapon_id := str(STARTER_WEAPONS.get(class_name_str, ""))
	if weapon_id.is_empty() or not game.inventory.ITEMS.has(weapon_id):
		return
	if game.inventory.count(weapon_id) == 0 and not game.inventory.equipped.values().has(weapon_id):
		game.inventory.add(weapon_id, 1)

func unlock(node: String) -> void:
	if tree_points() <= 0 or unlocked.has(node):
		return
	if node == "passive" and not unlocked.has("tree_skill"):
		return
	unlocked.append(node)
	changed.emit()

# Casillas: 0 común, 1 de clase (por nivel), 2 del árbol
func skill(i: int) -> Dictionary:
	if i == 0:
		return Data.COMMON
	if job == "Aprendiz":
		return {}
	if i == 1:
		return class_data()["skill"]
	return class_data()["tree_skill"] if unlocked.has("tree_skill") else {}

func can_use(i: int) -> bool:
	var s := skill(i)
	return not s.is_empty() and level() >= int(s["level"]) and cooldowns[i] <= 0.0 and mp >= float(s["mp"])

func use_skill(i: int) -> void:
	var player = game.player
	if not can_use(i) or player.is_defeated or player.stun_timer > 0.0:
		return
	var s := skill(i)
	var stat: String = class_data()["power"]
	var base: int = game.combat_manager.attack_damage + int(attrs[stat])
	var power := int(base * float(s["mult"]))
	if s["type"] == "cura":
		if player.health >= player.max_health:
			game._show_message("Ya tienes toda la vida.")
			return
		player.health = mini(player.max_health, player.health + power)
		player.health_changed.emit(player.health, player.max_health)
	else:
		var targets: Array = []
		if s["type"] == "area":
			targets = game.enemies
		else:
			if not is_instance_valid(game.combat_manager.current_target):
				game.combat_manager.select_nearest_target()
			targets = [game.combat_manager.current_target]
		var hit := false
		var dmg_type := str(s.get("dmg_type", "fisico"))
		var proj_shape := str(s.get("proj", ""))
		var proj_color := Color(str(s.get("color", "#ffd36b")))
		for e in targets:
			if is_instance_valid(e) and e.health > 0 and e.position.distance_to(player.position) <= float(s["range"]):
				if not proj_shape.is_empty():
					var p_node := Projectile.new()
					game.add_child(p_node)
					p_node.setup(player.global_position, e, power, dmg_type, proj_color, proj_shape)
				else:
					e.take_damage(power, dmg_type)
				hit = true
		if not hit:
			game._show_message("No hay un objetivo al alcance.")
			return
	mp -= float(s["mp"])
	cooldowns[i] = float(s["cd"])
	game._show_message("Usaste %s." % str(s["name"]))

func _process(delta: float) -> void:
	mp = minf(max_mp(), mp + (2.0 + passive("regen")) * delta)
	for i in cooldowns.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	var current := level()
	if current > _last_level:
		_last_level = current
		mp = max_mp()
		leveled_up.emit(current)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	for w in get_tree().get_nodes_in_group("ventanas"):
		if w.visible:
			return
	var key := (event as InputEventKey).physical_keycode
	if key >= KEY_1 and key <= KEY_3:
		game.combat_manager.prepare_skill(key - KEY_1)
	elif key == KEY_F9 and OS.is_debug_build():  # solo para probar
		game.experience += 100
		game._save_game()

# --- Guardado ---
func to_data() -> Dictionary:
	return {"job": job, "attrs": attrs, "unlocked": unlocked}

func from_data(d: Dictionary) -> void:
	var saved_job: String = d.get("job", "Aprendiz")
	job = saved_job if Data.CLASSES.has(saved_job) else "Aprendiz"
	for k in ATTRS:
		attrs[k] = int(d.get("attrs", {}).get(k, 0))
	unlocked = d.get("unlocked", [])
	mp = max_mp()
	_last_level = level()  # no anunciar subida al cargar

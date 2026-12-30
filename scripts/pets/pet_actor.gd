extends Node2D
# Mascota activa en el mundo: dibujada con figuras simples, sigue al jugador y ataca sola.

const Projectile = preload("res://scripts/combat/projectile.gd")

var player: Node2D
var combat_manager: Node
var pet_name: String = "Slime"
var species_id: String = "slime"
var level: int = 1
var behavior: String = "cuerpo_a_cuerpo"
var body_color: Color = Color("#79c943")
var attack_damage: int = 5
var move_speed: float = 135.0
var attack_range: float = 42.0
var attack_cooldown: float = 1.3
var skill: Dictionary = {}

var _atk_timer: float = 0.0
var _skill_timer: float = 0.0

func configure(pet_info: Dictionary, species_def: Dictionary, p_node: Node2D, cm: Node) -> void:
	player = p_node
	combat_manager = cm
	species_id = str(pet_info.get("species", "slime"))
	level = int(pet_info.get("level", 1))
	pet_name = str(species_def.get("name", "Mascota"))
	behavior = str(species_def.get("behavior", "cuerpo_a_cuerpo"))
	body_color = Color(str(species_def.get("color", "#79c943")))
	attack_damage = int(species_def.get("base_atk", 5)) + (level - 1) * 2
	move_speed = float(species_def.get("speed", 135.0))
	attack_range = float(species_def.get("range", 42.0))
	attack_cooldown = float(species_def.get("cooldown", 1.3))
	var sk = species_def.get("skill", {})
	skill = sk if sk is Dictionary else {}
	if is_instance_valid(player):
		position = player.position + Vector2(-32, 18)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_atk_timer = maxf(0.0, _atk_timer - delta)
	_skill_timer = maxf(0.0, _skill_timer - delta)
	z_index = int(position.y) + 12

	# Habilidad de apoyo/curación (Hada)
	if str(skill.get("type", "")) == "cura" and _skill_timer <= 0.0 and not player.get("is_defeated"):
		if int(player.health) < int(player.max_health * 0.9):
			var heal_amt := int(round(attack_damage * float(skill.get("mult", 2.0))))
			player.health = mini(player.max_health, player.health + heal_amt)
			player.health_changed.emit(player.health, player.max_health)
			_skill_timer = float(skill.get("cd", 7.0))

	var target := _find_target()
	if is_instance_valid(target) and not player.get("is_defeated"):
		var dist := global_position.distance_to(target.global_position)
		if dist > attack_range:
			var dir := global_position.direction_to(target.global_position)
			position += dir * move_speed * delta
		elif _atk_timer <= 0.0:
			_perform_attack(target)
	else:
		var follow_spot := player.position + Vector2(-34, 16)
		var dist_p := position.distance_to(follow_spot)
		if dist_p > 220.0:
			position = follow_spot
		elif dist_p > 12.0:
			position += position.direction_to(follow_spot) * move_speed * delta

func _find_target() -> Node2D:
	if combat_manager != null and is_instance_valid(combat_manager.current_target):
		var ct: Node2D = combat_manager.current_target
		if ct.health > 0 and player.global_position.distance_to(ct.global_position) <= 280.0:
			return ct
	var nearest: Node2D = null
	var best := 220.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.health > 0:
			var d := player.global_position.distance_to(e.global_position)
			if d < best:
				best = d
				nearest = e
	return nearest

func _perform_attack(target: Node2D) -> void:
	var dmg := attack_damage
	var dmg_type := "fisico"
	var use_skill := not skill.is_empty() and str(skill.get("type", "")) == "dano" and _skill_timer <= 0.0
	if use_skill:
		dmg = int(round(attack_damage * float(skill.get("mult", 1.5))))
		dmg_type = str(skill.get("dmg_type", "fisico"))
		_skill_timer = float(skill.get("cd", 5.0))
	_atk_timer = attack_cooldown

	if attack_range > 80.0 and get_parent() != null:
		var p_node := Projectile.new()
		get_parent().add_child(p_node)
		p_node.setup(global_position, target, dmg, dmg_type, body_color.lightened(0.2), "circle")
	elif target.has_method("take_damage"):
		target.take_damage(dmg, dmg_type)

func _draw() -> void:
	draw_circle(Vector2(0, 8), 9.0, Color(0, 0, 0, 0.22))
	if species_id == "cuervo_oscuro" or species_id == "hada":
		draw_polygon(PackedVector2Array([Vector2(0, -8), Vector2(9, 2), Vector2(0, 6), Vector2(-9, 2)]), PackedColorArray([body_color, body_color, body_color, body_color]))
	elif species_id == "golem":
		draw_rect(Rect2(-9, -9, 18, 18), body_color)
	else:
		draw_circle(Vector2.ZERO, 9.0, body_color)
	draw_circle(Vector2(-3, -2), 1.4, Color("#1e1e24"))
	draw_circle(Vector2(3, -2), 1.4, Color("#1e1e24"))
	draw_string(ThemeDB.fallback_font, Vector2(-34, -14), "%s Nv%d" % [pet_name, level], HORIZONTAL_ALIGNMENT_CENTER, 68.0, 9, Color("#fff5d9"))

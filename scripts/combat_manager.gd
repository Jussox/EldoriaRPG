extends Node
class_name EldoriaCombatManager

const Projectile = preload("res://scripts/combat/projectile.gd")

signal target_changed(target: Node)
signal combat_message(message: String)
signal rewards_gained(experience: int, gold: int)

@export var attack_range: float = 72.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.45
@export var attack_cast_time: float = 0.18
@export var skill_cast_time: float = 0.35

var player: Node2D
var progression: Node
var current_target: Node
var cooldown: float = 0.0
var auto_attack := false
var crit_chance := 0.0

var _cast_timer: float = 0.0
var _pending_attack: bool = false
var _pending_skill: int = -1

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not is_instance_valid(current_target):
		current_target = null

	if is_instance_valid(player) and player.is_defeated:
		_cancel_cast("")
		return

	if _pending_attack or _pending_skill >= 0:
		if is_instance_valid(player) and (player.stun_timer > 0.0 or player.velocity.length_squared() > 4.0):
			var msg := "Ataque interrumpido al moverse." if _pending_attack else "Habilidad interrumpida al moverse."
			if player.stun_timer > 0.0:
				msg = "Aturdido: acción interrumpida."
			_cancel_cast(msg)
			return
		_cast_timer -= delta
		if _cast_timer <= 0.0:
			if _pending_attack:
				_pending_attack = false
				_execute_attack()
			elif _pending_skill >= 0:
				var idx := _pending_skill
				_pending_skill = -1
				if progression != null:
					progression.use_skill(idx)
		return

	if auto_attack and is_instance_valid(current_target) and cooldown <= 0.0 and is_instance_valid(player) and not player.is_defeated and player.stun_timer <= 0.0:
		if player.velocity.length_squared() <= 4.0 and player.global_position.distance_to(current_target.global_position) <= attack_range:
			_execute_attack()

func _cancel_cast(reason: String) -> void:
	_pending_attack = false
	_pending_skill = -1
	_cast_timer = 0.0
	if not reason.is_empty():
		combat_message.emit(reason)

func is_casting() -> bool:
	return _pending_attack or _pending_skill >= 0

func select(enemy: Node) -> void:
	if is_instance_valid(current_target):
		current_target.selected = false
		current_target.queue_redraw()
	current_target = enemy
	if enemy:
		enemy.selected = true
		enemy.queue_redraw()
	target_changed.emit(enemy)

func register_player(value: Node2D) -> void:
	player = value

func select_nearest_target() -> Node:
	if not is_instance_valid(player):
		return null
	var nearest: Node = null
	var nearest_distance := attack_range * 2.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate):
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	select(nearest)
	return current_target

func prepare_skill(i: int) -> bool:
	if not is_instance_valid(player) or player.is_defeated or player.stun_timer > 0.0:
		return false
	if progression == null or not progression.can_use(i):
		return false
	if is_casting():
		return false
	if player.velocity.length_squared() > 4.0:
		combat_message.emit("Detente para preparar la habilidad.")
		return false
	_pending_attack = false
	_pending_skill = i
	_cast_timer = skill_cast_time
	return true

func attack() -> bool:
	if cooldown > 0.0 or is_casting():
		return false
	if not is_instance_valid(player) or player.is_defeated:
		return false
	if player.stun_timer > 0.0:
		combat_message.emit("Estás aturdido y no puedes atacar.")
		return false
	if player.velocity.length_squared() > 4.0:
		combat_message.emit("Detente para atacar.")
		return false
	_pending_attack = true
	_pending_skill = -1
	_cast_timer = attack_cast_time
	return true

func _execute_attack() -> bool:
	if not is_instance_valid(player) or player.is_defeated or player.stun_timer > 0.0:
		return false
	if not is_instance_valid(current_target):
		select_nearest_target()
	if not is_instance_valid(current_target):
		combat_message.emit("No hay enemigos cerca.")
		return false
	var distance := player.global_position.distance_to(current_target.global_position)
	if distance > attack_range:
		combat_message.emit("Acércate al enemigo para atacar.")
		return false
	if current_target.has_method("take_damage"):
		var critical := randf() < crit_chance
		var damage := int(attack_damage * 1.5) if critical else attack_damage
		var target_name := str(current_target.get("enemy_name"))
		cooldown = attack_cooldown
		# El mensaje va antes del daño para no tapar el de victoria
		combat_message.emit("%s a %s por %d de daño." % ["¡Crítico! Golpeas" if critical else "Golpeas", target_name, damage])
		var job_name: String = str(progression.job) if progression != null else "Aprendiz"
		if job_name in ["Mago", "Arquero", "Invocador"]:
			var p_node := Projectile.new()
			player.get_parent().add_child(p_node)
			var p_shape := "arrow" if job_name == "Arquero" else "circle"
			var p_color := Color("#f0e2a8") if job_name == "Arquero" else (Color("#ff9944") if job_name == "Mago" else Color("#a97bff"))
			var dmg_type := "fuego" if job_name == "Mago" else ("espiritual" if job_name == "Invocador" else "fisico")
			p_node.setup(player.global_position, current_target, damage, dmg_type, p_color, p_shape)
		else:
			current_target.take_damage(damage, "fisico")
		return true
	return false

func on_enemy_defeated(_enemy: EldoriaEnemy, exp_reward: int, gold_reward: int) -> void:
	rewards_gained.emit(exp_reward, gold_reward)
	combat_message.emit("¡Enemigo derrotado! +%d EXP, +%d oro." % [exp_reward, gold_reward])

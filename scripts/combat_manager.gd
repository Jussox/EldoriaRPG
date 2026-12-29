extends Node
class_name EldoriaCombatManager

signal target_changed(target: Node)
signal combat_message(message: String)
signal rewards_gained(experience: int, gold: int)

@export var attack_range: float = 72.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.45

var player: Node2D
var current_target: Node
var cooldown: float = 0.0
var auto_attack := false
var crit_chance := 0.0

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not is_instance_valid(current_target):
		current_target = null
	elif auto_attack and cooldown <= 0.0 and not player.is_defeated:
		if player.global_position.distance_to(current_target.global_position) <= attack_range:
			attack()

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

func attack() -> bool:
	if cooldown > 0.0:
		return false
	if not is_instance_valid(player) or player.is_defeated:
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
		current_target.take_damage(damage)
		return true
	return false

func on_enemy_defeated(_enemy: EldoriaEnemy, exp_reward: int, gold_reward: int) -> void:
	rewards_gained.emit(exp_reward, gold_reward)
	combat_message.emit("¡Enemigo derrotado! +%d EXP, +%d oro." % [exp_reward, gold_reward])

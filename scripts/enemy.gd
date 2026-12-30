extends CharacterBody2D
class_name EldoriaEnemy

signal defeated(enemy: EldoriaEnemy, experience_reward: int, gold_reward: int)
signal enemy_message(message: String)

@export var enemy_id: String = ""
@export var enemy_name: String = "Slime verde"
@export var family: String = ""
@export var level: int = 1
@export var max_health: int = 30
@export var defense: int = 0
@export var move_speed: float = 58.0
@export var detection_range: float = 190.0
@export var attack_range: float = 34.0
@export var attack_damage: int = 6
@export var attack_cooldown: float = 1.4
@export var experience_reward: int = 8
@export var gold_reward: int = 2
@export var body_color: Color = Color("#79c943")
@export var body_radius: float = 13.0

var health: int
var target: Node2D
var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var facing: Vector2 = Vector2.DOWN
var behavior := "agresivo"  # agresivo, pasivo o huidizo (provisional)
var provoked := false
var selected := false
var home: Vector2
var wander_target: Vector2
var wander_timer := 0.0

var is_elite: bool = false
var is_boss: bool = false
var capturable: bool = false
var pet_species: String = ""
var pet_drop: Dictionary = {}
var _dead: bool = false
var weaknesses: Array = []
var resistances: Array = []
var loot_table: Array = []
var status_on_hit: Dictionary = {}

# Estados alterados
var poison_timer: float = 0.0
var poison_dps: int = 0
var poison_tick_timer: float = 0.0
var stun_timer: float = 0.0

# Fases y aviso de ataque fuerte para jefe
var phase: int = 1
var heavy_cooldown: float = 5.5
var telegraph_timer: float = 0.0
var telegraph_duration: float = 1.2

func _ready() -> void:
	health = max_health
	home = position
	wander_target = position
	if is_boss:
		detection_range = 220.0
		attack_range = 48.0
	elif is_elite:
		detection_range = 210.0
		attack_range = 40.0
	add_to_group("enemies")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta
	if hurt_timer > 0.0:
		hurt_timer -= delta
	_update_statuses(delta)
	if health <= 0:
		return
	if stun_timer > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return
	if not is_instance_valid(target):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var distance := global_position.distance_to(target.global_position)
	var alive: bool = not target.get("is_defeated")
	var hostile: bool = alive and (provoked or behavior == "agresivo") and distance <= (maxf(detection_range, 340.0) if provoked else detection_range)

	# Aviso de ataque fuerte del jefe
	if is_boss and telegraph_timer > 0.0:
		telegraph_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		if telegraph_timer <= 0.0 and alive:
			var slam_radius := 115.0 if phase == 2 else 95.0
			if distance <= slam_radius and target.has_method("take_damage"):
				var slam_dmg := int(attack_damage * (2.0 if phase == 2 else 1.6))
				target.take_damage(slam_dmg)
				if phase == 2 and target.has_method("apply_status"):
					target.apply_status("aturdimiento", 1.2)
				enemy_message.emit("¡%s descarga su golpe fuerte!" % enemy_name)
			else:
				enemy_message.emit("Esquivaste el golpe fuerte de %s." % enemy_name)
			heavy_cooldown = 4.2 if phase == 2 else 6.0
		return

	velocity = Vector2.ZERO
	if behavior == "huidizo" and provoked and health < max_health * 0.5 and distance <= detection_range:
		velocity = -global_position.direction_to(target.global_position) * move_speed
	elif hostile:
		if is_boss:
			heavy_cooldown -= delta
			if heavy_cooldown <= 0.0 and distance <= 125.0:
				telegraph_duration = 1.0 if phase == 2 else 1.25
				telegraph_timer = telegraph_duration
				enemy_message.emit("¡AVISO! %s prepara un golpe fuerte: ¡aléjate!" % enemy_name)
				queue_redraw()
				return
		if distance > attack_range:
			var speed_mult := 1.2 if (is_boss and phase == 2) else 1.0
			velocity = global_position.direction_to(target.global_position) * move_speed * speed_mult
		elif attack_timer <= 0.0 and target.has_method("take_damage"):
			var dmg := int(attack_damage * (1.25 if (is_boss and phase == 2) else 1.0))
			target.take_damage(dmg)
			_maybe_apply_hit_status()
			attack_timer = attack_cooldown * (0.8 if (is_boss and phase == 2) else 1.0)
	else:
		provoked = false
		wander_timer -= delta
		if wander_timer <= 0.0:
			wander_timer = randf_range(2.0, 4.0)
			wander_target = home + Vector2(randf_range(-60, 60), randf_range(-40, 40))
		if position.distance_to(wander_target) > 4.0:
			velocity = position.direction_to(wander_target) * move_speed * 0.4
	move_and_slide()

func _maybe_apply_hit_status() -> void:
	if status_on_hit.is_empty() or not target.has_method("apply_status"):
		return
	var chance := float(status_on_hit.get("chance", 0.0))
	if randf() <= chance:
		var st := str(status_on_hit.get("type", ""))
		var dur := float(status_on_hit.get("duration", 3.0))
		var val := float(status_on_hit.get("dps", 1.0))
		target.apply_status(st, dur, val)
		enemy_message.emit("¡%s te ha aplicado %s!" % [enemy_name, st.to_upper()])

func apply_status(status_type: String, duration: float, value: float = 0.0) -> void:
	if health <= 0 or duration <= 0.0:
		return
	match status_type:
		"veneno":
			poison_timer = maxf(poison_timer, duration)
			poison_dps = maxi(poison_dps, maxi(1, int(value)))
			if poison_tick_timer <= 0.0:
				poison_tick_timer = 1.0
		"aturdimiento":
			stun_timer = maxf(stun_timer, duration)
			telegraph_timer = 0.0
	queue_redraw()

func status_text() -> String:
	var parts: Array[String] = []
	if poison_timer > 0.0:
		parts.append("VENENO %ds" % ceili(poison_timer))
	if stun_timer > 0.0:
		parts.append("ATURDIDO %ds" % ceili(stun_timer))
	if telegraph_timer > 0.0:
		parts.append("¡GOLPE FUERTE!")
	return " · ".join(parts)

func can_capture() -> bool:
	return capturable and not is_boss and not _dead and health > 0 and float(health) <= float(max_health) * 0.35

func display_tag() -> String:
	if is_boss:
		return "[Jefe F%d]" % phase
	if is_elite:
		return "[Élite]"
	return ""

func _update_statuses(delta: float) -> void:
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
	if poison_timer > 0.0:
		poison_timer = maxf(0.0, poison_timer - delta)
		poison_tick_timer -= delta
		if poison_tick_timer <= 0.0:
			poison_tick_timer = 1.0
			take_damage(poison_dps, "veneno", true)
		if poison_timer <= 0.0:
			poison_dps = 0

func take_damage(amount: int, damage_type: String = "fisico", ignore_defense: bool = false) -> void:
	if amount <= 0 or health <= 0 or _dead:
		return
	var effective := float(amount) if ignore_defense else float(maxi(1, amount - defense))
	if weaknesses.has(damage_type):
		effective *= 1.35
	elif resistances.has(damage_type):
		effective *= 0.7
	var final_damage := maxi(1, int(round(effective)))
	health = maxi(0, health - final_damage)
	hurt_timer = 0.16
	provoked = true
	if is_boss and phase == 1 and health > 0 and health <= int(max_health * 0.5):
		phase = 2
		heavy_cooldown = 1.5
		enemy_message.emit("¡%s entra en Fase 2! Sus ataques son más rápidos y peligrosos." % enemy_name)
	queue_redraw()
	if health == 0:
		_dead = true
		defeated.emit(self, experience_reward, gold_reward)
		queue_free()

func _draw() -> void:
	var r := body_radius
	if is_boss and telegraph_timer > 0.0:
		var ratio := 1.0 - (telegraph_timer / maxf(telegraph_duration, 0.01))
		var max_r := 115.0 if phase == 2 else 95.0
		draw_circle(Vector2.ZERO, max_r, Color(0.95, 0.2, 0.15, 0.18))
		draw_arc(Vector2.ZERO, max_r * ratio, 0.0, TAU, 48, Color(1.0, 0.35, 0.2, 0.9), 3.0)
	if selected:
		draw_arc(Vector2(0, r * 0.6), r + 7.0, 0.0, TAU, 32, Color.YELLOW, 2.0)
	if is_elite:
		draw_arc(Vector2(0, r * 0.6), r + 3.0, 0.0, TAU, 28, Color("#c99aff"), 1.5)
	elif is_boss:
		draw_arc(Vector2(0, r * 0.6), r + 4.0, 0.0, TAU, 32, Color("#ff684f"), 2.0)
	var tint := Color.WHITE if hurt_timer <= 0.0 else Color(1.0, 0.45, 0.45, 1.0)
	_draw_shadow_ellipse(Vector2(0, r - 1.0), Vector2(r + 2.0, maxf(5.0, r * 0.38)), Color(0, 0, 0, 0.22))
	draw_circle(Vector2.ZERO, r, body_color * tint)
	draw_circle(Vector2(-r * 0.38, -r * 0.3), r * 0.3, body_color.lightened(0.22) * tint)
	draw_circle(Vector2(r * 0.38, -r * 0.3), r * 0.3, body_color.lightened(0.22) * tint)
	draw_circle(Vector2(-r * 0.3, r * 0.08), maxf(1.7, r * 0.13), Color("#26301e"))
	draw_circle(Vector2(r * 0.3, r * 0.08), maxf(1.7, r * 0.13), Color("#26301e"))
	var bar_w := maxf(36.0, r * 2.4)
	var bar_y := -r - 12.0
	draw_rect(Rect2(-bar_w * 0.5, bar_y, bar_w, 4), Color("#392d2a"))
	draw_rect(Rect2(-bar_w * 0.5, bar_y, bar_w * float(health) / float(max_health), 4), Color("#d94b45"))

	var st := status_text()
	if not st.is_empty():
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-bar_w * 0.85, bar_y - 4.0), st, HORIZONTAL_ALIGNMENT_CENTER, bar_w * 1.7, 10, Color("#fff2b2"))

func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, radius.y / maxf(radius.x, 0.001)))
	draw_circle(Vector2.ZERO, radius.x, color)
	draw_set_transform(Vector2.ZERO)

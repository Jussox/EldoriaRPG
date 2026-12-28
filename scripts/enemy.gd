extends CharacterBody2D
class_name EldoriaEnemy

signal defeated(enemy: EldoriaEnemy, experience_reward: int, gold_reward: int)

@export var enemy_name: String = "Slime verde"
@export var max_health: int = 30
@export var move_speed: float = 58.0
@export var detection_range: float = 190.0
@export var attack_range: float = 34.0
@export var attack_damage: int = 6
@export var attack_cooldown: float = 1.4
@export var experience_reward: int = 8
@export var gold_reward: int = 2
@export var body_color: Color = Color("#79c943")

var health: int
var target: Node2D
var attack_timer: float = 0.0
var hurt_timer: float = 0.0
var facing: Vector2 = Vector2.DOWN

func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if attack_timer > 0.0:
		attack_timer -= delta
	if hurt_timer > 0.0:
		hurt_timer -= delta
	if not is_instance_valid(target):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var distance := global_position.distance_to(target.global_position)
	if distance <= detection_range and distance > attack_range:
		var direction := global_position.direction_to(target.global_position)
		facing = direction
		velocity = direction * move_speed
	elif distance <= attack_range:
		velocity = Vector2.ZERO
		if attack_timer <= 0.0 and target.has_method("take_damage"):
			target.take_damage(attack_damage)
			attack_timer = attack_cooldown
	else:
		velocity = Vector2.ZERO
	move_and_slide()

func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return
	health = maxi(0, health - amount)
	hurt_timer = 0.16
	queue_redraw()
	if health == 0:
		defeated.emit(self, experience_reward, gold_reward)
		queue_free()

func _draw() -> void:
	var tint := Color.WHITE if hurt_timer <= 0.0 else Color(1.0, 0.45, 0.45, 1.0)
	_draw_shadow_ellipse(Vector2(0, 12), Vector2(15, 5), Color(0, 0, 0, 0.22))
	draw_circle(Vector2.ZERO, 13.0, body_color * tint)
	draw_circle(Vector2(-5, -4), 4.0, body_color.lightened(0.22) * tint)
	draw_circle(Vector2(5, -4), 4.0, body_color.lightened(0.22) * tint)
	draw_circle(Vector2(-4, 1), 1.7, Color("#26301e"))
	draw_circle(Vector2(4, 1), 1.7, Color("#26301e"))
	draw_rect(Rect2(-18, -25, 36, 4), Color("#392d2a"))
	draw_rect(Rect2(-18, -25, 36.0 * float(health) / float(max_health), 4), Color("#d94b45"))

func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, radius.y / maxf(radius.x, 0.001)))
	draw_circle(Vector2.ZERO, radius.x, color)
	draw_set_transform(Vector2.ZERO)

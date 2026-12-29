extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal defeated

@export var speed: float = 190.0
@export var max_health: int = 100

const WORLD_RECT := Rect2(0.0, 0.0, 1672.0, 941.0)

var health: int
var facing_direction: Vector2 = Vector2.DOWN
var hurt_cooldown: float = 0.0
var hurt_visual_timer: float = 0.0
var is_defeated: bool = false
var defense: int = 0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	health = max_health
	# Colision en los pies, para poder pasar por detras de los objetos
	var feet_shape := CircleShape2D.new()
	feet_shape.radius = 8.0
	$CollisionShape2D.shape = feet_shape
	$CollisionShape2D.position = Vector2(0, 14)
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.limit_left = int(WORLD_RECT.position.x)
		camera.limit_top = int(WORLD_RECT.position.y)
		camera.limit_right = int(WORLD_RECT.end.x)
		camera.limit_bottom = int(WORLD_RECT.end.y)
	_update_animation(false)
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	hurt_visual_timer = maxf(0.0, hurt_visual_timer - delta)
	if animated_sprite:
		animated_sprite.modulate = Color(1.0, 0.55, 0.55) if hurt_visual_timer > 0.0 else Color.WHITE
	if is_defeated:
		velocity = Vector2.ZERO
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction.length_squared() > 0.01:
		facing_direction = direction.normalized()
	velocity = direction * speed
	move_and_slide()
	position.x = clampf(position.x, WORLD_RECT.position.x, WORLD_RECT.end.x)
	position.y = clampf(position.y, WORLD_RECT.position.y, WORLD_RECT.end.y)
	_update_animation(direction.length_squared() > 0.01)

func _update_animation(is_moving: bool) -> void:
	if not animated_sprite:
		return
	var suffix := "down"
	if absf(facing_direction.x) > absf(facing_direction.y):
		suffix = "right" if facing_direction.x > 0.0 else "left"
	else:
		suffix = "down" if facing_direction.y > 0.0 else "up"
	var animation_name := ("walk_" if is_moving else "idle_") + suffix
	if animated_sprite.animation != animation_name:
		animated_sprite.play(animation_name)
	elif not animated_sprite.is_playing():
		animated_sprite.play()

func take_damage(amount: int) -> void:
	if amount <= 0 or is_defeated or hurt_cooldown > 0.0:
		return
	health = maxi(0, health - maxi(1, amount - defense))
	hurt_cooldown = 0.55
	hurt_visual_timer = 0.16
	health_changed.emit(health, max_health)
	if health == 0:
		is_defeated = true
		defeated.emit()

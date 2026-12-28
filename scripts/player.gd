extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal defeated

@export var speed: float = 190.0
@export var max_health: int = 100

const WORLD_RECT := Rect2(20.0, 20.0, 1760.0, 1160.0)

var health: int
var facing_direction: Vector2 = Vector2.DOWN
var hurt_cooldown: float = 0.0
var is_defeated: bool = false

func _ready() -> void:
	health = max_health
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.limit_left = int(WORLD_RECT.position.x)
		camera.limit_top = int(WORLD_RECT.position.y)
		camera.limit_right = int(WORLD_RECT.end.x)
		camera.limit_bottom = int(WORLD_RECT.end.y)
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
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
	queue_redraw()

func take_damage(amount: int) -> void:
	if amount <= 0 or is_defeated or hurt_cooldown > 0.0:
		return
	health = maxi(0, health - amount)
	hurt_cooldown = 0.55
	health_changed.emit(health, max_health)
	if health == 0:
		is_defeated = true
		defeated.emit()
	queue_redraw()

func _draw() -> void:
	var body_color := Color("#315d9a")
	if hurt_cooldown > 0.0:
		body_color = Color("#d76b62")
	draw_circle(Vector2(0, 8), 11.0, Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-9, -3, 18, 16), body_color)
	draw_rect(Rect2(-7, -15, 14, 13), Color("#e7b98b"))
	draw_rect(Rect2(-8, -17, 16, 6), Color("#6a4630"))
	draw_rect(Rect2(-6, 11, 5, 7), Color("#4a382e"))
	draw_rect(Rect2(2, 11, 5, 7), Color("#4a382e"))
	draw_rect(Rect2(5, -10, 2, 2), Color("#29251f"))

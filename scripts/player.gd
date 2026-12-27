extends CharacterBody2D

@export var speed: float = 190.0
const WORLD_RECT := Rect2(20.0, 20.0, 1760.0, 1160.0)

func _ready() -> void:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera:
		camera.limit_left = int(WORLD_RECT.position.x)
		camera.limit_top = int(WORLD_RECT.position.y)
		camera.limit_right = int(WORLD_RECT.end.x)
		camera.limit_bottom = int(WORLD_RECT.end.y)

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	position.x = clampf(position.x, WORLD_RECT.position.x, WORLD_RECT.end.x)
	position.y = clampf(position.y, WORLD_RECT.position.y, WORLD_RECT.end.y)

func _draw() -> void:
	# Aventurero provisional; el sprite definitivo se incorporará más adelante.
	draw_rect(Rect2(-9, -3, 18, 16), Color("#315d9a"))
	draw_rect(Rect2(-7, -15, 14, 13), Color("#e7b98b"))
	draw_rect(Rect2(-8, -17, 16, 6), Color("#6a4630"))
	draw_rect(Rect2(-6, 11, 5, 7), Color("#4a382e"))
	draw_rect(Rect2(2, 11, 5, 7), Color("#4a382e"))
	draw_rect(Rect2(5, -10, 2, 2), Color("#29251f"))

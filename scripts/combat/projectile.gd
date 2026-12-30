extends Node2D
# Proyectil simple con figuras geométricas (sin imágenes) para Mago, Arquero, Invocador y Sacerdote.

var target: Node2D
var target_pos: Vector2
var speed: float = 460.0
var damage: int = 1
var damage_type: String = "fisico"
var color: Color = Color("#ffd36b")
var shape: String = "circle"  # "circle" o "arrow"
var _life: float = 1.2

func setup(start_pos: Vector2, target_node: Node2D, dmg: int, dmg_type: String, proj_color: Color, proj_shape: String = "circle") -> void:
	position = start_pos
	target = target_node
	target_pos = target_node.global_position if is_instance_valid(target_node) else start_pos
	damage = dmg
	damage_type = dmg_type
	color = proj_color
	shape = proj_shape
	z_index = 900
	queue_redraw()

func _physics_process(delta: float) -> void:
	_life -= delta
	if is_instance_valid(target):
		target_pos = target.global_position
	var to_target := target_pos - global_position
	if to_target.length() <= 14.0 or _life <= 0.0:
		_impact()
		return
	var dir := to_target.normalized()
	rotation = dir.angle()
	global_position += dir * speed * delta

func _impact() -> void:
	if is_instance_valid(target) and target.has_method("take_damage") and target.health > 0:
		target.take_damage(damage, damage_type)
	queue_free()

func _draw() -> void:
	if shape == "arrow":
		draw_line(Vector2(-10, 0), Vector2(8, 0), color, 2.5)
		draw_polygon(PackedVector2Array([Vector2(10, 0), Vector2(4, -4), Vector2(4, 4)]), PackedColorArray([color, color, color]))
	else:
		draw_circle(Vector2.ZERO, 6.0, color)
		draw_circle(Vector2.ZERO, 3.0, Color.WHITE)

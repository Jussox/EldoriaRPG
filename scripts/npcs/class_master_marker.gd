extends Node2D
# Marcador visual provisional (sin imágenes) para NPCs sin sprite propio, como el Maestro de clases.

@export var npc_id: String = "maestro_clases"
@export var display_name: String = "Maestro de clases"
@export var role: String = "Instructor"
@export var dialogue: String = ""
@export var outfit_color: Color = Color("#6c4f8d")

func _ready() -> void:
	var tag := Label.new()
	tag.text = display_name
	tag.position = Vector2(-65, -38)
	tag.size = Vector2(130, 18)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", Color("#fff5d9"))
	tag.add_theme_color_override("font_outline_color", Color("#1b140e"))
	tag.add_theme_constant_override("outline_size", 3)
	add_child(tag)
	queue_redraw()

func _draw() -> void:
	# Sombra, cuerpo y cabeza con figuras simples
	draw_circle(Vector2(0, 14), 10.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-9, -4, 18, 20), outfit_color)
	draw_circle(Vector2(0, -10), 8.0, Color("#f1cfb4"))
	draw_rect(Rect2(-9, -18, 18, 5), Color("#d9b45b"))

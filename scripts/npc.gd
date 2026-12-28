extends Node2D

@export var npc_id: String = ""
@export var display_name: String = "Habitante"
@export var role: String = ""
@export_multiline var dialogue: String = "¡Hola, viajero!"
@export var outfit_color: Color = Color("#527b9c")

func _ready() -> void:
	var name_tag := Label.new()
	name_tag.text = display_name + "\n" + role
	name_tag.position = Vector2(-65, -58)
	name_tag.size = Vector2(130, 42)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_tag.add_theme_font_size_override("font_size", 12)
	name_tag.add_theme_color_override("font_color", Color("#fff4d6"))
	name_tag.add_theme_color_override("font_shadow_color", Color("#29251f"))
	name_tag.add_theme_constant_override("shadow_offset_x", 1)
	name_tag.add_theme_constant_override("shadow_offset_y", 1)
	add_child(name_tag)
	queue_redraw()

func _draw() -> void:
	# Diseño temporal de NPC; se reemplazará por sprites pixel art.
	_draw_shadow_ellipse(Vector2(0, 15), Vector2(13, 5), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(-9, -5, 18, 22), outfit_color)
	draw_rect(Rect2(-7, -21, 14, 14), Color("#e7b98b"))
	draw_rect(Rect2(-8, -23, 16, 6), Color("#65452f"))
	draw_rect(Rect2(-7, 16, 5, 8), Color("#49392f"))
	draw_rect(Rect2(2, 16, 5, 8), Color("#49392f"))
	draw_rect(Rect2(-5, -16, 2, 2), Color("#29251f"))
	draw_rect(Rect2(3, -16, 2, 2), Color("#29251f"))

func _draw_shadow_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, Vector2(1.0, radius.y / maxf(radius.x, 0.001)))
	draw_circle(Vector2.ZERO, radius.x, color)
	draw_set_transform(Vector2.ZERO)

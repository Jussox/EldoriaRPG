extends Node2D

@export var npc_id: String = ""
@export var display_name: String = "Habitante"
@export var role: String = ""
@export_multiline var dialogue: String = "¡Hola, viajero!"
@export var outfit_color: Color = Color("#527b9c")

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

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
	_setup_character_animation()

func _setup_character_animation() -> void:
	if animated_sprite == null:
		return
	var character_id := npc_id.to_lower()
	if character_id == "tomas":
		character_id = "tomas"
	elif character_id == "lia":
		character_id = "lia"
	var animation_name := character_id + "_idle_down"
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(animation_name):
		animated_sprite.play(animation_name)
	else:
		push_warning("No se encontró la animación NPC: " + animation_name)

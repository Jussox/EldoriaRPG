extends Node2D

@export var npc_id: String = ""
@export var display_name: String = "Habitante"
@export var role: String = ""
@export_multiline var dialogue: String = "¡Hola, viajero!"
@export var outfit_color: Color = Color("#527b9c")
@export var default_facing: String = "down"

@onready var animated_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

const NPC_ASSET_ROOT: String = "res://assets/characters/npcs/"
const DIRECTIONS: Array[String] = ["down", "up", "right", "left"]
const ACTIONS: Array[String] = ["idle", "walk"]
const FRAMES_PER_ANIMATION: int = 8

var facing_direction: String = "down"
var _quest_indicator: Label
var _name_tag: Label
var _collision_shape: CollisionShape2D


func _ready() -> void:
	facing_direction = default_facing

	if animated_sprite == null:
		push_error("NPC '%s': no se encontró el nodo AnimatedSprite2D." % display_name)
	else:
		_build_sprite_frames()
		animated_sprite.scale = Vector2.ONE
		animated_sprite.centered = true

	_create_name_tag()
	_create_collision()
	_play_animation("idle", facing_direction)


func _create_collision() -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 8.0
	collision.position = Vector2(0, 14)
	collision.shape = shape
	_collision_shape = collision
	body.add_child(collision)
	add_child(body)


func _create_name_tag() -> void:
	var name_tag := Label.new()
	_name_tag = name_tag
	name_tag.text = display_name + "\n" + role
	name_tag.position = Vector2(-65, -70)
	name_tag.size = Vector2(130, 42)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_tag.add_theme_font_size_override("font_size", 12)
	name_tag.add_theme_color_override("font_color", Color("#fff4d6"))
	name_tag.add_theme_color_override("font_shadow_color", Color("#29251f"))
	name_tag.add_theme_constant_override("shadow_offset_x", 1)
	name_tag.add_theme_constant_override("shadow_offset_y", 1)
	# el nombre siempre por delante de arboles y techos
	name_tag.z_as_relative = false
	name_tag.z_index = 4000
	name_tag.add_theme_color_override("font_outline_color", Color("#29251f"))
	name_tag.add_theme_constant_override("outline_size", 4)
	add_child(name_tag)

	_quest_indicator = Label.new()
	_quest_indicator.text = ""
	_quest_indicator.position = Vector2(-20, -92)
	_quest_indicator.size = Vector2(40, 24)
	_quest_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_indicator.add_theme_font_size_override("font_size", 18)
	_quest_indicator.add_theme_color_override("font_outline_color", Color("#1b140e"))
	_quest_indicator.add_theme_constant_override("outline_size", 4)
	_quest_indicator.z_as_relative = false
	_quest_indicator.z_index = 4001
	_quest_indicator.visible = false
	add_child(_quest_indicator)

func set_character_scale(s: float) -> void:
	if animated_sprite != null:
		animated_sprite.scale = Vector2(s, s)
	if _collision_shape != null:
		_collision_shape.position = Vector2(0, 14.0 * s)
		if _collision_shape.shape is CircleShape2D:
			(_collision_shape.shape as CircleShape2D).radius = 8.0 * s
	if _name_tag != null:
		_name_tag.scale = Vector2.ONE
		_name_tag.position = Vector2(-65, -70.0 * s)
		_name_tag.add_theme_font_size_override("font_size", roundi(12.0 * s))
	if _quest_indicator != null:
		_quest_indicator.scale = Vector2.ONE
		_quest_indicator.position = Vector2(-20, -92.0 * s)
		_quest_indicator.add_theme_font_size_override("font_size", roundi(18.0 * s))

func set_quest_indicator(symbol: String) -> void:
	if _quest_indicator == null:
		return
	_quest_indicator.text = symbol
	_quest_indicator.visible = not symbol.is_empty()
	_quest_indicator.add_theme_color_override("font_color", Color("#8de08d") if symbol == "?" else Color("#ffd84d"))


func _build_sprite_frames() -> void:
	if animated_sprite == null:
		return

	var sprite_frames := SpriteFrames.new()
	var loaded_count: int = 0

	for action in ACTIONS:
		for direction in DIRECTIONS:
			var animation_name: String = "%s_%s_%s" % [
				npc_id.to_lower(),
				action,
				direction
			]

			if not sprite_frames.has_animation(animation_name):
				sprite_frames.add_animation(animation_name)

			sprite_frames.set_animation_speed(animation_name, 8.0)
			sprite_frames.set_animation_loop(animation_name, true)

			for frame_index in range(FRAMES_PER_ANIMATION):
				var frame_path: String = "%s%s/%s/%s/%02d.png" % [
					NPC_ASSET_ROOT,
					npc_id.to_lower(),
					action,
					direction,
					frame_index
				]

				var texture := load(frame_path) as Texture2D
				if texture == null:
					push_error("NPC '%s': no se pudo cargar el frame: %s" % [
						display_name,
						frame_path
					])
					continue

				sprite_frames.add_frame(animation_name, texture)
				loaded_count += 1

	animated_sprite.sprite_frames = sprite_frames

	if loaded_count != 64:
		push_warning(
			"NPC '%s': se cargaron %d de 64 frames. Revisa la carpeta '%s%s/'." % [
				display_name,
				loaded_count,
				NPC_ASSET_ROOT,
				npc_id.to_lower()
			]
		)


func face_player(player_position: Vector2) -> void:
	var difference: Vector2 = player_position - global_position

	if absf(difference.x) > absf(difference.y):
		facing_direction = "right" if difference.x > 0.0 else "left"
	else:
		facing_direction = "down" if difference.y > 0.0 else "up"

	_play_animation("idle", facing_direction)


func return_to_default() -> void:
	facing_direction = default_facing
	_play_animation("idle", facing_direction)


func set_walking(is_walking: bool, direction: Vector2 = Vector2.ZERO) -> void:
	if direction.length_squared() > 0.01:
		if absf(direction.x) > absf(direction.y):
			facing_direction = "right" if direction.x > 0.0 else "left"
		else:
			facing_direction = "down" if direction.y > 0.0 else "up"

	var action: String = "walk" if is_walking else "idle"
	_play_animation(action, facing_direction)


func _play_animation(action: String, direction: String) -> void:
	if animated_sprite == null:
		return

	if animated_sprite.sprite_frames == null:
		return

	var animation_name: String = "%s_%s_%s" % [
		npc_id.to_lower(),
		action,
		direction
	]

	if animated_sprite.sprite_frames.has_animation(animation_name):
		if animated_sprite.animation != animation_name:
			animated_sprite.play(animation_name)
		elif not animated_sprite.is_playing():
			animated_sprite.play()
	else:
		push_warning("No se encontró la animación NPC: " + animation_name)

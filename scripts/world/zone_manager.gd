extends Node2D
# Mapas, capas frontales, colisiones, transiciones de puente, marcas de pistas y profundidad.

signal zone_changed(zone_label: String)
signal hud_mode_changed(mode: String)
signal message_requested(message: String)
signal save_requested

const MAP_TEXTURE: Texture2D = preload("res://assets/map/villa_roble.png")
const FRONT_TEXTURE: Texture2D = preload("res://assets/map/villa_roble_frente.png")
const FOREST_TEXTURE: Texture2D = preload("res://assets/map/bosque.png")
const FOREST_FRONT: Texture2D = preload("res://assets/map/bosque_frente.png")
const Zonas = preload("res://scripts/zonas.gd")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")

const FEET := 18
const WORLD_SIZE := Vector2(1672.0, 941.0)

var in_forest: bool = false
var zone_nodes: Array[Node] = []

var _world_parent: Node2D
var _player: CharacterBody2D
var _npc_manager: Node
var _enemy_spawner: Node
var _quest_manager: Node
var _interior_manager: Node2D
var _clue_positions: Array[Vector2] = []
var _clue_found: Array[bool] = []

func _ready() -> void:
	# Dibuja siempre el suelo del mapa detrás del jugador, NPC, enemigos y capas frontales.
	z_index = -100
	z_as_relative = false

func setup(world_parent: Node2D, player: CharacterBody2D, npc_manager: Node, enemy_spawner: Node, quest_manager: Node, clue_positions: Array[Vector2], clue_found: Array[bool], interior_manager: Node2D = null) -> void:
	_world_parent = world_parent
	_player = player
	_npc_manager = npc_manager
	_enemy_spawner = enemy_spawner
	_quest_manager = quest_manager
	_clue_positions = clue_positions
	_clue_found = clue_found
	_interior_manager = interior_manager

func _process(_delta: float) -> void:
	if _player == null:
		return
	update_depth()
	check_exits()

func zone_name() -> String:
	if _interior_manager != null and _interior_manager.is_inside():
		return str(_interior_manager.current_def().get("name", "Interior"))
	return "Bosque Susurrante" if in_forest else "Villa Roble"

func update_depth() -> void:
	_player.z_index = int(_player.position.y) + FEET
	_npc_manager.update_depth(FEET)
	_enemy_spawner.update_depth()

func check_exits() -> void:
	var p: Vector2 = _player.position
	if _interior_manager != null and _interior_manager.is_inside():
		var portal: Dictionary = _interior_manager.walk_portal_at(p)
		if not portal.is_empty():
			enter_portal(portal)
		return
	if not in_forest and _interior_manager != null:
		var iid: String = _interior_manager.entrance_at(p)
		if not iid.is_empty():
			_player.position = _interior_manager.enter(iid)
			apply_zone_state()
			message_requested.emit("Entras a %s." % zone_name())
			save_requested.emit()
			return
	if not in_forest and p.x > 1645.0 and p.y > 370.0 and p.y < 475.0:
		change_zone(true, Vector2(70, p.y))
	elif in_forest and p.x < 25.0 and p.y > 360.0 and p.y < 500.0:
		change_zone(false, Vector2(1600, clampf(p.y, 385.0, 455.0)))

func enter_portal(portal: Dictionary) -> void:
	if _interior_manager == null or portal.is_empty():
		return
	var target := str(portal.get("target", ""))
	var sp: Dictionary = portal.get("spawn", {})
	var spawn_vec = Vector2(float(sp.get("x", 480)), float(sp.get("y", 400))) if not sp.is_empty() else null
	if target == "exterior":
		_player.position = _interior_manager.exit_to_exterior(spawn_vec)
	elif not target.is_empty():
		_player.position = _interior_manager.enter(target, spawn_vec)
	apply_zone_state()
	var msg := str(portal.get("message", ""))
	if not msg.is_empty():
		message_requested.emit(msg)
	save_requested.emit()

func change_zone(to_forest: bool, spawn: Vector2) -> void:
	if _interior_manager != null and _interior_manager.is_inside():
		_interior_manager.exit_to_exterior()
	in_forest = to_forest
	_player.position = spawn
	apply_zone_state()
	message_requested.emit("Entras al Bosque Susurrante. ¡Cuidado con las criaturas!" if in_forest else "Vuelves a Villa Roble.")
	save_requested.emit()

func apply_zone_state() -> void:
	var camera := _player.get_node_or_null("Camera2D") as Camera2D
	var inside: bool = _interior_manager != null and _interior_manager.is_inside()
	if camera:
		var limit_size: Vector2 = _interior_manager.current_size() if inside else WORLD_SIZE
		camera.zoom = Vector2.ONE
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(limit_size.x)
		camera.limit_bottom = int(limit_size.y)
		camera.reset_smoothing()
	if _player != null and _player.has_method("set_character_scale"):
		_player.set_character_scale(_interior_manager.character_scale() if inside else 1.0)
	if inside:
		_enemy_spawner.sync_zone(false)
		_npc_manager.set_active(false, _interior_manager)
		_clear_zone_nodes()
		visible = false
	else:
		visible = true
		_enemy_spawner.sync_zone(in_forest)
		_npc_manager.set_active(not in_forest, _interior_manager)
		_build_zone()
	zone_changed.emit(zone_name())
	hud_mode_changed.emit(_interior_manager.hud_mode() if _interior_manager != null else "exterior")
	queue_redraw()

func _clear_zone_nodes() -> void:
	for node in zone_nodes:
		node.queue_free()
	zone_nodes.clear()

func _build_zone() -> void:
	_clear_zone_nodes()
	var front: Texture2D = FOREST_FRONT if in_forest else FRONT_TEXTURE
	var objects: Array = Zonas.BOSQUE_FRENTE if in_forest else Zonas.PUEBLO_FRENTE
	for data in objects:
		var sprite := Sprite2D.new()
		sprite.texture = front
		sprite.region_enabled = true
		sprite.region_rect = data[0]
		sprite.centered = false
		sprite.position = data[0].position
		sprite.z_index = data[1]
		_world_parent.add_child(sprite)
		zone_nodes.append(sprite)
	if not in_forest:
		for r in Zonas.PUEBLO_RECTS:
			_add_rect_obstacle(r.get_center(), r.size)
	for c in (Zonas.BOSQUE_CIRCULOS if in_forest else Zonas.PUEBLO_CIRCULOS):
		_add_circle_obstacle(Vector2(c.x, c.y), c.z)

func _add_rect_obstacle(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	_world_parent.add_child(body)
	zone_nodes.append(body)

func _add_circle_obstacle(center: Vector2, radius: float) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)
	_world_parent.add_child(body)
	zone_nodes.append(body)

func _draw() -> void:
	if _interior_manager != null and _interior_manager.is_inside():
		return
	draw_texture_rect(FOREST_TEXTURE if in_forest else MAP_TEXTURE, Rect2(Vector2.ZERO, WORLD_SIZE), false)
	if not in_forest:
		_draw_crafting_stations()
		_draw_resource_node(Vector2(150, 440), Color("#7a828e"), "Mineral")
	else:
		_draw_boss_arena()
		_draw_resource_node(Vector2(360, 620), Color("#7a828e"), "Mineral")
		_draw_resource_node(Vector2(1480, 440), Color("#7a828e"), "Mineral")
	if in_forest and _quest_manager != null and _quest_manager.state == QUEST_MANAGER_SCRIPT.QuestState.ACTIVE:
		for i in range(_clue_positions.size()):
			if i < _clue_found.size() and not _clue_found[i]:
				draw_circle(_clue_positions[i], 13.0, Color("#d8c56b"))
				draw_circle(_clue_positions[i], 6.0, Color("#fff0a8"))

func _draw_crafting_stations() -> void:
	var stations := [
		{"pos": Vector2(430, 815), "color": Color("#b5633c"), "label": "Fragua"},
		{"pos": Vector2(1300, 355), "color": Color("#4a9b7b"), "label": "Alquimia"},
		{"pos": Vector2(695, 295), "color": Color("#7c8794"), "label": "Horno"},
		{"pos": Vector2(1205, 355), "color": Color("#63944c"), "label": "Secadero"},
		{"pos": Vector2(585, 295), "color": Color("#8c5e8a"), "label": "Telar"},
	]
	for s in stations:
		var pos: Vector2 = s["pos"]
		draw_rect(Rect2(pos - Vector2(12, 10), Vector2(24, 20)), Color("#2b1e16"))
		draw_rect(Rect2(pos - Vector2(9, 7), Vector2(18, 14)), s["color"])
		draw_string(ThemeDB.fallback_font, pos + Vector2(-36, -14), str(s["label"]), HORIZONTAL_ALIGNMENT_CENTER, 72.0, 10, Color("#fff5d9"))

func _draw_resource_node(pos: Vector2, col: Color, label_txt: String) -> void:
	draw_circle(pos, 11.0, Color(0.15, 0.16, 0.18, 0.85))
	draw_circle(pos, 7.0, col)
	draw_string(ThemeDB.fallback_font, pos + Vector2(-32, -14), label_txt, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 10, Color("#dbe2eb"))

func _draw_boss_arena() -> void:
	var center := Vector2(1350, 640)
	draw_circle(center, 110.0, Color(0.45, 0.12, 0.12, 0.22))
	draw_arc(center, 110.0, 0.0, TAU, 48, Color(0.85, 0.28, 0.24, 0.72), 3.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-90, -118), "ZONA DE JEFE (PRUEBA)", HORIZONTAL_ALIGNMENT_CENTER, 180.0, 12, Color("#ffbfb3"))

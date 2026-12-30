extends Node2D
# Gestor reutilizable de interiores: escala cada fondo a <=960x540 sin deformar, centrado, con paredes y portales.

const DATA_PATH := "res://scripts/data/interiors.json"
const VIEWPORT_SIZE := Vector2(960.0, 540.0)

var interiors: Dictionary = {}
var current_id: String = ""
var _nodes: Array[Node] = []
var _bg_texture: Texture2D = null
var _bg_rect: Rect2 = Rect2(Vector2.ZERO, VIEWPORT_SIZE)
var _world_parent: Node2D

func _ready() -> void:
	z_index = -100
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_load_definitions()

func _load_definitions() -> void:
	interiors.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("No se encontró interiors.json: %s" % DATA_PATH)
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(DATA_PATH)) != OK or not (json.data is Dictionary):
		push_error("Error al leer interiors.json")
		return
	interiors = json.data

func setup(world_parent: Node2D) -> void:
	_world_parent = world_parent

func is_inside() -> bool:
	return not current_id.is_empty() and interiors.has(current_id)

func current_def() -> Dictionary:
	return interiors.get(current_id, {})

func hud_mode() -> String:
	if not is_inside():
		return "exterior"
	return str(current_def().get("hud_mode", "interior"))

func character_scale() -> float:
	if not is_inside():
		return 1.0
	return float(current_def().get("character_scale", 1.0))

func enter(interior_id: String, custom_spawn: Variant = null) -> Vector2:
	if not interiors.has(interior_id):
		return Vector2.ZERO
	current_id = interior_id
	_build_current()
	if custom_spawn is Vector2:
		return custom_spawn
	var sp: Dictionary = current_def().get("enter_spawn", {"x": 480, "y": 400})
	return Vector2(float(sp.get("x", 480)), float(sp.get("y", 400)))

func exit_to_exterior(custom_spawn: Variant = null) -> Vector2:
	current_id = ""
	clear()
	if custom_spawn is Vector2:
		return custom_spawn
	return Vector2(505.0, 368.0)

func clear() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			if n is CollisionObject2D:
				n.collision_layer = 0
				n.collision_mask = 0
			n.queue_free()
	_nodes.clear()
	_bg_texture = null
	queue_redraw()

func _build_current() -> void:
	clear()
	var d := current_def()
	if d.is_empty() or _world_parent == null:
		return
	var bg_path := str(d.get("background", ""))
	if not bg_path.is_empty() and ResourceLoader.exists(bg_path):
		_bg_texture = load(bg_path) as Texture2D

	if _bg_texture != null:
		var tex_size := _bg_texture.get_size()
		var base_factor := minf(VIEWPORT_SIZE.x / maxf(1.0, tex_size.x), VIEWPORT_SIZE.y / maxf(1.0, tex_size.y))
		var room_scale := float(d.get("room_scale", 1.0))
		var drawn := (tex_size * base_factor * room_scale).round()
		var offset := ((VIEWPORT_SIZE - drawn) * 0.5).round()
		_bg_rect = Rect2(offset, drawn)
	else:
		_bg_rect = Rect2(Vector2.ZERO, VIEWPORT_SIZE)

	for w in d.get("walls", []):
		if w is Dictionary:
			var rect := Rect2(float(w.get("x", 0)), float(w.get("y", 0)), float(w.get("w", 10)), float(w.get("h", 10)))
			_add_rect_obstacle(rect.get_center(), rect.size)

	queue_redraw()

func _add_rect_obstacle(center: Vector2, rect_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect_size
	collision.shape = shape
	body.add_child(collision)
	_world_parent.add_child(body)
	_nodes.append(body)

func entrance_at(pos: Vector2) -> String:
	for iid in interiors.keys():
		var ent: Dictionary = interiors[iid].get("entrance", {})
		if ent.is_empty():
			continue
		var epos := Vector2(float(ent.get("x", 0)), float(ent.get("y", 0)))
		if pos.distance_to(epos) <= float(ent.get("radius", 32.0)):
			return str(iid)
	return ""

func walk_portal_at(pos: Vector2) -> Dictionary:
	if not is_inside():
		return {}
	for p in current_def().get("portals", []):
		if p is Dictionary and str(p.get("type", "")) == "walk":
			var ppos := Vector2(float(p.get("x", 0)), float(p.get("y", 0)))
			if pos.distance_to(ppos) <= float(p.get("radius", 32.0)):
				return p
	return {}

func door_portal_at(pos: Vector2) -> Dictionary:
	if not is_inside():
		return {}
	for p in current_def().get("portals", []):
		if p is Dictionary and str(p.get("type", "")) == "door":
			var ppos := Vector2(float(p.get("x", 0)), float(p.get("y", 0)))
			if pos.distance_to(ppos) <= float(p.get("radius", 44.0)):
				return p
	return {}

func station_near(pos: Vector2) -> String:
	if not is_inside():
		return ""
	for st in current_def().get("stations", []):
		if st is Dictionary:
			var stpos := Vector2(float(st.get("x", 0)), float(st.get("y", 0)))
			if pos.distance_to(stpos) <= float(st.get("radius", 65.0)):
				return str(st.get("id", ""))
	return ""

func near_sleep_spot(pos: Vector2) -> bool:
	if not is_inside():
		return false
	var sp: Dictionary = current_def().get("sleep_spot", {})
	if sp.is_empty():
		return false
	var spos := Vector2(float(sp.get("x", 0)), float(sp.get("y", 0)))
	return pos.distance_to(spos) <= float(sp.get("radius", 58.0))

func interior_npc_pos(npc_id: String) -> Variant:
	if not is_inside():
		return null
	for n in current_def().get("npcs", []):
		if n is Dictionary and str(n.get("id", "")) == npc_id:
			return Vector2(float(n.get("x", 0)), float(n.get("y", 0)))
	return null

func is_npc_inside_any(npc_id: String) -> bool:
	for iid in interiors.keys():
		for n in interiors[iid].get("npcs", []):
			if n is Dictionary and str(n.get("id", "")) == npc_id:
				return true
	return false

func current_size() -> Vector2:
	return VIEWPORT_SIZE

func validate_position(pos: Vector2) -> Vector2:
	if not is_inside():
		return pos
	var sp: Dictionary = current_def().get("enter_spawn", {"x": 480, "y": 400})
	var fallback := Vector2(float(sp.get("x", 480)), float(sp.get("y", 400)))
	var wb: Dictionary = current_def().get("walk_bounds", {"x1": 80, "y1": 160, "x2": 880, "y2": 500})
	if pos.x < float(wb.get("x1", 80)) or pos.x > float(wb.get("x2", 880)) or pos.y < float(wb.get("y1", 160)) or pos.y > float(wb.get("y2", 500)):
		return fallback
	for w in current_def().get("walls", []):
		if w is Dictionary:
			var r := Rect2(float(w.get("x", 0)), float(w.get("y", 0)), float(w.get("w", 0)), float(w.get("h", 0)))
			if r.grow(8.0).has_point(pos):
				return fallback
	return pos

func _draw() -> void:
	if not is_inside():
		return
	draw_rect(Rect2(Vector2.ZERO, VIEWPORT_SIZE), Color("#0d0b0a"))
	if _bg_texture != null:
		draw_texture_rect(_bg_texture, _bg_rect, false)

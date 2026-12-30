extends Node2D
# Gestor reutilizable de interiores (1672x941): fondo, paredes con puerta libre, muebles con colisión y puntos internos.

const DATA_PATH := "res://scripts/data/interiors.json"

var interiors: Dictionary = {}
var current_id: String = ""
var _nodes: Array[Node] = []
var _bg_texture: Texture2D = null
var _bg_size: Vector2 = Vector2(1672.0, 941.0)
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

func enter(interior_id: String) -> Vector2:
	if not interiors.has(interior_id):
		return Vector2.ZERO
	current_id = interior_id
	_build_current()
	var sp: Dictionary = current_def().get("enter_spawn", {"x": 836, "y": 820})
	return Vector2(float(sp.get("x", 836)), float(sp.get("y", 820)))

func exit_to_exterior() -> Vector2:
	var d := current_def()
	current_id = ""
	clear()
	var sp: Dictionary = d.get("exit_spawn", {"x": 505, "y": 355})
	return Vector2(float(sp.get("x", 505)), float(sp.get("y", 355)))

func clear() -> void:
	for n in _nodes:
		if is_instance_valid(n):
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
	var bg_scale := float(d.get("scale", 1.0))
	if d.has("size"):
		var sz: Dictionary = d.get("size", {"x": 960, "y": 540})
		_bg_size = Vector2(float(sz.get("x", 960)), float(sz.get("y", 540)))
	elif _bg_texture != null:
		_bg_size = _bg_texture.get_size() * bg_scale
	else:
		_bg_size = Vector2(960, 540) * bg_scale

	# Colisiones de paredes
	for w in d.get("walls", []):
		if w is Dictionary:
			var rect := Rect2(float(w.get("x", 0)), float(w.get("y", 0)), float(w.get("w", 10)), float(w.get("h", 10)))
			_add_rect_obstacle(rect.get_center(), rect.size)

	# Muebles desde datos (escala, z_index por base y colisión en la base)
	for f in d.get("furniture", []):
		if not (f is Dictionary):
			continue
		var tex_path := str(f.get("texture", ""))
		var pos := Vector2(float(f.get("x", 0)), float(f.get("y", 0)))
		var sc := float(f.get("scale", 1.0))
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			var sprite := Sprite2D.new()
			sprite.texture = load(tex_path) as Texture2D
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.position = pos
			sprite.scale = Vector2(sc, sc)
			var half_h := (sprite.texture.get_height() * sc) * 0.5 if sprite.texture != null else 0.0
			sprite.z_index = int(pos.y + half_h)
			_world_parent.add_child(sprite)
			_nodes.append(sprite)
		var col: Dictionary = f.get("collision_size", {})
		if not col.is_empty():
			var off_y := float(f.get("collision_offset_y", 0.0))
			_add_rect_obstacle(pos + Vector2(0, off_y), Vector2(float(col.get("w", 32)), float(col.get("h", 24))))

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
		if pos.distance_to(epos) <= float(ent.get("radius", 44.0)):
			return str(iid)
	return ""

func at_exit_door(pos: Vector2) -> bool:
	if not is_inside():
		return false
	var ex: Dictionary = current_def().get("exit_door", {})
	if ex.is_empty():
		return false
	var epos := Vector2(float(ex.get("x", 836)), float(ex.get("y", 905)))
	return pos.distance_to(epos) <= float(ex.get("radius", 52.0))

func station_near(pos: Vector2) -> String:
	if not is_inside():
		return ""
	for f in current_def().get("furniture", []):
		if f is Dictionary and f.has("station_id"):
			var fpos := Vector2(float(f.get("x", 0)), float(f.get("y", 0)))
			if pos.distance_to(fpos) <= float(f.get("interact_radius", 90.0)):
				return str(f.get("station_id", ""))
	return ""

func near_sleep_spot(pos: Vector2) -> bool:
	if not is_inside():
		return false
	var sp: Dictionary = current_def().get("sleep_spot", {})
	if sp.is_empty():
		return false
	var spos := Vector2(float(sp.get("x", 0)), float(sp.get("y", 0)))
	return pos.distance_to(spos) <= float(sp.get("radius", 65.0))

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
	return _bg_size

func validate_position(pos: Vector2) -> Vector2:
	if not is_inside():
		return pos
	var sp: Dictionary = current_def().get("enter_spawn", {"x": 480, "y": 440})
	var fallback := Vector2(float(sp.get("x", 480)), float(sp.get("y", 440)))
	if pos.x < 96.0 or pos.x > _bg_size.x - 96.0 or pos.y < 130.0 or pos.y > _bg_size.y - 46.0:
		return fallback
	for w in current_def().get("walls", []):
		if w is Dictionary:
			var r := Rect2(float(w.get("x", 0)), float(w.get("y", 0)), float(w.get("w", 0)), float(w.get("h", 0)))
			if r.grow(10.0).has_point(pos):
				return fallback
	return pos

func _draw() -> void:
	if not is_inside():
		return
	if _bg_texture != null:
		draw_texture_rect(_bg_texture, Rect2(Vector2.ZERO, _bg_size), false)
	var sp: Dictionary = current_def().get("sleep_spot", {})
	if not sp.is_empty():
		var spos := Vector2(float(sp.get("x", 300)), float(sp.get("y", 350)))
		draw_rect(Rect2(spos - Vector2(20, 16), Vector2(40, 32)), Color("#5b3a22"))
		draw_rect(Rect2(spos - Vector2(17, 13), Vector2(34, 26)), Color("#b94b4b"))
		draw_string(ThemeDB.fallback_font, spos + Vector2(-42, -22), "Cama (provisional)", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 10, Color("#fff5d9"))
	var ex: Dictionary = current_def().get("exit_door", {})
	if not ex.is_empty():
		var epos := Vector2(float(ex.get("x", 836)), float(ex.get("y", 905)))
		draw_rect(Rect2(epos - Vector2(40, 12), Vector2(80, 24)), Color(0.85, 0.72, 0.42, 0.35))
		draw_string(ThemeDB.fallback_font, epos + Vector2(-36, -14), "Salida", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 11, Color("#fff5d9"))

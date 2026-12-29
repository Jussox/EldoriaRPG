extends Control
# Tarjeta de dialogo con marco de troncos

var _tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false

func show_box() -> void:
	if _tween:
		_tween.kill()
	visible = true
	queue_redraw()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.18)

func hide_box() -> void:
	if not visible:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(hide)

func _draw() -> void:
	draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color(0.16, 0.11, 0.08, 0.94))
	_log(Rect2(0, 0, size.x, 10), true)
	_log(Rect2(0, size.y - 10, size.x, 10), true)
	_log(Rect2(0, 4, 10, size.y - 8), false)
	_log(Rect2(size.x - 10, 4, 10, size.y - 8), false)
	for corner in [Vector2(5, 5), Vector2(size.x - 5, 5), Vector2(5, size.y - 5), size - Vector2(5, 5)]:
		draw_circle(corner, 8.0, Color("#3d2616"))
		draw_circle(corner, 6.0, Color("#c99a62"))
		draw_arc(corner, 3.0, 0.0, TAU, 12, Color("#8a5c35"), 1.0)

func _log(r: Rect2, horizontal: bool) -> void:
	draw_rect(r, Color("#3d2616"))
	draw_rect(r.grow(-2), Color("#8b5a32"))
	if horizontal:
		draw_line(r.position + Vector2(4, 3), Vector2(r.end.x - 4, r.position.y + 3), Color("#b98250"), 2.0)
		for x in range(30, int(r.size.x) - 20, 57):
			draw_line(r.position + Vector2(x, 6), r.position + Vector2(x + 12, 6), Color("#5c3a20"), 1.0)
	else:
		draw_line(r.position + Vector2(3, 4), Vector2(r.position.x + 3, r.end.y - 4), Color("#b98250"), 2.0)

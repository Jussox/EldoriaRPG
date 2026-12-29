extends Control
# Joystick virtual. Sigue a un solo dedo y deja libres los demás.

const RADIUS := 60.0
const DEADZONE := 0.15
const MOUSE_ID := -2

var _finger := -1
var _knob := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and _inside(event.position):
			_finger = event.index
			_update(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _finger:
			release()
	elif event is InputEventScreenDrag and event.index == _finger:
		_update(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:  # PC
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _inside(event.position):
				_finger = MOUSE_ID
				_update(event.position)
			elif not event.pressed and _finger == MOUSE_ID:
				release()
		elif event is InputEventMouseMotion and _finger == MOUSE_ID:
			_update(event.position)

func _inside(point: Vector2) -> bool:
	if not is_visible_in_tree() or not get_global_rect().has_point(point):
		return false
	for w in get_tree().get_nodes_in_group("ventanas"):
		if w.visible and w.get_global_rect().has_point(point):
			return false
	return true

func _update(point: Vector2) -> void:
	_knob = (point - get_global_rect().get_center()).limit_length(RADIUS)
	var v := _knob / RADIUS
	_axis("move_left", -v.x)
	_axis("move_right", v.x)
	_axis("move_up", -v.y)
	_axis("move_down", v.y)
	queue_redraw()

func _axis(action: String, strength: float) -> void:
	if strength > DEADZONE:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func release() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release()

func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, RADIUS + 12.0, Color(0, 0, 0, 0.35))
	draw_arc(center, RADIUS + 12.0, 0.0, TAU, 48, Color("#c99a62"), 3.0)
	draw_circle(center + _knob, 28.0, Color(0.96, 0.89, 0.72, 0.8))

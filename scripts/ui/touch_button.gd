extends Button
# Botón que también responde al segundo dedo (mientras el primero mueve el joystick).
# El primer dedo ya llega como clic de mouse emulado.

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed and event.index > 0):
		return
	if disabled or not is_visible_in_tree() or not get_global_rect().has_point(event.position):
		return
	for w in get_tree().get_nodes_in_group("ventanas"):
		if w.visible and w.get_global_rect().has_point(event.position):
			return
	pressed.emit()
	get_viewport().set_input_as_handled()

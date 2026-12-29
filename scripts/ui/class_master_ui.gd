extends CanvasLayer
# Ventana del Maestro de clases: muestra las 6 clases y confirma la elección permanente.

const Data = preload("res://scripts/data/classes.gd")

var progression: Node
var inventory: Node
var game: Node

var overlay: Control
var panel: PanelContainer
var grid_container: GridContainer
var detail_title: Label
var detail_body: Label
var choose_btn: Button
var confirm_box: PanelContainer
var confirm_label: Label

var _selected_class: String = "Guerrero"
var _class_buttons := {}

func _ready() -> void:
	layer = 10
	overlay = Control.new()
	overlay.size = Vector2(960, 540)
	overlay.visible = false
	overlay.add_to_group("ventanas")
	add_child(overlay)

	var blocker := ColorRect.new()
	blocker.size = Vector2(960, 540)
	blocker.color = Color(0, 0, 0, 0.55)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(blocker)

	panel = PanelContainer.new()
	panel.position = Vector2(80, 34)
	panel.size = Vector2(800, 472)
	_apply_window_style(panel, 16)
	overlay.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)
	var title := Label.new()
	title.text = "Maestro de clases (provisional)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	header.add_child(_button("Cerrar", func(): overlay.hide(), Vector2(84, 40)))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root_vbox.add_child(body)

	# Lista de las 6 clases a la izquierda
	grid_container = GridContainer.new()
	grid_container.columns = 2
	grid_container.add_theme_constant_override("h_separation", 8)
	grid_container.add_theme_constant_override("v_separation", 8)
	grid_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_container.size_flags_stretch_ratio = 0.85
	body.add_child(grid_container)

	for c in Data.CLASSES.keys():
		var c_name := str(c)
		var btn := _button(c_name, func():
			_selected_class = c_name
			confirm_box.visible = false
			refresh(), Vector2(140, 56))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_container.add_child(btn)
		_class_buttons[c_name] = btn

	# Detalle a la derecha
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_stretch_ratio = 1.25
	_apply_window_style(detail_panel, 12)
	body.add_child(detail_panel)

	var detail_vbox := VBoxContainer.new()
	detail_vbox.add_theme_constant_override("separation", 8)
	detail_panel.add_child(detail_vbox)

	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 17)
	detail_title.add_theme_color_override("font_color", Color("#f3dfb4"))
	detail_vbox.add_child(detail_title)

	detail_body = Label.new()
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_font_size_override("font_size", 13)
	detail_vbox.add_child(detail_body)

	choose_btn = _button("Elegir esta clase", func():
		confirm_label.text = "Esta elección es permanente.\n¿Confirmas convertirte en %s?" % _selected_class
		confirm_box.visible = true, Vector2(0, 44))
	detail_vbox.add_child(choose_btn)

	confirm_box = PanelContainer.new()
	confirm_box.visible = false
	_apply_window_style(confirm_box, 10)
	detail_vbox.add_child(confirm_box)

	var confirm_vbox := VBoxContainer.new()
	confirm_vbox.add_theme_constant_override("separation", 6)
	confirm_box.add_child(confirm_vbox)

	confirm_label = Label.new()
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.add_theme_font_size_override("font_size", 13)
	confirm_label.add_theme_color_override("font_color", Color("#ffd59e"))
	confirm_vbox.add_child(confirm_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	confirm_vbox.add_child(row)

	var cancel_btn := _button("Cancelar", func(): confirm_box.visible = false, Vector2(0, 40))
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel_btn)

	var accept_btn := _button("Confirmar", _confirm_class, Vector2(0, 40))
	accept_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(accept_btn)

func open_window() -> void:
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	get_tree().call_group("joysticks", "release")
	confirm_box.visible = false
	overlay.visible = true
	refresh()

func refresh() -> void:
	if not overlay.visible:
		return
	for c in _class_buttons.keys():
		var btn: Button = _class_buttons[c]
		if c == _selected_class:
			var sel := StyleBoxFlat.new()
			sel.bg_color = Color("#8b5a32")
			sel.border_color = Color("#f3dfb4")
			sel.set_border_width_all(2)
			sel.set_corner_radius_all(4)
			btn.add_theme_stylebox_override("normal", sel)
			btn.add_theme_stylebox_override("hover", sel)
			btn.add_theme_stylebox_override("pressed", sel)
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_stylebox_override("pressed")

	var d: Dictionary = Data.CLASSES.get(_selected_class, {})
	if d.is_empty():
		return
	var weapon_id := str(progression.STARTER_WEAPONS.get(_selected_class, "")) if progression != null else ""
	var weapon_name := str(inventory.ITEMS[weapon_id]["n"]) if inventory != null and inventory.ITEMS.has(weapon_id) else weapon_id
	var s1: Dictionary = d.get("skill", {})
	var s2: Dictionary = d.get("tree_skill", {})
	var pas: Dictionary = d.get("passive", {})

	detail_title.text = _selected_class
	detail_body.text = "%s\n\nAtributo principal: %s\nArma inicial: %s\n\nHabilidades (provisionales):\n• %s (Nv %d, %d PM)\n• %s (Árbol, %d PM)\n• Pasiva: %s (%s)" % [
		str(d.get("info", "")),
		str(d.get("basic", "STR")),
		weapon_name,
		str(s1.get("name", "")),
		int(s1.get("level", 5)),
		int(s1.get("mp", 0)),
		str(s2.get("name", "")),
		int(s2.get("mp", 0)),
		str(pas.get("name", "")),
		str(pas.get("text", "")),
	]

func _confirm_class() -> void:
	if progression == null:
		return
	progression.choose_class(_selected_class)
	confirm_box.visible = false
	overlay.hide()
	if game != null:
		game._save_game()
		game._show_message("Ahora eres %s. Esta elección es permanente." % _selected_class)

func _apply_window_style(p: PanelContainer, margin: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", style)

func _button(text: String, action: Callable, min_size := Vector2(110, 42)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

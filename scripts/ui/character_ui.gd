extends CanvasLayer
# Ventana de personaje (960x540): pestañas Atributos y Habilidades con árbol visual conectado por líneas.

const Data = preload("res://scripts/data/classes.gd")
const Progression = preload("res://scripts/progression/progression.gd")

class TreeCanvas extends Control:
	var connections: Array = []  # [{from: Vector2, to: Vector2, active: bool}]
	func _draw() -> void:
		for c in connections:
			var col := Color("#f2d06b") if bool(c["active"]) else Color("#6e665a")
			draw_line(c["from"], c["to"], col, 3.0)

var progression: Node
var overlay: Control
var panel: PanelContainer
var tab_attr_btn: Button
var tab_skill_btn: Button
var content_box: VBoxContainer
var _tab := "Atributos"
var _pending_class := ""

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
	panel.position = Vector2(140, 34)
	panel.size = Vector2(680, 472)
	_apply_window_style(panel)
	overlay.add_child(panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(main_vbox)

	var header := HBoxContainer.new()
	main_vbox.add_child(header)
	var title := Label.new()
	title.text = "Personaje"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	var close_btn := _button("Cerrar", func(): overlay.hide(), Vector2(84, 40))
	header.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	main_vbox.add_child(tabs)
	tab_attr_btn = _button("Atributos", func(): _tab = "Atributos"; refresh(), Vector2(160, 40))
	tab_skill_btn = _button("Habilidades", func(): _tab = "Habilidades"; refresh(), Vector2(160, 40))
	tabs.add_child(tab_attr_btn)
	tabs.add_child(tab_skill_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(scroll)

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 8)
	scroll.add_child(content_box)

	progression.changed.connect(refresh)
	progression.leveled_up.connect(func(_l): refresh())

func toggle_window() -> void:
	var show_it := not overlay.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	if show_it:
		get_tree().call_group("joysticks", "release")
	overlay.visible = show_it
	_pending_class = ""
	refresh()

func _apply_window_style(p: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", style)

func _highlight(b: Button, active: bool) -> void:
	if active:
		var sel := StyleBoxFlat.new()
		sel.bg_color = Color("#8b5a32")
		sel.border_color = Color("#f3dfb4")
		sel.set_border_width_all(2)
		sel.set_corner_radius_all(4)
		b.add_theme_stylebox_override("normal", sel)
		b.add_theme_stylebox_override("hover", sel)
		b.add_theme_stylebox_override("pressed", sel)
	else:
		b.remove_theme_stylebox_override("normal")
		b.remove_theme_stylebox_override("hover")
		b.remove_theme_stylebox_override("pressed")

func _button(text: String, action: Callable, min_size := Vector2(110, 42)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _label(parent: Node, text: String, font_size: int = 13) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l

func _grid(parent: Node, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	parent.add_child(grid)
	return grid

func refresh() -> void:
	if not overlay.visible:
		return
	_highlight(tab_attr_btn, _tab == "Atributos")
	_highlight(tab_skill_btn, _tab == "Habilidades")
	for c in content_box.get_children():
		c.queue_free()
	if _tab == "Atributos":
		_build_attributes_tab()
	else:
		_build_skills_tab()

func _build_attributes_tab() -> void:
	_label(content_box, "%s · Nivel %d · EXP %d / %d" % [progression.job, progression.level(), progression.game.experience, progression.next_level_experience()], 14)
	_label(content_box, "Puntos de atributo disponibles: %d" % progression.attribute_points(), 13)
	var attributes := _grid(content_box, 3)
	for k in Progression.ATTRS:
		var b := _button("%s %d   +" % [k, progression.attrs[k]], progression.add_attribute.bind(k), Vector2(180, 42))
		b.disabled = progression.attribute_points() <= 0
		attributes.add_child(b)
	_label(content_box, "STR ataque · AGI velocidad · VIT vida/defensa · INT maná/magia · DEX arquería · LUK crítico", 11)
	_label(content_box, "Derivadas (provisionales): PM máx %d · Alcance %.0f · Crítico %d%%" % [
		progression.max_mp(),
		progression.attack_range(),
		int(round(progression.crit_chance() * 100.0)),
	], 12)

	if progression.job == "Aprendiz":
		_class_section()
	else:
		_label(content_box, str(progression.class_data()["info"]), 12)

	if OS.is_debug_build():
		_label(content_box, "[DEBUG] Cambiar clase para probar (solo en depuración):", 11)
		var dbg_grid := _grid(content_box, 3)
		for c in Data.CLASSES:
			var db := _button(c, func(): progression.debug_set_class(c), Vector2(160, 38))
			_highlight(db, progression.job == c)
			dbg_grid.add_child(db)

func _class_section() -> void:
	if progression.level() < Data.CLASS_LEVEL:
		_label(content_box, "Podrás elegir clase en el nivel %d. (Usa F9 en depuración para subir rápido)" % Data.CLASS_LEVEL, 12)
		return
	_label(content_box, "Elige tu clase (toca dos veces para confirmar, provisional):", 12)
	var grid := _grid(content_box, 3)
	for c in Data.CLASSES:
		var text: String = "¿Confirmar?" if c == _pending_class else c
		grid.add_child(_button(text, _pick.bind(c), Vector2(160, 42)))
	if _pending_class != "":
		_label(content_box, "%s: %s" % [_pending_class, Data.CLASSES[_pending_class]["info"]], 12)

func _pick(value: String) -> void:
	if _pending_class == value:
		progression.choose_class(value)
	else:
		_pending_class = value
		refresh()

func _build_skills_tab() -> void:
	var has_class: bool = progression.job != "Aprendiz"
	var lvl: int = progression.level()
	var pts: int = progression.tree_points()
	_label(content_box, "Árbol de habilidades (%s) · Puntos disponibles: %d" % [progression.job, pts], 14)
	_label(content_box, "Habilidades y cifras provisionales. Las invocaciones quedan pendientes (etapa de mascotas).", 11)

	var tree := TreeCanvas.new()
	tree.custom_minimum_size = Vector2(620, 290)
	content_box.add_child(tree)

	var common_state := "Aprendido" if lvl >= int(Data.COMMON["level"]) else "Bloqueado"
	var skill_data: Dictionary = progression.class_data().get("skill", {}) if has_class else {}
	var tree_skill_data: Dictionary = progression.class_data().get("tree_skill", {}) if has_class else {}
	var passive_data: Dictionary = progression.class_data().get("passive", {}) if has_class else {}

	var class_skill_state := "Aprendido" if has_class else "Bloqueado"
	var tree_skill_owned: bool = has_class and progression.unlocked.has("tree_skill")
	var tree_skill_state := "Aprendido" if tree_skill_owned else ("Disponible" if has_class and pts > 0 else "Bloqueado")
	var passive_owned: bool = has_class and progression.unlocked.has("passive")
	var passive_state := "Aprendido" if passive_owned else ("Disponible" if tree_skill_owned and pts > 0 else "Bloqueado")

	# Posiciones de los 4 nodos en el árbol visual
	var p1 := Vector2(18, 92)
	var p2 := Vector2(174, 92)
	var p3 := Vector2(330, 92)
	var p4 := Vector2(486, 92)
	var node_size := Vector2(138, 122)

	tree.connections = [
		{"from": p1 + Vector2(node_size.x, node_size.y * 0.5), "to": p2 + Vector2(0, node_size.y * 0.5), "active": common_state == "Aprendido"},
		{"from": p2 + Vector2(node_size.x, node_size.y * 0.5), "to": p3 + Vector2(0, node_size.y * 0.5), "active": has_class},
		{"from": p3 + Vector2(node_size.x, node_size.y * 0.5), "to": p4 + Vector2(0, node_size.y * 0.5), "active": tree_skill_owned},
	]
	tree.queue_redraw()

	_add_tree_node(
		tree, p1, node_size,
		str(Data.COMMON["name"]),
		"Costo: %d PM (0 pt)" % int(Data.COMMON["mp"]),
		"Req: Nivel %d" % int(Data.COMMON["level"]),
		common_state,
		Callable()
	)
	_add_tree_node(
		tree, p2, node_size,
		str(skill_data.get("name", "Habilidad de clase")),
		"Costo: %d PM (0 pt)" % int(skill_data.get("mp", 0)) if has_class else "Costo: 0 pt",
		"Req: Elegir clase",
		class_skill_state,
		Callable()
	)
	_add_tree_node(
		tree, p3, node_size,
		str(tree_skill_data.get("name", "Habilidad de árbol")),
		"Costo: 1 pt · %d PM" % int(tree_skill_data.get("mp", 0)) if has_class else "Costo: 1 pt",
		"Req: Elegir clase",
		tree_skill_state,
		func(): progression.unlock("tree_skill") if tree_skill_state == "Disponible" else null
	)
	_add_tree_node(
		tree, p4, node_size,
		str(passive_data.get("name", "Pasiva de clase")),
		"Costo: 1 pt" + ("\n" + str(passive_data.get("text", "")) if has_class else ""),
		"Req: Hab. de árbol",
		passive_state,
		func(): progression.unlock("passive") if passive_state == "Disponible" else null
	)

func _add_tree_node(parent: Control, pos: Vector2, node_size: Vector2, node_name: String, cost_text: String, req_text: String, state_text: String, action: Callable) -> void:
	var btn := Button.new()
	btn.position = pos
	btn.size = node_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", 11)
	btn.text = "%s\n%s\n%s\n[%s]" % [node_name, cost_text, req_text, state_text]

	var style := StyleBoxFlat.new()
	match state_text:
		"Aprendido":
			style.bg_color = Color("#345434")
			style.border_color = Color("#8de08d")
		"Disponible":
			style.bg_color = Color("#6b4c26")
			style.border_color = Color("#f2d06b")
		_:
			style.bg_color = Color("#242224")
			style.border_color = Color("#666060")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_stylebox_override("disabled", style)

	if state_text == "Disponible" and action.is_valid():
		btn.pressed.connect(action)
	else:
		btn.disabled = true
	parent.add_child(btn)

extends CanvasLayer
# Ventana de Profesiones (Menú > Profesiones) y Estación de fabricación (960x540).

class ProfTreeCanvas extends Control:
	var connections: Array = []
	func _draw() -> void:
		for c in connections:
			var col := Color("#f2d06b") if bool(c["active"]) else Color("#6e665a")
			draw_line(c["from"], c["to"], col, 3.0)

var profession_manager: Node
var inventory: Node
var game: Node

var overlay: Control
var panel: PanelContainer
var title_label: Label
var prof_tabs_row: HBoxContainer
var header_info_label: Label
var tree_canvas: ProfTreeCanvas
var recipes_vbox: VBoxContainer
var feedback_label: Label

var _station_mode: bool = false
var _prof_buttons := {}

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
	panel.position = Vector2(56, 28)
	panel.size = Vector2(848, 484)
	_apply_window_style(panel, 16)
	overlay.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)
	title_label = Label.new()
	title_label.text = "Profesiones"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 18)
	header.add_child(title_label)
	header.add_child(_button("Cerrar", func(): overlay.hide(), Vector2(84, 40), HORIZONTAL_ALIGNMENT_CENTER))

	prof_tabs_row = HBoxContainer.new()
	prof_tabs_row.add_theme_constant_override("separation", 4)
	root_vbox.add_child(prof_tabs_row)

	header_info_label = Label.new()
	header_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_info_label.add_theme_font_size_override("font_size", 13)
	header_info_label.add_theme_color_override("font_color", Color("#f3dfb4"))
	root_vbox.add_child(header_info_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	var body_vbox := VBoxContainer.new()
	body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(body_vbox)

	tree_canvas = ProfTreeCanvas.new()
	tree_canvas.custom_minimum_size = Vector2(780, 108)
	body_vbox.add_child(tree_canvas)

	recipes_vbox = VBoxContainer.new()
	recipes_vbox.add_theme_constant_override("separation", 6)
	recipes_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vbox.add_child(recipes_vbox)

	feedback_label = Label.new()
	feedback_label.add_theme_font_size_override("font_size", 12)
	feedback_label.add_theme_color_override("font_color", Color("#ffd59e"))
	root_vbox.add_child(feedback_label)

	if profession_manager != null:
		profession_manager.changed.connect(refresh)
	if inventory != null:
		inventory.changed.connect(refresh)

func open_overview() -> void:
	_station_mode = false
	feedback_label.text = ""
	_open_window()

func open_station(prof_id: String) -> void:
	_station_mode = true
	feedback_label.text = ""
	if profession_manager != null:
		profession_manager.set_active(prof_id)
	_open_window()

func _open_window() -> void:
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	get_tree().call_group("joysticks", "release")
	overlay.visible = true
	_rebuild_tabs()
	refresh()

func _rebuild_tabs() -> void:
	for c in prof_tabs_row.get_children():
		c.queue_free()
	_prof_buttons.clear()
	if profession_manager == null:
		return
	for d in profession_manager.definitions:
		var pid := str(d.get("id", ""))
		var pname := str(d.get("name", pid))
		var btn := _button(pname, func():
			feedback_label.text = ""
			profession_manager.set_active(pid), Vector2(0, 38), HORIZONTAL_ALIGNMENT_CENTER)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 12)
		prof_tabs_row.add_child(btn)
		_prof_buttons[pid] = btn

func refresh() -> void:
	if not overlay.visible or profession_manager == null:
		return
	prof_tabs_row.visible = not _station_mode
	var pid: String = profession_manager.active_profession
	var d: Dictionary = profession_manager.get_def(pid)
	if d.is_empty():
		return

	for k in _prof_buttons.keys():
		var b: Button = _prof_buttons[k]
		if k == pid:
			_highlight_button(b)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_stylebox_override("hover")
			b.remove_theme_stylebox_override("pressed")

	var learned: bool = profession_manager.is_learned(pid)
	var lvl: int = profession_manager.get_level(pid)
	var xp: int = profession_manager.get_exp(pid)
	var next_xp: int = profession_manager.next_level_exp(maxi(1, lvl))
	var st_name := str(d.get("station", {}).get("name", "Estación"))

	title_label.text = ("Estación: %s (%s)" % [st_name, str(d.get("name", pid))]) if _station_mode else "Profesiones"
	if learned:
		header_info_label.text = "%s · Nivel %d · EXP %d/%d · Estación: %s" % [str(d.get("name", pid)), lvl, xp, next_xp, st_name]
	else:
		header_info_label.text = "%s · No aprendida (habla con su instructor en Villa Roble) · Estación: %s" % [str(d.get("name", pid)), st_name]

	_refresh_tree(d, learned, lvl)
	_refresh_recipes(pid, d, learned, lvl)

func _refresh_tree(d: Dictionary, learned: bool, lvl: int) -> void:
	for c in tree_canvas.get_children():
		c.queue_free()
	var n1 := Vector2(12, 12)
	var n2 := Vector2(276, 12)
	var n3 := Vector2(540, 12)
	var nsize := Vector2(224, 82)
	tree_canvas.connections = [
		{"from": n1 + Vector2(nsize.x, nsize.y * 0.5), "to": n2 + Vector2(0, nsize.y * 0.5), "active": learned},
		{"from": n2 + Vector2(nsize.x, nsize.y * 0.5), "to": n3 + Vector2(0, nsize.y * 0.5), "active": learned and lvl >= 2},
	]
	tree_canvas.queue_redraw()

	_add_tree_node(n1, nsize, "%s Nv 1\nBases del oficio\n[%s]" % [str(d.get("name", "")), "Aprendido" if learned else "Bloqueado"], learned)
	_add_tree_node(n2, nsize, "Maestría Nv 2\nRecetas avanzadas\n[%s]" % ("Desbloqueado" if (learned and lvl >= 2) else "Bloqueado"), learned and lvl >= 2)
	_add_tree_node(n3, nsize, "Especialización\n%s\n[PENDIENTE]" % str(d.get("specialization", "PENDIENTE")), false)

func _add_tree_node(pos: Vector2, node_size: Vector2, txt: String, active: bool) -> void:
	var btn := Button.new()
	btn.position = pos
	btn.size = node_size
	btn.disabled = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", 11)
	btn.text = txt
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#345434") if active else Color("#242224")
	style.border_color = Color("#8de08d") if active else Color("#666060")
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	btn.add_theme_stylebox_override("disabled", style)
	tree_canvas.add_child(btn)

func _refresh_recipes(pid: String, d: Dictionary, learned: bool, lvl: int) -> void:
	for c in recipes_vbox.get_children():
		c.queue_free()

	for raw_r in d.get("recipes", []):
		if not (raw_r is Dictionary):
			continue
		var r: Dictionary = raw_r
		var res_id := str(r.get("result", ""))
		var res_q := int(r.get("q", 1))
		var req_lvl := int(r.get("level", 1))
		var res_name := str(inventory.ITEMS[res_id]["n"]) if inventory != null and inventory.ITEMS.has(res_id) else res_id

		var mat_parts: Array[String] = []
		var has_all := true
		for raw_m in r.get("materials", []):
			if not (raw_m is Dictionary):
				continue
			var mid := str(raw_m.get("id", ""))
			var mq := int(raw_m.get("q", 1))
			var have := int(inventory.count(mid)) if inventory != null else 0
			var mname := str(inventory.ITEMS[mid]["n"]) if inventory != null and inventory.ITEMS.has(mid) else mid
			if have < mq:
				has_all = false
				mat_parts.append("%s: %d/%d (falta %d)" % [mname, have, mq, mq - have])
			else:
				mat_parts.append("%s: %d/%d" % [mname, have, mq])

		var row_panel := PanelContainer.new()
		_apply_subpanel_style(row_panel)
		recipes_vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", 12)
		info.text = "%s ×%d (Nv %d · +%d EXP)\nMateriales: %s" % [res_name, res_q, req_lvl, int(r.get("exp", 10)), ", ".join(mat_parts)]
		row.add_child(info)

		if _station_mode:
			var can_space: bool = inventory != null and inventory.can_receive(res_id, res_q)
			var craft_btn := _button("Fabricar", func():
				var res: Dictionary = profession_manager.craft(pid, r, inventory)
				if bool(res.get("ok", false)):
					feedback_label.text = "Fabricado: %s ×%d.%s" % [res_name, res_q, " ¡Subiste de nivel!" if bool(res.get("leveled", false)) else ""]
					if game != null:
						game._save_game()
				else:
					feedback_label.text = str(res.get("reason", "No se pudo fabricar."))
				refresh(), Vector2(104, 42), HORIZONTAL_ALIGNMENT_CENTER)
			craft_btn.disabled = not learned or lvl < req_lvl or not has_all or not can_space
			if not can_space and learned and has_all:
				craft_btn.text = "Sin espacio"
			row.add_child(craft_btn)

func _apply_window_style(p: PanelContainer, margin: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", style)

func _apply_subpanel_style(p: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.12, 0.10, 0.92)
	style.border_color = Color("#6d5239")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", style)

func _highlight_button(btn: Button) -> void:
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color("#8b5a32")
	sel.border_color = Color("#f3dfb4")
	sel.set_border_width_all(2)
	sel.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sel)
	btn.add_theme_stylebox_override("hover", sel)
	btn.add_theme_stylebox_override("pressed", sel)

func _button(text: String, action: Callable, min_size := Vector2(100, 40), align := HORIZONTAL_ALIGNMENT_LEFT) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.alignment = align
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

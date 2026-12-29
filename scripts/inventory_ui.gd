extends CanvasLayer
# Ventana de mochila (960x540): casillas a la izquierda, detalle/acciones a la derecha y pestaña Equipo.

const TABS := ["Todo", "Armas", "Armaduras", "Consumibles", "Materiales", "Misión", "Recetas", "Especiales", "Equipo"]

var inv: Node
var player: Node
var game: Node
var progression: Node

var overlay: Control
var panel: PanelContainer
var status_label: Label
var left_grid: GridContainer
var equip_list: VBoxContainer
var detail_title: Label
var detail_body: Label
var actions_box: VBoxContainer
var confirm_box: PanelContainer
var confirm_label: Label

var tab := "Todo"
var _selected_index: int = -1
var _pending_sell_index: int = -1
var _tab_buttons := {}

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
	panel.position = Vector2(56, 34)
	panel.size = Vector2(848, 472)
	_apply_window_style(panel, 16)
	overlay.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(root_vbox)

	# Cabecera
	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "Mochila"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)

	status_label = Label.new()
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", Color("#f2d06b"))
	header.add_child(status_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(12, 0)
	header.add_child(spacer)

	var close_btn := _button("Cerrar", func(): _close_window(), Vector2(84, 40), HORIZONTAL_ALIGNMENT_CENTER)
	header.add_child(close_btn)

	# Pestañas
	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 4)
	root_vbox.add_child(tabs_row)
	for t in TABS:
		var tab_btn := _button(t, func():
			tab = t
			_pending_sell_index = -1
			_selected_index = -1
			refresh(), Vector2(0, 38), HORIZONTAL_ALIGNMENT_CENTER)
		tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_btn.add_theme_font_size_override("font_size", 11)
		tabs_row.add_child(tab_btn)
		_tab_buttons[t] = tab_btn

	# Cuerpo dividido: casillas a la izquierda, detalle a la derecha
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_vbox.add_child(body)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.35
	_apply_subpanel_style(left_panel)
	body.add_child(left_panel)

	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(left_scroll)

	var left_container := VBoxContainer.new()
	left_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left_container)

	left_grid = GridContainer.new()
	left_grid.columns = 3
	left_grid.add_theme_constant_override("h_separation", 6)
	left_grid.add_theme_constant_override("v_separation", 6)
	left_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_container.add_child(left_grid)

	equip_list = VBoxContainer.new()
	equip_list.add_theme_constant_override("separation", 6)
	equip_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_container.add_child(equip_list)

	# Detalle a la derecha
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	_apply_subpanel_style(right_panel)
	body.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vbox)

	detail_title = Label.new()
	detail_title.text = "Selecciona un objeto"
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_title.add_theme_font_size_override("font_size", 15)
	detail_title.add_theme_color_override("font_color", Color("#fff5d9"))
	right_vbox.add_child(detail_title)

	detail_body = Label.new()
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_font_size_override("font_size", 12)
	right_vbox.add_child(detail_body)

	actions_box = VBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 6)
	right_vbox.add_child(actions_box)

	confirm_box = PanelContainer.new()
	confirm_box.visible = false
	_apply_window_style(confirm_box, 10)
	right_vbox.add_child(confirm_box)

	var confirm_vbox := VBoxContainer.new()
	confirm_vbox.add_theme_constant_override("separation", 6)
	confirm_box.add_child(confirm_vbox)

	confirm_label = Label.new()
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.add_theme_font_size_override("font_size", 12)
	confirm_vbox.add_child(confirm_label)

	var confirm_row := HBoxContainer.new()
	confirm_row.add_theme_constant_override("separation", 6)
	confirm_vbox.add_child(confirm_row)

	var cancel_btn := _button("Cancelar", func():
		_pending_sell_index = -1
		_refresh_detail(), Vector2(0, 38), HORIZONTAL_ALIGNMENT_CENTER)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_row.add_child(cancel_btn)

	var yes_btn := _button("Confirmar venta", _confirm_sell, Vector2(0, 38), HORIZONTAL_ALIGNMENT_CENTER)
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_row.add_child(yes_btn)

	inv.changed.connect(refresh)

func toggle_window() -> void:
	var show_it := not overlay.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	if show_it:
		get_tree().call_group("joysticks", "release")
	overlay.visible = show_it
	_pending_sell_index = -1
	refresh()

func _close_window() -> void:
	_pending_sell_index = -1
	overlay.hide()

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
	style.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", style)

func _button(text: String, action: Callable, min_size := Vector2(80, 40), align := HORIZONTAL_ALIGNMENT_LEFT) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.alignment = align
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _current_job() -> String:
	return str(progression.job) if progression != null else "Aprendiz"

func refresh() -> void:
	if not overlay.visible or inv == null:
		return
	var gold_amount := int(game.gold) if game != null else 0
	status_label.text = "Casillas %d/%d · Pend. %d · Oro: %d" % [inv.bag.size(), inv.capacity, inv.pending.size(), gold_amount]
	_refresh_tabs()

	for c in left_grid.get_children():
		c.queue_free()
	for c in equip_list.get_children():
		c.queue_free()

	if tab == "Equipo":
		left_grid.visible = false
		equip_list.visible = true
		_refresh_equipment_tab()
		_refresh_equipment_summary()
		return

	left_grid.visible = true
	equip_list.visible = false
	var visible_indices: Array[int] = []
	for i in inv.bag.size():
		var id: String = inv.bag[i].id
		if not inv.ITEMS.has(id):
			continue
		var d: Dictionary = inv.ITEMS[id]
		if tab != "Todo" and str(d.get("cat", "")) != tab:
			continue
		visible_indices.append(i)
		var slot_btn := _button("%s\n×%d" % [str(d.n), int(inv.bag[i].q)], func():
			_selected_index = i
			_pending_sell_index = -1
			refresh(), Vector2(124, 52), HORIZONTAL_ALIGNMENT_LEFT)
		slot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_btn.clip_text = true
		slot_btn.add_theme_font_size_override("font_size", 11)
		if i == _selected_index:
			_highlight_button(slot_btn)
		left_grid.add_child(slot_btn)

	if visible_indices.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No hay objetos en %s." % tab
		empty_lbl.add_theme_font_size_override("font_size", 12)
		left_grid.add_child(empty_lbl)
		_selected_index = -1
	elif not visible_indices.has(_selected_index):
		_selected_index = visible_indices[0]

	_refresh_detail()

func _refresh_tabs() -> void:
	for t in TABS:
		var btn: Button = _tab_buttons[t]
		if t == tab:
			_highlight_button(btn)
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_stylebox_override("pressed")

func _highlight_button(btn: Button) -> void:
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color("#8b5a32")
	sel.border_color = Color("#f3dfb4")
	sel.set_border_width_all(2)
	sel.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sel)
	btn.add_theme_stylebox_override("hover", sel)
	btn.add_theme_stylebox_override("pressed", sel)

func _refresh_equipment_tab() -> void:
	for slot in inv.EQUIP:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		equip_list.add_child(row)

		var slot_title := str(inv.SLOT_LABELS.get(slot, slot))
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		row.add_child(lbl)

		var equipped_id: String = inv.equipped.get(slot, "")
		if equipped_id != "" and inv.ITEMS.has(equipped_id):
			lbl.text = "%s: %s" % [slot_title, _stats_short(equipped_id)]
			var unequip_btn := _button("Quitar", func(): inv.unequip(slot), Vector2(84, 38), HORIZONTAL_ALIGNMENT_CENTER)
			unequip_btn.disabled = inv.bag.size() >= inv.capacity
			row.add_child(unequip_btn)
		else:
			lbl.text = "%s: Vacío" % slot_title
			var empty_btn := _button("Quitar", func(): pass, Vector2(84, 38), HORIZONTAL_ALIGNMENT_CENTER)
			empty_btn.disabled = true
			row.add_child(empty_btn)

func _refresh_equipment_summary() -> void:
	for c in actions_box.get_children():
		c.queue_free()
	confirm_box.visible = false
	detail_title.text = "Equipo actual"
	detail_body.text = "Bonificaciones equipadas:\nATK +%d\nDEF +%d\nPV +%d\n\nClase actual: %s\n\nLos objetos equipados no se pueden vender hasta quitarlos." % [
		inv.bonus("atk"),
		inv.bonus("def"),
		inv.bonus("hp"),
		_current_job(),
	]

func _refresh_detail() -> void:
	for c in actions_box.get_children():
		c.queue_free()
	confirm_box.visible = false

	if _selected_index < 0 or _selected_index >= inv.bag.size():
		detail_title.text = "Selecciona un objeto"
		detail_body.text = ""
		return

	var entry: Dictionary = inv.bag[_selected_index]
	var id: String = str(entry.id)
	if not inv.ITEMS.has(id):
		return
	var d: Dictionary = inv.ITEMS[id]
	var qty := int(entry.q)
	var rarity := str(inv.RARITIES[int(d.get("r", 0))])

	detail_title.text = "%s (×%d)" % [str(d.n), qty]
	var lines: Array[String] = []
	lines.append("Rareza: %s" % rarity)
	lines.append("Categoría: %s" % str(d.get("cat", "")))

	var stats_parts: Array[String] = []
	for k in ["atk", "def", "hp"]:
		if d.has(k):
			stats_parts.append("%s +%d" % [k.to_upper(), int(d[k])])
	if d.has("heal"):
		stats_parts.append("Cura +%d PV" % int(d["heal"]))
	if not stats_parts.is_empty():
		lines.append("Estadísticas: " + ", ".join(stats_parts))

	if d.has("slot"):
		lines.append("Clases: %s" % inv.classes_text(id))
		var target_slot: String = inv.slot_for(id)
		var slot_title := str(inv.SLOT_LABELS.get(target_slot, target_slot))
		var current_id: String = inv.equipped.get(target_slot, "")
		if current_id != "" and inv.ITEMS.has(current_id):
			lines.append("\nComparación (%s):" % slot_title)
			lines.append("Equipado: %s" % _stats_short(current_id))
			lines.append(_comparison_text(id, current_id))
		else:
			lines.append("\nComparación (%s): Espacio vacío" % slot_title)

	if inv.can_sell(id):
		lines.append("\nPrecio de venta (provisional): %d oro c/u" % inv.sell_price(id))
	else:
		lines.append("\nNo se puede vender.")

	detail_body.text = "\n".join(lines)

	var job := _current_job()
	if d.has("slot"):
		var allowed: bool = inv.can_equip(id, job)
		var eq_btn := _button("Equipar" if allowed else "Equipar (clase no compatible)", func():
			inv.equip(_selected_index, job), Vector2(0, 40), HORIZONTAL_ALIGNMENT_CENTER)
		eq_btn.disabled = not allowed
		actions_box.add_child(eq_btn)
	elif d.has("heal"):
		var use_btn := _button("Usar", func(): inv.use_item(_selected_index, player), Vector2(0, 40), HORIZONTAL_ALIGNMENT_CENTER)
		use_btn.disabled = player == null or player.is_defeated or player.health >= player.max_health
		actions_box.add_child(use_btn)
	elif d.has("egg_species") and game != null and game.has_method("hatch_egg_item"):
		actions_box.add_child(_button("Eclosionar huevo", func():
			game.hatch_egg_item(id)
			refresh(), Vector2(0, 40), HORIZONTAL_ALIGNMENT_CENTER))

	var sellable: bool = inv.can_sell(id)
	var sell_text := "Vender (%d oro)" % inv.sell_price(id) if sellable else "No vendible"
	var sell_btn := _button(sell_text, func():
		_pending_sell_index = _selected_index
		confirm_label.text = "¿Vender %s ×1 por %d oro?" % [str(d.n), inv.sell_price(id)]
		confirm_box.visible = true, Vector2(0, 40), HORIZONTAL_ALIGNMENT_CENTER)
	sell_btn.disabled = not sellable
	actions_box.add_child(sell_btn)

	if _pending_sell_index == _selected_index and sellable:
		confirm_label.text = "¿Vender %s ×1 por %d oro?" % [str(d.n), inv.sell_price(id)]
		confirm_box.visible = true

func _confirm_sell() -> void:
	if _pending_sell_index < 0 or _pending_sell_index >= inv.bag.size():
		_pending_sell_index = -1
		confirm_box.visible = false
		return
	var earned: int = inv.sell(_pending_sell_index, 1)
	_pending_sell_index = -1
	confirm_box.visible = false
	if earned > 0 and game != null:
		game.gold += earned
		game._save_game()
		game._show_message("Objeto vendido por +%d oro." % earned)
	refresh()

func _stats_short(id: String) -> String:
	var d: Dictionary = inv.ITEMS[id]
	var text := "%s [%s]" % [str(d.n), str(inv.RARITIES[int(d.get("r", 0))])]
	for k in ["atk", "def", "hp"]:
		if d.has(k):
			text += " %s +%d" % [k.to_upper(), int(d[k])]
	return text

func _comparison_text(new_id: String, old_id: String) -> String:
	var new_d: Dictionary = inv.ITEMS[new_id]
	var old_d: Dictionary = inv.ITEMS[old_id]
	var diffs: Array[String] = []
	for k in ["atk", "def", "hp"]:
		var diff := int(new_d.get(k, 0)) - int(old_d.get(k, 0))
		if diff != 0:
			var prefix := "+" if diff > 0 else ""
			diffs.append("%s %s%d" % [k.to_upper(), prefix, diff])
	return "Diferencia: " + (", ".join(diffs) if not diffs.is_empty() else "Igual")

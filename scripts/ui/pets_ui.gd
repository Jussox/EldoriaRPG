extends CanvasLayer
# Ventana de Mascotas (Menú > Mascotas, 960x540): almacenamiento, detalle, activar y eclosionar huevos.

var pet_manager: Node
var inventory: Node
var game: Node

var overlay: Control
var panel: PanelContainer
var list_vbox: VBoxContainer
var detail_title: Label
var detail_body: Label
var activate_btn: Button
var feedback_label: Label

var _selected_uid: int = -1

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
	panel.position = Vector2(76, 34)
	panel.size = Vector2(808, 472)
	_apply_window_style(panel, 16)
	overlay.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)
	var title := Label.new()
	title.text = "Mascotas (1 activa)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	header.add_child(_button("Cerrar", func(): overlay.hide(), Vector2(84, 40), HORIZONTAL_ALIGNMENT_CENTER))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_vbox.add_child(body)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.0
	_apply_subpanel_style(left_panel)
	body.add_child(left_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(scroll)

	list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vbox)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.2
	_apply_subpanel_style(right_panel)
	body.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vbox)

	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 16)
	detail_title.add_theme_color_override("font_color", Color("#f3dfb4"))
	right_vbox.add_child(detail_title)

	detail_body = Label.new()
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_font_size_override("font_size", 12)
	right_vbox.add_child(detail_body)

	activate_btn = _button("Activar mascota", _on_activate_pressed, Vector2(0, 42), HORIZONTAL_ALIGNMENT_CENTER)
	activate_btn.visible = false
	right_vbox.add_child(activate_btn)

	feedback_label = Label.new()
	feedback_label.add_theme_font_size_override("font_size", 11)
	feedback_label.add_theme_color_override("font_color", Color("#d9d1bc"))
	root_vbox.add_child(feedback_label)

	if pet_manager != null:
		pet_manager.changed.connect(refresh)
	if inventory != null:
		inventory.changed.connect(refresh)

func open_window() -> void:
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	get_tree().call_group("joysticks", "release")
	feedback_label.text = "Evolución, alimentación y equipo de mascotas: PENDIENTES."
	overlay.visible = true
	refresh()

func refresh() -> void:
	if not overlay.visible or pet_manager == null:
		return
	for c in list_vbox.get_children():
		c.queue_free()

	# Huevos disponibles en inventario para eclosionar
	if inventory != null:
		for item_id in inventory.ITEMS.keys():
			if inventory.ITEMS[item_id].has("egg_species") and inventory.count(item_id) > 0:
				var egg_name := str(inventory.ITEMS[item_id]["n"])
				var egg_btn := _button("Eclosionar: %s (×%d)" % [egg_name, inventory.count(item_id)], func():
					var res: Dictionary = pet_manager.hatch_egg(item_id, inventory)
					if bool(res.get("ok", false)):
						feedback_label.text = "¡Eclosionó un %s!" % str(res.get("name", ""))
						if game != null:
							game._save_game()
					else:
						feedback_label.text = str(res.get("reason", ""))
					refresh(), Vector2(0, 40), HORIZONTAL_ALIGNMENT_LEFT)
				egg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				egg_btn.add_theme_font_size_override("font_size", 12)
				list_vbox.add_child(egg_btn)

	if pet_manager.owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No tienes mascotas aún.\nDebilita un Slime en el bosque para capturarlo."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		list_vbox.add_child(empty_lbl)
		_selected_uid = -1
	else:
		if pet_manager.get_pet(_selected_uid).is_empty():
			_selected_uid = int(pet_manager.owned[0]["uid"])
		for p in pet_manager.owned:
			var uid := int(p["uid"])
			var sp: Dictionary = pet_manager.get_species(str(p["species"]))
			var is_act: bool = (uid == pet_manager.active_uid)
			var btn := _button("%s Nv %d%s" % [str(sp.get("name", p["species"])), int(p["level"]), " [Activa]" if is_act else ""], func():
				_selected_uid = uid
				refresh(), Vector2(0, 42), HORIZONTAL_ALIGNMENT_LEFT)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", 12)
			if uid == _selected_uid:
				_highlight_button(btn)
			list_vbox.add_child(btn)

	_refresh_detail()

func _refresh_detail() -> void:
	activate_btn.visible = false
	var pet: Dictionary = pet_manager.get_pet(_selected_uid)
	if pet.is_empty():
		detail_title.text = "Almacenamiento de mascotas"
		detail_body.text = "Selecciona una mascota para ver su detalle."
		return
	var sp: Dictionary = pet_manager.get_species(str(pet["species"]))
	var lvl := int(pet["level"])
	var xp := int(pet["exp"])
	var next_xp: int = pet_manager.next_level_exp(lvl)
	var atk := int(sp.get("base_atk", 5)) + (lvl - 1) * 2
	var hp := int(sp.get("base_hp", 40)) + (lvl - 1) * 8
	var sk: Dictionary = sp.get("skill", {})

	detail_title.text = "%s (%s)" % [str(sp.get("name", "")), str(sp.get("rarity", "Común"))]
	detail_body.text = "Nivel: %d  ·  EXP: %d/%d\nComportamiento: %s\nOrigen: %s\n\nEstadísticas (provisionales):\nPV: %d  ·  ATK: %d  ·  Alcance: %.0f\n\nHabilidad: %s\n%s" % [
		lvl, xp, next_xp,
		str(sp.get("behavior", "")),
		str(pet.get("source", "")),
		hp, atk, float(sp.get("range", 42.0)),
		str(sk.get("name", "")),
		str(sk.get("desc", "")),
	]

	var is_active: bool = (_selected_uid == pet_manager.active_uid)
	activate_btn.text = "Guardar (desactivar)" if is_active else "Activar mascota"
	activate_btn.visible = true

func _on_activate_pressed() -> void:
	if pet_manager == null or _selected_uid == -1:
		return
	if _selected_uid == pet_manager.active_uid:
		pet_manager.set_active(-1)
	else:
		pet_manager.set_active(_selected_uid)
	if game != null:
		game._save_game()
	refresh()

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

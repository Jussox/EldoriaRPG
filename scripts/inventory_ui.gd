extends CanvasLayer
# Ventana de mochila en capa superior, con fondo bloqueador y cierre arriba a la derecha.

const TABS := ["Todo", "Armas", "Armaduras", "Consumibles", "Materiales"]
var inv: Node
var player: Node
var overlay: Control
var panel: PanelContainer
var list: VBoxContainer
var tab := "Todo"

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
	panel.position = Vector2(180, 50)
	panel.size = Vector2(600, 440)
	_apply_window_style(panel)
	overlay.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "Mochila"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	header.add_child(title)
	var close_btn := _button("Cerrar", func(): overlay.hide())
	close_btn.custom_minimum_size = Vector2(84, 44)
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for t in TABS:
		var tab_btn := _button(t, func(): tab = t; refresh())
		tab_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tabs.add_child(tab_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	inv.changed.connect(refresh)

func toggle_window() -> void:
	var show_it := not overlay.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	if show_it:
		get_tree().call_group("joysticks", "release")
	overlay.visible = show_it
	refresh()

func _apply_window_style(p: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", style)

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(80, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _stats(id: String) -> String:
	var d: Dictionary = inv.ITEMS[id]
	var text := "%s [%s]" % [d.n, inv.RARITIES[d.get("r", 0)]]
	for k in ["atk", "def", "hp"]:
		if d.has(k):
			text += "  %s +%d" % [k.to_upper(), d[k]]
	return text

func _label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(l)

func refresh() -> void:
	if not overlay.visible:
		return
	for c in list.get_children():
		c.queue_free()
	_label("Casillas %d/%d · Pendientes %d" % [inv.bag.size(), inv.capacity, inv.pending.size()])
	for slot in inv.equipped.keys():
		list.add_child(_button("Quitar %s: %s" % [slot, _stats(inv.equipped[slot])], func(): inv.unequip(slot)))
	for i in inv.bag.size():
		var id: String = inv.bag[i].id
		var d: Dictionary = inv.ITEMS[id]
		if tab != "Todo" and d.cat != tab:
			continue
		var text := "%s x%d" % [_stats(id), inv.bag[i].q]
		if d.has("slot"):
			var old: String = inv.equipped.get(inv.slot_for(id), "")
			if old != "":
				text += "  (ahora: %s)" % _stats(old)
			list.add_child(_button("Equipar " + text, func(): inv.equip(i)))
		elif d.has("heal"):
			list.add_child(_button("Usar " + text, func(): inv.use_item(i, player)))
		else:
			_label(text)

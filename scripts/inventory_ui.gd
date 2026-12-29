extends CanvasLayer
# Interfaz provisional, pensada para tocar con el dedo.

const TABS := ["Todo", "Armas", "Armaduras", "Consumibles", "Materiales"]
var inv: Node
var player: Node
var panel: PanelContainer
var list: VBoxContainer
var tab := "Todo"

func _ready() -> void:
	layer = 5
	var open := _button("Mochila", _toggle)
	open.position = Vector2(746, 122)
	add_child(open)
	panel = PanelContainer.new()
	panel.position = Vector2(180, 50)
	panel.custom_minimum_size = Vector2(600, 410)
	panel.visible = false
	panel.add_to_group("ventanas")
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for t in TABS:
		tabs.add_child(_button(t, func(): tab = t; refresh()))
	tabs.add_child(_button("Cerrar", func(): panel.hide()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	inv.changed.connect(refresh)

func _toggle() -> void:
	var show_it := not panel.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	panel.visible = show_it
	refresh()

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(80, 44)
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
	list.add_child(l)

func refresh() -> void:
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
			list.add_child(_button("Usar " + text, func(): _use(i, d.heal)))
		else:
			_label(text)

func _use(index: int, heal: int) -> void:
	if player.is_defeated or player.health >= player.max_health:
		return
	player.health = mini(player.max_health, player.health + heal)
	player.health_changed.emit(player.health, player.max_health)
	inv.take(index)
	inv.claim_pending()
	inv.changed.emit()

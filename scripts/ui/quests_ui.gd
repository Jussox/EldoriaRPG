extends CanvasLayer
# Ventana de Misiones (960x540): pestañas Activas, Disponibles, Completadas y Abandonadas + amistad y reputación.

const TABS := ["Activas", "Disponibles", "Completadas", "Abandonadas"]
const NPC_NAMES := {
	"alden": "Alden",
	"mira": "Mira",
	"borin": "Borin",
	"elara": "Elara",
	"tomas": "Tomás",
	"lia": "Lía",
}

var quest_manager: Node
var progression: Node
var day_night: Node
var game: Node

var overlay: Control
var panel: PanelContainer
var list_vbox: VBoxContainer
var detail_title: Label
var detail_body: Label
var action_btn: Button
var social_label: Label

var tab := "Activas"
var _selected_id := ""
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

	var header := HBoxContainer.new()
	root_vbox.add_child(header)
	var title := Label.new()
	title.text = "Misiones"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	header.add_child(_button("Cerrar", func(): overlay.hide(), Vector2(84, 40), HORIZONTAL_ALIGNMENT_CENTER))

	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(tabs_row)
	for t in TABS:
		var btn := _button(t, func():
			tab = t
			_selected_id = ""
			refresh(), Vector2(140, 40), HORIZONTAL_ALIGNMENT_CENTER)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs_row.add_child(btn)
		_tab_buttons[t] = btn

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
	right_panel.size_flags_stretch_ratio = 1.25
	_apply_subpanel_style(right_panel)
	body.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vbox)

	detail_title = Label.new()
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_title.add_theme_font_size_override("font_size", 16)
	detail_title.add_theme_color_override("font_color", Color("#f3dfb4"))
	right_vbox.add_child(detail_title)

	detail_body = Label.new()
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_font_size_override("font_size", 12)
	right_vbox.add_child(detail_body)

	action_btn = _button("", _on_action_pressed, Vector2(0, 40), HORIZONTAL_ALIGNMENT_CENTER)
	action_btn.visible = false
	right_vbox.add_child(action_btn)

	social_label = Label.new()
	social_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	social_label.add_theme_font_size_override("font_size", 11)
	social_label.add_theme_color_override("font_color", Color("#d9d1bc"))
	root_vbox.add_child(social_label)

	if quest_manager != null:
		quest_manager.quest_updated.connect(refresh)

func toggle_window() -> void:
	var show_it := not overlay.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	if show_it:
		get_tree().call_group("joysticks", "release")
	overlay.visible = show_it
	refresh()

func refresh() -> void:
	if not overlay.visible or quest_manager == null:
		return
	for t in TABS:
		var btn: Button = _tab_buttons[t]
		if t == tab:
			_highlight_button(btn)
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_stylebox_override("pressed")

	for c in list_vbox.get_children():
		c.queue_free()

	var lvl: int = progression.level() if progression != null else 1
	var day: int = day_night.day_number if day_night != null else 1
	var ids: Array[String] = []
	for d in quest_manager.definitions:
		var qid := str(d.get("id", ""))
		match tab:
			"Activas":
				if quest_manager.is_active(qid):
					ids.append(qid)
			"Disponibles":
				if quest_manager.is_available(qid, lvl, day, false):
					ids.append(qid)
			"Completadas":
				if quest_manager.is_completed(qid, day):
					ids.append(qid)
			"Abandonadas":
				if quest_manager.is_abandoned(qid):
					ids.append(qid)

	if ids.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No hay misiones en %s." % tab
		empty_lbl.add_theme_font_size_override("font_size", 12)
		list_vbox.add_child(empty_lbl)
		_selected_id = ""
	else:
		if not ids.has(_selected_id):
			_selected_id = ids[0]
		for qid in ids:
			var d: Dictionary = quest_manager.get_def(qid)
			var btn := _button("[%s] %s" % [str(d.get("type", "")).capitalize(), str(d.get("title", qid))], func():
				_selected_id = qid
				refresh(), Vector2(0, 42), HORIZONTAL_ALIGNMENT_LEFT)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", 12)
			if qid == _selected_id:
				_highlight_button(btn)
			list_vbox.add_child(btn)

	_refresh_detail()
	_refresh_social()

func _refresh_detail() -> void:
	action_btn.visible = false
	if _selected_id.is_empty():
		detail_title.text = "Selecciona una misión"
		detail_body.text = ""
		return
	var d: Dictionary = quest_manager.get_def(_selected_id)
	var npc_id := str(d.get("npc_id", ""))
	var npc_name := str(NPC_NAMES.get(npc_id, npc_id))
	var rw: Dictionary = d.get("rewards", {})
	var cur: int = mini(quest_manager.get_progress(_selected_id), quest_manager.get_required(_selected_id))
	var req: int = quest_manager.get_required(_selected_id)

	detail_title.text = "%s (%s)" % [str(d.get("title", _selected_id)), str(d.get("type", "")).capitalize()]
	detail_body.text = "Encargo de: %s  ·  Reino: %s\nProgreso: %d / %d\n\n%s\n\nRecompensas: +%d EXP, +%d oro, +%d amistad, +%d reputación" % [
		npc_name,
		str(d.get("kingdom", "Eldoria")),
		cur,
		req,
		str(d.get("description", "")),
		int(rw.get("exp", 0)),
		int(rw.get("gold", 0)),
		int(rw.get("friendship", 0)),
		int(rw.get("reputation", 0)),
	]

	if tab == "Activas":
		action_btn.text = "Abandonar misión"
		action_btn.visible = true
	elif tab == "Abandonadas":
		action_btn.text = "Retomar misión"
		action_btn.visible = true

func _on_action_pressed() -> void:
	if _selected_id.is_empty() or quest_manager == null:
		return
	if tab == "Activas":
		quest_manager.abandon_quest(_selected_id)
	elif tab == "Abandonadas":
		quest_manager.resume_quest(_selected_id)
	if game != null:
		game._save_game()
	refresh()

func _refresh_social() -> void:
	var rep_parts: Array[String] = []
	for k in quest_manager.reputation.keys():
		rep_parts.append("%s: %d" % [str(k), int(quest_manager.reputation[k])])
	var fr_parts: Array[String] = []
	for nid in NPC_NAMES.keys():
		var val := int(quest_manager.friendship.get(nid, 0))
		if val > 0:
			fr_parts.append("%s: %d" % [str(NPC_NAMES[nid]), val])
	var fr_text := ", ".join(fr_parts) if not fr_parts.is_empty() else "Sin amistad aún"
	social_label.text = "Reputación — %s   |   Amistad — %s" % [", ".join(rep_parts), fr_text]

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

func _button(text: String, action: Callable, min_size := Vector2(110, 40), align := HORIZONTAL_ALIGNMENT_LEFT) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.alignment = align
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

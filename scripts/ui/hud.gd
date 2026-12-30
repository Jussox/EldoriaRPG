extends CanvasLayer
# HUD unificado (960x540): estado, misión, objetivo, minimapa, reloj, botones, diálogo, joystick y combate.

const TouchButton = preload("res://scripts/ui/touch_button.gd")
const Joystick = preload("res://scripts/ui/joystick.gd")
const DialogBox = preload("res://scripts/dialog_box.gd")
const SKILL_POSITIONS: Array[Vector2] = [Vector2(672, 454), Vector2(764, 362), Vector2(856, 352)]

var game: Node
var progression: Node
var inventory_ui: Node
var character_ui: Node
var quests_ui: Node
var professions_ui: Node
var pets_ui: Node

var stick: Control
var skill_buttons: Array[Button] = []
var auto_button: Button
var potion_button: Button
var interact_button: Button
var attack_button: Button

var status_panel: PanelContainer
var status_header: Label
var hp_bar: ProgressBar
var hp_value_label: Label
var mp_bar: ProgressBar
var mp_value_label: Label
var exp_bar: ProgressBar
var exp_value_label: Label
var gold_label: Label

var quest_tracker_panel: PanelContainer
var quest_tracker_label: Label
var target_panel: PanelContainer
var target_name_label: Label
var target_hp_bar: ProgressBar
var capture_button: Button
var minimap_panel: ColorRect
var minimap_btn: Button
var zone_label: Label
var clock_bg: ColorRect
var clock_label: Label

var missions_btn: Button
var inventory_btn: Button
var character_btn: Button
var menu_btn: Button
var _hud_mode: String = "exterior"

var dialog_box: Control
var dialogue_portrait: TextureRect
var message_label: Label
var _dialog_choices_box: HBoxContainer
var _dialog_pages: Array[String] = []
var _dialog_page_index: int = 0
var _dialog_portrait_tex: Texture2D = null
var _dialog_page_timer: float = 0.0

var _modal_layer: CanvasLayer
var _menu_overlay: Control
var _revive_layer: CanvasLayer
var _revive_overlay: Control
var _revive_here_button: Button

var _safe_left := 0.0
var _safe_top := 0.0
var _safe_right := 0.0
var _safe_bottom := 0.0

func _ready() -> void:
	layer = 1
	_compute_safe_margins()
	_build_status_panel()
	_build_quest_tracker()
	_build_target_panel()
	_build_minimap_and_clock()
	_build_top_buttons()
	_build_dialog_box()
	_build_controls()
	_build_modals()
	_build_revive_window()

func _compute_safe_margins() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.x <= 0.0 or win_size.y <= 0.0 or safe.size.x <= 0 or safe.size.y <= 0:
		return
	var win_pos := Vector2(DisplayServer.window_get_position())
	var scale_x := 960.0 / win_size.x
	var scale_y := 540.0 / win_size.y
	_safe_left = maxf(0.0, (float(safe.position.x) - win_pos.x) * scale_x)
	_safe_top = maxf(0.0, (float(safe.position.y) - win_pos.y) * scale_y)
	_safe_right = maxf(0.0, (win_pos.x + win_size.x - float(safe.end.x)) * scale_x)
	_safe_bottom = maxf(0.0, (win_pos.y + win_size.y - float(safe.end.y)) * scale_y)

func _hud_pos(base: Vector2) -> Vector2:
	var x := base.x
	var y := base.y
	if base.x < 300.0:
		x += _safe_left
	elif base.x >= 600.0:
		x -= _safe_right
	if base.y < 250.0:
		y += _safe_top
	else:
		y -= _safe_bottom
	return Vector2(x, y)

func _build_status_panel() -> void:
	status_panel = PanelContainer.new()
	status_panel.position = _hud_pos(Vector2(14, 14))
	status_panel.size = Vector2(190, 120)
	add_child(status_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	status_panel.add_child(vbox)

	status_header = Label.new()
	status_header.text = "Aventurero · Aprendiz Nv 1"
	status_header.add_theme_font_size_override("font_size", 11)
	status_header.clip_text = true
	vbox.add_child(status_header)

	var hp_row := _make_bar_row("PV", Color("#b83b3b"))
	hp_bar = hp_row["bar"]
	hp_value_label = hp_row["label"]
	vbox.add_child(hp_row["row"])

	var mp_row := _make_bar_row("PM", Color("#3b6db8"))
	mp_bar = mp_row["bar"]
	mp_value_label = mp_row["label"]
	vbox.add_child(mp_row["row"])

	var exp_row := _make_bar_row("EXP", Color("#c99a3b"))
	exp_bar = exp_row["bar"]
	exp_value_label = exp_row["label"]
	vbox.add_child(exp_row["row"])

	gold_label = Label.new()
	gold_label.text = "Oro: 0"
	gold_label.add_theme_font_size_override("font_size", 11)
	gold_label.add_theme_color_override("font_color", Color("#f2d06b"))
	vbox.add_child(gold_label)

func _make_bar_row(prefix: String, fill_color: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(114, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.14, 0.85)
	bar.add_theme_stylebox_override("background", bg)
	row.add_child(bar)

	var lbl := Label.new()
	lbl.text = "%s 0/0" % prefix
	lbl.custom_minimum_size = Vector2(64, 14)
	lbl.add_theme_font_size_override("font_size", 10)
	row.add_child(lbl)
	return {"row": row, "bar": bar, "label": lbl}

func _build_quest_tracker() -> void:
	quest_tracker_panel = PanelContainer.new()
	quest_tracker_panel.position = _hud_pos(Vector2(14, 142))
	quest_tracker_panel.size = Vector2(190, 60)
	add_child(quest_tracker_panel)

	quest_tracker_label = Label.new()
	quest_tracker_label.text = "MISIÓN\nHabla con Alden"
	quest_tracker_label.add_theme_font_size_override("font_size", 11)
	quest_tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_tracker_panel.add_child(quest_tracker_label)

	var btn := TouchButton.new()
	btn.position = Vector2.ZERO
	btn.size = quest_tracker_panel.size
	btn.flat = true
	btn.pressed.connect(_open_missions)
	quest_tracker_panel.add_child(btn)

func _build_target_panel() -> void:
	target_panel = PanelContainer.new()
	target_panel.position = _hud_pos(Vector2(380, 14))
	target_panel.size = Vector2(200, 40)
	target_panel.visible = false
	add_child(target_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	target_panel.add_child(vbox)

	target_name_label = Label.new()
	target_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_name_label.add_theme_font_size_override("font_size", 11)
	vbox.add_child(target_name_label)

	target_hp_bar = ProgressBar.new()
	target_hp_bar.custom_minimum_size = Vector2(180, 12)
	target_hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#c83e3e")
	target_hp_bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(target_hp_bar)

	capture_button = _button("Capturar", _hud_pos(Vector2(420, 58)), Vector2(120, 34), 12, _on_capture_pressed)
	capture_button.visible = false

func _build_minimap_and_clock() -> void:
	minimap_panel = ColorRect.new()
	minimap_panel.position = _hud_pos(Vector2(790, 14))
	minimap_panel.size = Vector2(156, 100)
	minimap_panel.color = Color("#263c32")
	add_child(minimap_panel)

	zone_label = Label.new()
	zone_label.text = "MINIMAPA\n● Tú\nVilla Roble"
	zone_label.position = minimap_panel.position + Vector2(10, 6)
	zone_label.size = Vector2(136, 88)
	zone_label.add_theme_font_size_override("font_size", 12)
	zone_label.add_theme_color_override("font_color", Color("#e8e5c6"))
	add_child(zone_label)

	minimap_btn = TouchButton.new()
	minimap_btn.position = minimap_panel.position
	minimap_btn.size = minimap_panel.size
	minimap_btn.flat = true
	minimap_btn.pressed.connect(func(): game._show_message("Mapa general: Próximamente"))
	add_child(minimap_btn)

	clock_bg = ColorRect.new()
	clock_bg.position = _hud_pos(Vector2(790, 118))
	clock_bg.size = Vector2(156, 20)
	clock_bg.color = Color(0.08, 0.10, 0.09, 0.65)
	add_child(clock_bg)

	clock_label = Label.new()
	clock_label.position = clock_bg.position
	clock_label.size = Vector2(150, 20)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.text = "Día 1 · 08:00"
	clock_label.add_theme_font_size_override("font_size", 12)
	clock_label.add_theme_color_override("font_color", Color("#f0ead2"))
	add_child(clock_label)

func _build_top_buttons() -> void:
	missions_btn = _button("Misiones", _hud_pos(Vector2(644, 142)), Vector2(98, 44), 13, _open_missions)
	inventory_btn = _button("Mochila", _hud_pos(Vector2(746, 142)), Vector2(98, 44), 13, _toggle_inventory)
	character_btn = _button("Personaje", _hud_pos(Vector2(848, 142)), Vector2(98, 44), 13, _toggle_character)
	menu_btn = _button("Menú", _hud_pos(Vector2(848, 192)), Vector2(98, 44), 13, _open_menu)

func _build_dialog_box() -> void:
	dialog_box = DialogBox.new()
	dialog_box.position = _hud_pos(Vector2(196, 396))
	dialog_box.size = Vector2(464, 130)
	add_child(dialog_box)

	dialogue_portrait = TextureRect.new()
	dialogue_portrait.position = Vector2(14, 14)
	dialogue_portrait.size = Vector2(76, 76)
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_portrait.visible = false
	dialog_box.add_child(dialogue_portrait)

	message_label = Label.new()
	message_label.position = Vector2(20, 14)
	message_label.size = Vector2(424, 102)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.clip_text = true
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 14)
	message_label.add_theme_color_override("font_color", Color("#fff5d9"))
	dialog_box.add_child(message_label)

	_dialog_choices_box = HBoxContainer.new()
	_dialog_choices_box.position = _hud_pos(Vector2(196, 348))
	_dialog_choices_box.size = Vector2(464, 42)
	_dialog_choices_box.add_theme_constant_override("separation", 8)
	_dialog_choices_box.visible = false
	add_child(_dialog_choices_box)

func _build_controls() -> void:
	stick = Joystick.new()
	stick.position = _hud_pos(Vector2(24, 356))
	stick.size = Vector2(160, 160)
	add_child(stick)

	potion_button = _button("Poción\n0", _hud_pos(Vector2(672, 318)), Vector2(84, 58), 12, _use_quick_potion)
	auto_button = _button("Auto\nno", _hud_pos(Vector2(672, 384)), Vector2(84, 58), 13, _toggle_auto)
	for i in SKILL_POSITIONS.size():
		skill_buttons.append(_button("", _hud_pos(SKILL_POSITIONS[i]), Vector2(84, 72), 13, func(): game.combat_manager.prepare_skill(i)))
	interact_button = _button("Interactuar", _hud_pos(Vector2(764, 448)), Vector2(76, 76), 13, func(): game._interact())
	attack_button = _button("⚔", _hud_pos(Vector2(856, 436)), Vector2(88, 88), 30, func(): game.combat_manager.attack())

func _build_modals() -> void:
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 10
	add_child(_modal_layer)

	# Ventana de Menú
	_menu_overlay = _create_window_overlay(Vector2(300, 60), Vector2(360, 420), "Menú", func(): _menu_overlay.hide())
	var menu_vbox := _menu_overlay.get_node("Window/VBox")
	menu_vbox.add_child(_modal_button("Misiones", func():
		_menu_overlay.hide()
		_open_missions()))
	menu_vbox.add_child(_modal_button("Mochila", func():
		_menu_overlay.hide()
		_toggle_inventory()))
	menu_vbox.add_child(_modal_button("Personaje", func():
		_menu_overlay.hide()
		_toggle_character()))
	menu_vbox.add_child(_modal_button("Guardar partida", func():
		game._save_game()
		_menu_overlay.hide()
		game._show_message("Partida guardada.")))
	menu_vbox.add_child(_modal_button("Profesiones", func():
		_menu_overlay.hide()
		if professions_ui != null:
			professions_ui.open_overview()))
	menu_vbox.add_child(_modal_button("Mascotas", func():
		_menu_overlay.hide()
		if pets_ui != null:
			pets_ui.open_window()))
	for item in ["Mapa (Próximamente)", "Configuración (Próximamente)"]:
		var btn := _modal_button(item, func(): pass)
		btn.disabled = true
		menu_vbox.add_child(btn)
	_modal_layer.add_child(_menu_overlay)

func _build_revive_window() -> void:
	_revive_layer = CanvasLayer.new()
	_revive_layer.layer = 20
	add_child(_revive_layer)

	_revive_overlay = Control.new()
	_revive_overlay.size = Vector2(960, 540)
	_revive_overlay.visible = false
	_revive_overlay.add_to_group("ventanas")
	_revive_layer.add_child(_revive_overlay)

	var blocker := ColorRect.new()
	blocker.size = Vector2(960, 540)
	blocker.color = Color(0, 0, 0, 0.65)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_revive_overlay.add_child(blocker)

	var panel := PanelContainer.new()
	panel.position = Vector2(330, 175)
	panel.size = Vector2(300, 180)
	_revive_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Has caído"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	_revive_here_button = _modal_button("", func():
		if game.inventory.consume("pluma"):
			game._revive(false))
	vbox.add_child(_revive_here_button)
	vbox.add_child(_modal_button("Volver a Villa Roble", func(): game._revive(true)))

func _create_window_overlay(pos: Vector2, win_size: Vector2, title_text: String, on_close: Callable) -> Control:
	var overlay := Control.new()
	overlay.size = Vector2(960, 540)
	overlay.visible = false
	overlay.add_to_group("ventanas")

	var blocker := ColorRect.new()
	blocker.size = Vector2(960, 540)
	blocker.color = Color(0, 0, 0, 0.55)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(blocker)

	var panel := PanelContainer.new()
	panel.name = "Window"
	panel.position = pos
	panel.size = win_size
	_apply_window_style(panel)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	header.add_child(title)

	var close_btn := _modal_button("Cerrar", on_close)
	close_btn.custom_minimum_size = Vector2(84, 44)
	header.add_child(close_btn)
	return overlay

func _apply_window_style(p: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", style)

func _modal_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _button(text: String, pos: Vector2, button_size: Vector2, font: int, action: Callable) -> Button:
	var b := TouchButton.new()
	b.text = text
	b.position = pos
	b.size = button_size
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_disabled_color", Color(0.78, 0.76, 0.70, 0.88))
	var disabled_style := StyleBoxFlat.new()
	disabled_style.bg_color = Color(0.15, 0.15, 0.17, 0.78)
	disabled_style.border_color = Color(0.38, 0.38, 0.42, 0.65)
	disabled_style.set_border_width_all(1)
	disabled_style.set_corner_radius_all(4)
	b.add_theme_stylebox_override("disabled", disabled_style)
	b.pressed.connect(action)
	add_child(b)
	return b

func close_all_windows() -> void:
	for w in get_tree().get_nodes_in_group("ventanas"):
		if is_instance_valid(w):
			w.hide()
	get_tree().call_group("joysticks", "release")

func _open_window(overlay: Control) -> void:
	var should_show := not overlay.visible
	close_all_windows()
	overlay.visible = should_show

func _open_missions() -> void:
	if quests_ui != null:
		quests_ui.toggle_window()

func _open_menu() -> void:
	_open_window(_menu_overlay)

func _toggle_inventory() -> void:
	if inventory_ui != null:
		inventory_ui.toggle_window()

func _toggle_character() -> void:
	if character_ui != null:
		character_ui.toggle_window()

func _use_quick_potion() -> void:
	if game.inventory != null and game.player != null:
		game.inventory.use_first("pocion", game.player)

func _toggle_auto() -> void:
	var combat = game.combat_manager
	combat.auto_attack = not combat.auto_attack
	auto_button.text = "Auto\nsí" if combat.auto_attack else "Auto\nno"

func set_hud_mode(mode: String) -> void:
	_hud_mode = mode
	var is_exterior := (mode == "exterior")
	var is_pasillo := (mode == "pasillo")

	if status_panel != null:
		status_panel.visible = not is_pasillo
	if quest_tracker_panel != null:
		quest_tracker_panel.visible = is_exterior
	if minimap_panel != null:
		minimap_panel.visible = is_exterior
	if minimap_btn != null:
		minimap_btn.visible = is_exterior
	if zone_label != null:
		zone_label.visible = is_exterior
	if clock_bg != null:
		clock_bg.visible = is_exterior
	if clock_label != null:
		clock_label.visible = is_exterior
	if missions_btn != null:
		missions_btn.visible = is_exterior
	if inventory_btn != null:
		inventory_btn.visible = is_exterior
	if character_btn != null:
		character_btn.visible = is_exterior
	if menu_btn != null:
		menu_btn.visible = not is_pasillo
	if potion_button != null:
		potion_button.visible = is_exterior
	if auto_button != null:
		auto_button.visible = is_exterior
	if attack_button != null:
		attack_button.visible = is_exterior
	for b in skill_buttons:
		if not is_exterior:
			b.visible = false
	if not is_exterior:
		if target_panel != null:
			target_panel.visible = false
		if capture_button != null:
			capture_button.visible = false

func set_time(day_num: int, hour: int, minute: int) -> void:
	if clock_label != null:
		clock_label.text = "Día %d · %02d:%02d" % [day_num, hour, minute]

func set_zone_name(zone_name: String) -> void:
	if zone_label != null:
		zone_label.text = "MINIMAPA\n● Tú\n" + zone_name

func set_quest_text(text: String) -> void:
	if quest_tracker_label != null:
		quest_tracker_label.text = text

func show_message(message: String, portrait: Texture2D = null, choices: Array = []) -> void:
	if message_label == null or dialog_box == null:
		return
	_clear_dialog_choices()
	_dialog_portrait_tex = portrait
	var has_portrait := portrait != null
	if dialogue_portrait != null:
		dialogue_portrait.texture = portrait
		dialogue_portrait.visible = has_portrait
	if has_portrait:
		message_label.position = Vector2(104, 14)
		message_label.size = Vector2(346, 102)
	else:
		message_label.position = Vector2(20, 14)
		message_label.size = Vector2(424, 102)

	_dialog_pages = _paginate_text(message, message_label.size.x, message_label.size.y)
	_dialog_page_index = 0
	_dialog_page_timer = 5.0
	_show_current_page()
	dialog_box.show_box()

	if not choices.is_empty() and _dialog_choices_box != null:
		for c in choices:
			if c is Dictionary:
				var lbl := str(c.get("label", ""))
				var act: Callable = c.get("action", Callable())
				var btn := _modal_button(lbl, func():
					_clear_dialog_choices()
					if act.is_valid():
						act.call())
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.add_theme_font_size_override("font_size", 12)
				_dialog_choices_box.add_child(btn)
		_dialog_choices_box.visible = true

func _clear_dialog_choices() -> void:
	if _dialog_choices_box == null:
		return
	for ch in _dialog_choices_box.get_children():
		ch.queue_free()
	_dialog_choices_box.visible = false

func _show_current_page() -> void:
	if _dialog_pages.is_empty():
		message_label.text = ""
		return
	message_label.text = _dialog_pages[_dialog_page_index]

func _paginate_text(text: String, max_width: float, max_height: float) -> Array[String]:
	var font := message_label.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var font_size := 14
	var line_height := font.get_height(font_size)
	var max_lines := maxi(1, int(max_height / line_height))

	var paragraphs := text.split("\n")
	var all_lines: Array[String] = []
	for p in paragraphs:
		if p.is_empty():
			all_lines.append("")
			continue
		var words := p.split(" ")
		var current_line := ""
		for w in words:
			var candidate := w if current_line.is_empty() else current_line + " " + w
			var width := font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if width <= max_width or current_line.is_empty():
				current_line = candidate
			else:
				all_lines.append(current_line)
				current_line = w
		if not current_line.is_empty():
			all_lines.append(current_line)

	var pages: Array[String] = []
	var page_lines: Array[String] = []
	for line in all_lines:
		page_lines.append(line)
		if page_lines.size() >= max_lines:
			pages.append("\n".join(page_lines))
			page_lines.clear()
	if not page_lines.is_empty():
		pages.append("\n".join(page_lines))
	return pages

func hide_message() -> void:
	_dialog_pages.clear()
	_dialog_page_index = 0
	_clear_dialog_choices()
	if dialog_box != null:
		dialog_box.hide_box()

func show_revive(feathers: int) -> void:
	close_all_windows()
	_revive_here_button.text = "Revivir aquí (plumas: %d)" % feathers
	_revive_here_button.disabled = feathers == 0
	_revive_overlay.visible = true

func hide_revive() -> void:
	if _revive_overlay != null:
		_revive_overlay.visible = false

func _process(delta: float) -> void:
	if _dialog_pages.size() > 1 and dialog_box != null and dialog_box.visible:
		_dialog_page_timer -= delta
		if _dialog_page_timer <= 0.0:
			if _dialog_page_index + 1 < _dialog_pages.size():
				_dialog_page_index += 1
				_dialog_page_timer = 5.0
				_show_current_page()
			else:
				hide_message()
	if game == null or progression == null:
		return
	_update_status_panel()
	_update_target_panel()
	_update_quick_potion()
	_update_interact_button()
	_update_skill_buttons()

func _update_status_panel() -> void:
	var p = game.player
	if p == null:
		return
	var lvl: int = progression.level()
	var display_name: String = game.character_name if "character_name" in game else "Aventurero"
	status_header.text = "%s · %s Nv %d" % [display_name, progression.job, lvl]

	hp_bar.max_value = maxf(1.0, float(p.max_health))
	hp_bar.value = float(p.health)
	hp_value_label.text = "PV %d/%d" % [p.health, p.max_health]

	var max_mp := float(progression.max_mp())
	mp_bar.max_value = maxf(1.0, max_mp)
	mp_bar.value = float(progression.mp)
	mp_value_label.text = "PM %d/%d" % [int(progression.mp), int(max_mp)]

	var prev_exp := float(10 * lvl * (lvl - 1))
	var next_exp := float(progression.next_level_experience())
	exp_bar.max_value = maxf(1.0, next_exp - prev_exp)
	exp_bar.value = clampf(float(game.experience) - prev_exp, 0.0, exp_bar.max_value)
	exp_value_label.text = "EXP %d/%d" % [game.experience, int(next_exp)]

	gold_label.text = "Oro: %d" % game.gold
	var p_status: String = p.status_text() if p.has_method("status_text") else ""
	if not p_status.is_empty():
		gold_label.text += " · " + p_status

func _on_capture_pressed() -> void:
	if game != null and game.has_method("try_capture_target"):
		game.try_capture_target()

func _update_target_panel() -> void:
	if _hud_mode != "exterior":
		target_panel.visible = false
		capture_button.visible = false
		return
	var t = game.combat_manager.current_target if game.combat_manager != null else null
	if is_instance_valid(t):
		target_panel.visible = true
		var tag: String = t.display_tag() if t.has_method("display_tag") else ""
		var st: String = t.status_text() if t.has_method("status_text") else ""
		var name_text := "%s Nv%d" % [t.enemy_name, int(t.get("level"))]
		if not tag.is_empty():
			name_text += " " + tag
		if not st.is_empty():
			name_text += " · " + st
		target_name_label.text = "%s (%d/%d)" % [name_text, t.health, t.max_health]
		target_hp_bar.max_value = maxf(1.0, float(t.max_health))
		target_hp_bar.value = float(t.health)
		capture_button.visible = t.has_method("can_capture") and t.can_capture()
	else:
		target_panel.visible = false
		capture_button.visible = false

func _update_quick_potion() -> void:
	if game.inventory == null or game.player == null:
		return
	var count: int = game.inventory.count("pocion")
	potion_button.text = "Poción\n%d" % count
	potion_button.disabled = count <= 0 or game.player.is_defeated or game.player.health >= game.player.max_health

func _update_interact_button() -> void:
	if not game.has_method("get_interact_context"):
		return
	var ctx: Dictionary = game.get_interact_context()
	var enabled := bool(ctx.get("enabled", false))
	interact_button.text = str(ctx.get("label", "Interactuar"))
	interact_button.disabled = not enabled
	if _hud_mode == "pasillo":
		interact_button.visible = enabled
	else:
		interact_button.visible = true

func _update_skill_buttons() -> void:
	if _hud_mode != "exterior":
		for b in skill_buttons:
			b.visible = false
		return
	for i in skill_buttons.size():
		var s: Dictionary = progression.skill(i)
		var b := skill_buttons[i]
		b.visible = not s.is_empty()
		if not b.visible:
			continue
		b.disabled = not progression.can_use(i)
		if progression.level() < int(s["level"]):
			b.text = "Nivel %d" % int(s["level"])
		elif progression.cooldowns[i] > 0.0:
			b.text = "%d s" % ceili(progression.cooldowns[i])
		else:
			b.text = str(s["name"]).replace(" ", "\n")

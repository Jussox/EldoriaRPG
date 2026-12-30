extends CanvasLayer
# Pantalla de inicio (Continuar / Nueva partida) y creación de personaje (960x540, sin imágenes).

signal continue_requested
signal new_game_confirmed(character_data: Dictionary)

const CATEGORIES := [
	{"key": "gender", "label": "Género", "options": ["Masculino", "Femenino", "Otro"]},
	{"key": "face", "label": "Rostro", "options": ["Rostro 1", "Rostro 2", "Rostro 3"]},
	{"key": "eyes", "label": "Ojos", "options": ["Ojos 1", "Ojos 2", "Ojos 3"]},
	{"key": "hair", "label": "Cabello", "options": ["Corto", "Medio", "Largo"]},
	{"key": "hair_color", "label": "Color de cabello", "options": ["Castaño", "Rubio", "Negro"]},
	{"key": "skin_tone", "label": "Tono de piel", "options": ["Claro", "Medio", "Oscuro"]},
	{"key": "outfit", "label": "Ropa", "options": ["Túnica", "Chaleco", "Capa"]},
	{"key": "accessory", "label": "Accesorios", "options": ["Ninguno", "Colgante", "Gafas"]},
]

const HAIR_COLORS := {
	"Castaño": Color("#6d4628"),
	"Rubio": Color("#d9b45b"),
	"Negro": Color("#232329"),
}
const SKIN_COLORS := {
	"Claro": Color("#f1cfb4"),
	"Medio": Color("#d5a27a"),
	"Oscuro": Color("#8c5e3c"),
}
const OUTFIT_COLORS := {
	"Túnica": Color("#4b6b8a"),
	"Chaleco": Color("#6d5840"),
	"Capa": Color("#7a3946"),
}

var has_existing_save: bool = false

var _menu_view: Control
var _confirm_overlay: Control
var _creation_view: Control
var _continue_button: Button
var _name_input: LineEdit
var _confirm_char_button: Button

var _preview_name: Label
var _preview_hair: ColorRect
var _preview_head: ColorRect
var _preview_eyes: Label
var _preview_body: ColorRect
var _preview_accessory: Label
var _preview_summary: Label

var _category_buttons := {}
var _selection := {
	"name": "Aventurero",
	"gender": "Masculino",
	"face": "Rostro 1",
	"eyes": "Ojos 1",
	"hair": "Corto",
	"hair_color": "Castaño",
	"skin_tone": "Claro",
	"outfit": "Túnica",
	"accessory": "Ninguno",
}

func _ready() -> void:
	layer = 30
	_build_menu_view()
	_build_confirm_overlay()
	_build_creation_view()
	_show_menu()

func _style_panel(p: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.09, 0.08, 0.98)
	style.border_color = Color("#b98250")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", style)

func _build_menu_view() -> void:
	_menu_view = Control.new()
	_menu_view.size = Vector2(960, 540)
	_menu_view.add_to_group("ventanas")
	add_child(_menu_view)

	var bg := ColorRect.new()
	bg.size = Vector2(960, 540)
	bg.color = Color(0.08, 0.11, 0.09, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_view.add_child(bg)

	var panel := PanelContainer.new()
	panel.position = Vector2(300, 120)
	panel.size = Vector2(360, 290)
	_style_panel(panel)
	_menu_view.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "ELDORIA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#f3dfb4"))
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Villa Roble"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("#c9b996"))
	vbox.add_child(subtitle)

	_continue_button = _make_button("Continuar", func():
		hide()
		_menu_view.hide()
		continue_requested.emit())
	_continue_button.disabled = not has_existing_save
	vbox.add_child(_continue_button)

	vbox.add_child(_make_button("Nueva partida", _on_new_game_pressed))

func _build_confirm_overlay() -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.size = Vector2(960, 540)
	_confirm_overlay.visible = false
	_confirm_overlay.add_to_group("ventanas")
	add_child(_confirm_overlay)

	var dim := ColorRect.new()
	dim.size = Vector2(960, 540)
	dim.color = Color(0, 0, 0, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(260, 175)
	panel.size = Vector2(440, 190)
	_style_panel(panel)
	_confirm_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var msg := Label.new()
	msg.text = "Ya existe una partida guardada.\n¿Iniciar una nueva partida? Se guardará una copia aparte de tu partida actual."
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(msg)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row)

	row.add_child(_make_button("Cancelar", func():
		_confirm_overlay.hide()))
	row.add_child(_make_button("Sí, crear nueva", func():
		_confirm_overlay.hide()
		_show_creation()))

func _build_creation_view() -> void:
	_creation_view = Control.new()
	_creation_view.size = Vector2(960, 540)
	_creation_view.visible = false
	_creation_view.add_to_group("ventanas")
	add_child(_creation_view)

	var bg := ColorRect.new()
	bg.size = Vector2(960, 540)
	bg.color = Color(0.08, 0.11, 0.09, 0.96)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_creation_view.add_child(bg)

	var header := Label.new()
	header.text = "Creación de personaje"
	header.position = Vector2(24, 14)
	header.size = Vector2(912, 34)
	header.add_theme_font_size_override("font_size", 22)
	header.add_theme_color_override("font_color", Color("#f3dfb4"))
	_creation_view.add_child(header)

	# Vista previa a la izquierda
	var preview_panel := PanelContainer.new()
	preview_panel.position = Vector2(24, 56)
	preview_panel.size = Vector2(280, 412)
	_style_panel(preview_panel)
	_creation_view.add_child(preview_panel)

	var preview_vbox := VBoxContainer.new()
	preview_vbox.add_theme_constant_override("separation", 8)
	preview_panel.add_child(preview_vbox)

	_preview_name = Label.new()
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_name.add_theme_font_size_override("font_size", 18)
	_preview_name.add_theme_color_override("font_color", Color("#fff5d9"))
	preview_vbox.add_child(_preview_name)

	var avatar_frame := Control.new()
	avatar_frame.custom_minimum_size = Vector2(240, 210)
	preview_vbox.add_child(avatar_frame)

	var frame_bg := ColorRect.new()
	frame_bg.position = Vector2(40, 4)
	frame_bg.size = Vector2(160, 200)
	frame_bg.color = Color(0.18, 0.21, 0.18, 0.9)
	avatar_frame.add_child(frame_bg)

	_preview_hair = ColorRect.new()
	_preview_hair.position = Vector2(82, 22)
	_preview_hair.size = Vector2(76, 32)
	avatar_frame.add_child(_preview_hair)

	_preview_head = ColorRect.new()
	_preview_head.position = Vector2(88, 42)
	_preview_head.size = Vector2(64, 62)
	avatar_frame.add_child(_preview_head)

	_preview_eyes = Label.new()
	_preview_eyes.position = Vector2(88, 60)
	_preview_eyes.size = Vector2(64, 24)
	_preview_eyes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_eyes.add_theme_font_size_override("font_size", 16)
	_preview_eyes.add_theme_color_override("font_color", Color("#1b1b20"))
	avatar_frame.add_child(_preview_eyes)

	_preview_body = ColorRect.new()
	_preview_body.position = Vector2(74, 108)
	_preview_body.size = Vector2(92, 82)
	avatar_frame.add_child(_preview_body)

	_preview_accessory = Label.new()
	_preview_accessory.position = Vector2(40, 174)
	_preview_accessory.size = Vector2(160, 24)
	_preview_accessory.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_accessory.add_theme_font_size_override("font_size", 12)
	_preview_accessory.add_theme_color_override("font_color", Color("#f2d06b"))
	avatar_frame.add_child(_preview_accessory)

	_preview_summary = Label.new()
	_preview_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_summary.add_theme_font_size_override("font_size", 12)
	_preview_summary.add_theme_color_override("font_color", Color("#ddd5be"))
	_preview_summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_vbox.add_child(_preview_summary)

	# Opciones a la derecha
	var options_panel := PanelContainer.new()
	options_panel.position = Vector2(320, 56)
	options_panel.size = Vector2(616, 412)
	_style_panel(options_panel)
	_creation_view.add_child(options_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options_panel.add_child(scroll)

	var opts_vbox := VBoxContainer.new()
	opts_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(opts_vbox)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	opts_vbox.add_child(name_row)

	var name_lbl := Label.new()
	name_lbl.text = "Nombre"
	name_lbl.custom_minimum_size = Vector2(130, 36)
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_row.add_child(name_lbl)

	_name_input = LineEdit.new()
	_name_input.text = str(_selection["name"])
	_name_input.placeholder_text = "Escribe tu nombre"
	_name_input.max_length = 20
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.custom_minimum_size = Vector2(200, 36)
	_name_input.text_changed.connect(func(new_text: String):
		_selection["name"] = new_text.strip_edges()
		_refresh_preview())
	name_row.add_child(_name_input)

	for cat in CATEGORIES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		opts_vbox.add_child(row)

		var lbl := Label.new()
		lbl.text = str(cat["label"])
		lbl.custom_minimum_size = Vector2(130, 40)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(lbl)

		var buttons: Array[Button] = []
		var key := str(cat["key"])
		for opt in cat["options"]:
			var opt_str := str(opt)
			var btn := _make_button(opt_str, func():
				_selection[key] = opt_str
				_refresh_option_highlights()
				_refresh_preview())
			btn.custom_minimum_size = Vector2(128, 40)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(btn)
			buttons.append(btn)
		_category_buttons[key] = buttons

	# Botones inferiores
	var back_btn := _make_button("Volver", _show_menu)
	back_btn.position = Vector2(24, 480)
	back_btn.size = Vector2(120, 44)
	_creation_view.add_child(back_btn)

	_confirm_char_button = _make_button("Confirmar", _on_confirm_character)
	_confirm_char_button.position = Vector2(776, 480)
	_confirm_char_button.size = Vector2(160, 44)
	_creation_view.add_child(_confirm_char_button)

	_refresh_option_highlights()
	_refresh_preview()

func _make_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _show_menu() -> void:
	_creation_view.hide()
	_confirm_overlay.hide()
	_continue_button.disabled = not has_existing_save
	_menu_view.show()

func _on_new_game_pressed() -> void:
	if has_existing_save:
		_confirm_overlay.show()
	else:
		_show_creation()

func _show_creation() -> void:
	_menu_view.hide()
	_confirm_overlay.hide()
	_creation_view.show()
	_refresh_option_highlights()
	_refresh_preview()

func _refresh_option_highlights() -> void:
	for cat in CATEGORIES:
		var key := str(cat["key"])
		var current := str(_selection[key])
		var btns: Array = _category_buttons.get(key, [])
		for b in btns:
			var btn := b as Button
			if btn.text == current:
				var sel_style := StyleBoxFlat.new()
				sel_style.bg_color = Color("#8b5a32")
				sel_style.border_color = Color("#f3dfb4")
				sel_style.set_border_width_all(2)
				sel_style.set_corner_radius_all(4)
				btn.add_theme_stylebox_override("normal", sel_style)
				btn.add_theme_stylebox_override("hover", sel_style)
				btn.add_theme_stylebox_override("pressed", sel_style)
			else:
				btn.remove_theme_stylebox_override("normal")
				btn.remove_theme_stylebox_override("hover")
				btn.remove_theme_stylebox_override("pressed")

func _refresh_preview() -> void:
	var char_name := str(_selection["name"]).strip_edges()
	_preview_name.text = char_name if not char_name.is_empty() else "(Sin nombre)"
	_confirm_char_button.disabled = char_name.is_empty()

	_preview_hair.color = HAIR_COLORS.get(str(_selection["hair_color"]), Color("#6d4628"))
	match str(_selection["hair"]):
		"Corto":
			_preview_hair.position = Vector2(82, 24)
			_preview_hair.size = Vector2(76, 26)
		"Medio":
			_preview_hair.position = Vector2(78, 22)
			_preview_hair.size = Vector2(84, 54)
		"Largo":
			_preview_hair.position = Vector2(74, 22)
			_preview_hair.size = Vector2(92, 92)

	_preview_head.color = SKIN_COLORS.get(str(_selection["skin_tone"]), Color("#f1cfb4"))
	match str(_selection["eyes"]):
		"Ojos 1":
			_preview_eyes.text = "•   •"
		"Ojos 2":
			_preview_eyes.text = "o   o"
		"Ojos 3":
			_preview_eyes.text = "-   -"

	_preview_body.color = OUTFIT_COLORS.get(str(_selection["outfit"]), Color("#4b6b8a"))
	var acc := str(_selection["accessory"])
	_preview_accessory.text = "" if acc == "Ninguno" else "Accesorio: %s" % acc

	_preview_summary.text = "%s · %s · %s\nCabello: %s (%s)\nPiel: %s · Ropa: %s\nAccesorios: %s" % [
		str(_selection["gender"]),
		str(_selection["face"]),
		str(_selection["eyes"]),
		str(_selection["hair"]),
		str(_selection["hair_color"]),
		str(_selection["skin_tone"]),
		str(_selection["outfit"]),
		acc,
	]

func _on_confirm_character() -> void:
	var char_name := str(_selection["name"]).strip_edges()
	if char_name.is_empty():
		return
	_selection["name"] = char_name
	_creation_view.hide()
	hide()
	new_game_confirmed.emit(_selection.duplicate(true))

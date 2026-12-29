extends CanvasLayer
# Ventana de personaje: atributos, elección de clase y árbol de habilidades.

const Data = preload("res://scripts/data/classes.gd")
const Progression = preload("res://scripts/progression/progression.gd")

var progression: Node
var panel: PanelContainer
var box: VBoxContainer
var _pending_class := ""

func _ready() -> void:
	layer = 6
	var open := _button("Personaje", _toggle)
	open.position = Vector2(848, 122)
	open.size = Vector2(98, 44)
	add_child(open)
	panel = PanelContainer.new()
	panel.position = Vector2(230, 30)
	panel.size = Vector2(500, 440)
	panel.visible = false
	panel.add_to_group("ventanas")
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	progression.changed.connect(refresh)
	progression.leveled_up.connect(func(_l): refresh())

func _toggle() -> void:
	var show_it := not panel.visible
	for w in get_tree().get_nodes_in_group("ventanas"):
		w.hide()
	panel.visible = show_it
	_pending_class = ""
	refresh()

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b

func _label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)

func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	box.add_child(grid)
	return grid

func refresh() -> void:
	if not panel.visible:
		return
	for c in box.get_children():
		c.queue_free()
	box.add_child(_button("Cerrar", panel.hide))
	_label("%s · Nivel %d · EXP %d / %d" % [progression.job, progression.level(), progression.game.experience, progression.next_level_experience()])
	_label("Puntos de atributo: %d" % progression.attribute_points())
	var attributes := _grid(3)
	for k in Progression.ATTRS:
		var b := _button("%s %d   +" % [k, progression.attrs[k]], progression.add_attribute.bind(k))
		b.disabled = progression.attribute_points() <= 0
		attributes.add_child(b)
	_label("STR ataque · AGI velocidad · VIT vida y defensa · INT maná y magia · DEX arquería · LUK crítico")
	if progression.job == "Aprendiz":
		_class_section()
	else:
		_tree_section()

func _class_section() -> void:
	if progression.level() < Data.CLASS_LEVEL:
		_label("Podrás elegir clase en el nivel %d." % Data.CLASS_LEVEL)
		return
	_label("Elige tu clase (toca dos veces para confirmar):")
	var grid := _grid(3)
	for c in Data.CLASSES:
		var text: String = "¿Confirmar?" if c == _pending_class else c
		grid.add_child(_button(text, _pick.bind(c)))
	if _pending_class != "":
		_label("%s: %s" % [_pending_class, Data.CLASSES[_pending_class]["info"]])

func _pick(value: String) -> void:
	if _pending_class == value:
		progression.choose_class(value)
	else:
		_pending_class = value
		refresh()

func _tree_section() -> void:
	var data: Dictionary = progression.class_data()
	_label(data["info"])
	_label("Árbol de habilidades · Puntos: %d" % progression.tree_points())
	_node("tree_skill", data["tree_skill"]["name"] + " (habilidad)", true)
	_node("passive", "↳ %s: %s" % [data["passive"]["name"], data["passive"]["text"]], progression.unlocked.has("tree_skill"))

func _node(id: String, text: String, available: bool) -> void:
	var owned: bool = progression.unlocked.has(id)
	var b := _button(text + (" ✓" if owned else ""), progression.unlock.bind(id))
	b.disabled = owned or not available or progression.tree_points() <= 0
	box.add_child(b)

extends CanvasLayer
# Controles táctiles de combate: joystick, atacar, interactuar, auto y habilidades.

const TouchButton = preload("res://scripts/ui/touch_button.gd")
const Joystick = preload("res://scripts/ui/joystick.gd")
const SKILL_POSITIONS: Array[Vector2] = [Vector2(672, 454), Vector2(764, 362), Vector2(856, 352)]

var game: Node
var progression: Node
var skill_buttons: Array[Button] = []
var auto_button: Button

func _ready() -> void:
	var stick := Joystick.new()
	stick.position = Vector2(24, 356)
	stick.size = Vector2(160, 160)
	add_child(stick)
	_button("⚔", Vector2(856, 436), Vector2(88, 88), 30, func(): game.combat_manager.attack())
	_button("E", Vector2(764, 448), Vector2(76, 76), 24, func(): game._interact())
	auto_button = _button("Auto\nno", Vector2(672, 384), Vector2(84, 58), 13, _toggle_auto)
	for i in SKILL_POSITIONS.size():
		skill_buttons.append(_button("", SKILL_POSITIONS[i], Vector2(84, 72), 13, progression.use_skill.bind(i)))

func _button(text: String, pos: Vector2, button_size: Vector2, font: int, action: Callable) -> Button:
	var b := TouchButton.new()
	b.text = text
	b.position = pos
	b.size = button_size
	b.add_theme_font_size_override("font_size", font)
	b.pressed.connect(action)
	add_child(b)
	return b

func _toggle_auto() -> void:
	var combat = game.combat_manager
	combat.auto_attack = not combat.auto_attack
	auto_button.text = "Auto\nsí" if combat.auto_attack else "Auto\nno"

func _process(_delta: float) -> void:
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

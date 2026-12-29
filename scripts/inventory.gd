extends Node
# Inventario, equipo y pendientes. Los objetos de ITEMS son PROVISIONALES.

signal changed

const RARITIES := ["Común", "Poco común", "Raro", "Épico", "Legendario", "Mítico"]
const EQUIP := ["arma", "secundaria", "casco", "armadura", "guantes", "botas", "accesorio1", "accesorio2"]
const STACK := 99
const ITEMS := {
	"espada": {"n": "Espada de práctica", "cat": "Armas", "slot": "arma", "atk": 4},
	"escudo": {"n": "Escudo de madera", "cat": "Armaduras", "slot": "secundaria", "def": 2},
	"tunica": {"n": "Túnica de aprendiz", "cat": "Armaduras", "slot": "armadura", "def": 1, "hp": 10},
	"anillo": {"n": "Anillo simple", "cat": "Armaduras", "slot": "accesorio", "hp": 5, "r": 1},
	"pocion": {"n": "Poción menor", "cat": "Consumibles", "heal": 30},
	"pluma": {"n": "Pluma de resurrección", "cat": "Consumibles"},
	"gel": {"n": "Gel", "cat": "Materiales"},
	"hierba": {"n": "Hierba silvestre", "cat": "Materiales"},
}

var capacity := 30  # ampliable
var bag: Array = []  # [{id, q}]
var pending: Array = []  # se entregan al liberar espacio (banco: etapa 8)
var equipped := {}

func add(id: String, amount := 1) -> void:
	var left := _store(id, amount)
	if left > 0:
		pending.append({"id": id, "q": left})
	changed.emit()

func _store(id: String, amount: int) -> int:
	var max_q: int = 1 if ITEMS[id].has("slot") else STACK
	for s in bag:
		if s.id == id and s.q < max_q:
			var n := mini(amount, max_q - int(s.q))
			s.q += n
			amount -= n
	while amount > 0 and bag.size() < capacity:
		var n := mini(amount, max_q)
		bag.append({"id": id, "q": n})
		amount -= n
	return amount

func claim_pending() -> void:
	var old := pending
	pending = []
	for p in old:
		add(p.id, p.q)

func take(index: int) -> void:
	bag[index].q -= 1
	if bag[index].q <= 0:
		bag.remove_at(index)

func count(id: String) -> int:
	var total := 0
	for s in bag:
		if s.id == id:
			total += int(s.q)
	return total

func consume(id: String) -> bool:
	for index in bag.size():
		if bag[index].id == id:
			take(index)
			claim_pending()
			changed.emit()
			return true
	return false

func use_item(index: int, player: Node) -> bool:
	if index < 0 or index >= bag.size() or player == null:
		return false
	var d: Dictionary = ITEMS[bag[index].id]
	if not d.has("heal"):
		return false
	if player.is_defeated or player.health >= player.max_health:
		return false
	player.health = mini(player.max_health, player.health + int(d.heal))
	player.health_changed.emit(player.health, player.max_health)
	take(index)
	claim_pending()
	changed.emit()
	return true

func use_first(id: String, player: Node) -> bool:
	for index in bag.size():
		if bag[index].id == id:
			return use_item(index, player)
	return false

func slot_for(id: String) -> String:
	var slot: String = ITEMS[id].slot
	if slot == "accesorio":
		slot = "accesorio1" if not equipped.has("accesorio1") else "accesorio2"
	return slot

func equip(index: int) -> void:
	var id: String = bag[index].id
	var slot := slot_for(id)
	take(index)
	if equipped.has(slot):
		_store(equipped[slot], 1)  # siempre cabe: se acaba de liberar una casilla
	equipped[slot] = id
	claim_pending()
	changed.emit()

func unequip(slot: String) -> bool:
	if bag.size() >= capacity:
		return false
	_store(equipped[slot], 1)
	equipped.erase(slot)
	changed.emit()
	return true

func bonus(stat: String) -> int:
	var total := 0
	for id in equipped.values():
		total += int(ITEMS[id].get(stat, 0))
	return total

func to_data() -> Dictionary:
	return {"capacity": capacity, "bag": bag, "pending": pending, "equipped": equipped}

func from_data(d: Dictionary) -> void:
	capacity = int(d.get("capacity", 30))
	bag = d.get("bag", [])
	pending = d.get("pending", [])
	equipped = d.get("equipped", {})
	for s in bag + pending:
		s.q = int(s.q)

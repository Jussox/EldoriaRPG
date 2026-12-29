extends Node
# Inventario, equipo y pendientes. Los objetos de ITEMS son PROVISIONALES.

signal changed

const RARITIES := ["Común", "Poco común", "Raro", "Épico", "Legendario", "Mítico"]
const EQUIP := ["arma", "secundaria", "casco", "armadura", "guantes", "botas", "accesorio1", "accesorio2"]
const SLOT_LABELS := {
	"arma": "Arma",
	"secundaria": "Secundaria",
	"casco": "Casco",
	"armadura": "Armadura",
	"guantes": "Guantes",
	"botas": "Botas",
	"accesorio1": "Accesorio 1",
	"accesorio2": "Accesorio 2",
}
const STACK := 99
const ITEMS := {
	"espada": {"n": "Espada de práctica", "cat": "Armas", "slot": "arma", "atk": 4, "price": 8, "classes": ["Aprendiz", "Guerrero", "Asesino"]},
	"espada_guerrero": {"n": "Espada de hierro", "cat": "Armas", "slot": "arma", "atk": 7, "price": 12, "classes": ["Guerrero"]},
	"baston_mago": {"n": "Bastón de aprendiz", "cat": "Armas", "slot": "arma", "atk": 7, "price": 12, "classes": ["Mago"]},
	"arco_arquero": {"n": "Arco corto", "cat": "Armas", "slot": "arma", "atk": 6, "price": 12, "classes": ["Arquero"]},
	"daga_asesino": {"n": "Daga afilada", "cat": "Armas", "slot": "arma", "atk": 6, "price": 12, "classes": ["Asesino"]},
	"maza_sacerdote": {"n": "Maza de roble", "cat": "Armas", "slot": "arma", "atk": 5, "hp": 10, "price": 12, "classes": ["Sacerdote"]},
	"varita_invocador": {"n": "Varita espiritual", "cat": "Armas", "slot": "arma", "atk": 6, "hp": 5, "price": 12, "classes": ["Invocador"]},
	"escudo": {"n": "Escudo de madera", "cat": "Armaduras", "slot": "secundaria", "def": 2, "price": 6, "classes": ["Aprendiz", "Guerrero", "Sacerdote"]},
	"tunica": {"n": "Túnica de aprendiz", "cat": "Armaduras", "slot": "armadura", "def": 1, "hp": 10, "price": 6},
	"casco_hierro": {"n": "Casco de hierro", "cat": "Armaduras", "slot": "casco", "def": 3, "hp": 8, "price": 14, "classes": ["Guerrero", "Sacerdote"]},
	"guantes_tela": {"n": "Guantes de lino", "cat": "Armaduras", "slot": "guantes", "def": 1, "hp": 6, "price": 10},
	"anillo": {"n": "Anillo simple", "cat": "Armaduras", "slot": "accesorio", "hp": 5, "r": 1, "price": 10},
	"pocion": {"n": "Poción menor", "cat": "Consumibles", "heal": 30, "price": 5},
	"antidoto": {"n": "Antídoto simple", "cat": "Consumibles", "heal": 10, "price": 6},
	"te_hierbas": {"n": "Té de hierbas", "cat": "Consumibles", "heal": 20, "price": 5},
	"caldo_reparador": {"n": "Caldo reparador", "cat": "Consumibles", "heal": 35, "price": 8},
	"racion_viajero": {"n": "Ración de viajero", "cat": "Consumibles", "heal": 50, "price": 12},
	"pluma": {"n": "Pluma de resurrección", "cat": "Consumibles", "price": 15},
	"hoz": {"n": "Hoz de recolector", "cat": "Especiales", "price": 10},
	"pico": {"n": "Pico de minero", "cat": "Especiales", "price": 10},
	"huevo_dragon": {"n": "Huevo de dragón pequeño", "cat": "Especiales", "egg_species": "dragon_pequeno", "price": 30},
	"gel": {"n": "Gel", "cat": "Materiales", "price": 2},
	"hierba": {"n": "Hierba silvestre", "cat": "Materiales", "price": 2},
	"mineral_hierro": {"n": "Mineral de hierro", "cat": "Materiales", "price": 3},
	"lingote_hierro": {"n": "Lingote de hierro", "cat": "Materiales", "price": 7},
	"gema_bruta": {"n": "Gema bruta", "cat": "Materiales", "price": 12},
	"fibra_vegetal": {"n": "Fibra vegetal", "cat": "Materiales", "price": 3},
	"esencia_verde": {"n": "Esencia verde", "cat": "Materiales", "price": 6},
	"tela_lino": {"n": "Tela de lino", "cat": "Materiales", "price": 8},
}

var capacity := 30  # ampliable
var bag: Array = []  # [{id, q}]
var pending: Array = []  # se entregan al liberar espacio (banco: etapa 8)
var equipped := {}

func can_receive(id: String, amount: int = 1) -> bool:
	if not ITEMS.has(id) or amount <= 0:
		return false
	var max_q: int = 1 if ITEMS[id].has("slot") else STACK
	var remaining := amount
	for s in bag:
		if s.id == id and int(s.q) < max_q:
			remaining -= mini(remaining, max_q - int(s.q))
			if remaining <= 0:
				return true
	var free_slots := capacity - bag.size()
	var needed_slots := int(ceil(float(remaining) / float(max_q)))
	return free_slots >= needed_slots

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

func can_equip(id: String, job: String) -> bool:
	if not ITEMS.has(id) or not ITEMS[id].has("slot"):
		return false
	var allowed: Array = ITEMS[id].get("classes", [])
	if allowed.is_empty():
		return true
	return allowed.has(job)

func classes_text(id: String) -> String:
	if not ITEMS.has(id):
		return ""
	var allowed: Array = ITEMS[id].get("classes", [])
	if allowed.is_empty():
		return "Todas"
	return ", ".join(allowed)

func can_sell(id: String) -> bool:
	if not ITEMS.has(id):
		return false
	var d: Dictionary = ITEMS[id]
	if str(d.get("cat", "")) == "Misión" or bool(d.get("no_sell", false)):
		return false
	return sell_price(id) > 0

func sell_price(id: String) -> int:
	if not ITEMS.has(id):
		return 0
	return int(ITEMS[id].get("price", 0))

func sell(index: int, amount: int = 1) -> int:
	if index < 0 or index >= bag.size() or amount <= 0:
		return 0
	var id: String = bag[index].id
	if not can_sell(id):
		return 0
	var count_to_sell := mini(amount, int(bag[index].q))
	var earned := sell_price(id) * count_to_sell
	for _i in count_to_sell:
		take(index)
	claim_pending()
	changed.emit()
	return earned

func equip(index: int, job: String = "") -> bool:
	if index < 0 or index >= bag.size():
		return false
	var id: String = bag[index].id
	if not job.is_empty() and not can_equip(id, job):
		return false
	var slot := slot_for(id)
	take(index)
	if equipped.has(slot):
		_store(equipped[slot], 1)  # siempre cabe: se acaba de liberar una casilla
	equipped[slot] = id
	claim_pending()
	changed.emit()
	return true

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

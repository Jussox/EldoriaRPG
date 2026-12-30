extends RefCounted
# Datos de clases y habilidades. Todos los números y habilidades son PROVISIONALES.
# tipo: "dano" (un objetivo), "area" (todos los enemigos al alcance), "cura"

const CLASS_LEVEL := 5

const APPRENTICE := {"hp": 0, "mp": 0, "def": 0, "range": 72.0, "speed": 1.0, "basic": "STR", "power": "STR"}

const COMMON := {"name": "Golpe fuerte", "level": 2, "mp": 8, "cd": 4.0, "mult": 1.8, "range": 72.0, "type": "dano"}

# "speed": multiplica la espera entre ataques básicos (menor = más rápido)
const CLASSES := {
	"Guerrero": {
		"hp": 40, "mp": 0, "def": 2, "range": 72.0, "speed": 1.0, "basic": "STR", "power": "STR",
		"info": "Resistente, cuerpo a cuerpo. Poco maná.",
		"skill": {"name": "Tajo circular", "level": 5, "mp": 12, "cd": 6.0, "mult": 1.5, "range": 90.0, "type": "area"},
		"tree_skill": {"name": "Embestida", "level": 5, "mp": 10, "cd": 7.0, "mult": 2.2, "range": 110.0, "type": "dano"},
		"passive": {"name": "Piel de hierro", "text": "+4 defensa", "def": 4},
	},
	"Mago": {
		"hp": -10, "mp": 30, "def": 0, "range": 160.0, "speed": 1.3, "basic": "INT", "power": "INT",
		"info": "Daño mágico a distancia. Frágil y lento al atacar.",
		"skill": {"name": "Bola de fuego", "level": 5, "mp": 15, "cd": 5.0, "mult": 2.4, "range": 220.0, "type": "dano", "dmg_type": "fuego", "proj": "circle", "color": "#ff7a33"},
		"tree_skill": {"name": "Nova ígnea", "level": 5, "mp": 22, "cd": 10.0, "mult": 1.6, "range": 130.0, "type": "area", "dmg_type": "fuego"},
		"passive": {"name": "Mente serena", "text": "+2 maná por segundo", "regen": 2.0},
	},
	"Arquero": {
		"hp": 0, "mp": 10, "def": 0, "range": 220.0, "speed": 1.1, "basic": "DEX", "power": "DEX",
		"info": "Ataca desde lejos. Defensa baja.",
		"skill": {"name": "Disparo certero", "level": 5, "mp": 10, "cd": 4.0, "mult": 2.0, "range": 260.0, "type": "dano", "dmg_type": "fisico", "proj": "arrow", "color": "#f0e2a8"},
		"tree_skill": {"name": "Lluvia de flechas", "level": 5, "mp": 18, "cd": 9.0, "mult": 1.4, "range": 220.0, "type": "area", "dmg_type": "fisico", "proj": "arrow", "color": "#f0e2a8"},
		"passive": {"name": "Ojo de halcón", "text": "+10% crítico", "crit": 0.10},
	},
	"Asesino": {
		"hp": -5, "mp": 0, "def": 0, "range": 72.0, "speed": 0.75, "basic": "STR", "power": "AGI",
		"info": "Ataques muy rápidos. Poca vida.",
		"skill": {"name": "Golpe letal", "level": 5, "mp": 14, "cd": 7.0, "mult": 3.0, "range": 72.0, "type": "dano"},
		"tree_skill": {"name": "Danza de dagas", "level": 5, "mp": 18, "cd": 9.0, "mult": 1.7, "range": 90.0, "type": "area"},
		"passive": {"name": "Instinto letal", "text": "+10% crítico", "crit": 0.10},
	},
	"Sacerdote": {
		"hp": 15, "mp": 25, "def": 1, "range": 72.0, "speed": 1.1, "basic": "STR", "power": "INT",
		"info": "Se cura y aguanta. Daño básico modesto.",
		"skill": {"name": "Curación", "level": 5, "mp": 14, "cd": 8.0, "mult": 3.0, "range": 0.0, "type": "cura"},
		"tree_skill": {"name": "Luz sagrada", "level": 5, "mp": 16, "cd": 6.0, "mult": 2.2, "range": 180.0, "type": "dano"},
		"passive": {"name": "Devoción", "text": "+2 maná por segundo", "regen": 2.0},
	},
	"Invocador": {
		"hp": 0, "mp": 20, "def": 0, "range": 150.0, "speed": 1.2, "basic": "INT", "power": "INT",
		"info": "Magia espiritual. Invocaciones pendientes (etapa de mascotas).",
		"skill": {"name": "Golpe espiritual", "level": 5, "mp": 12, "cd": 5.0, "mult": 2.0, "range": 180.0, "type": "dano", "dmg_type": "espiritual", "proj": "circle", "color": "#a97bff"},
		"tree_skill": {"name": "Estallido espiritual", "level": 5, "mp": 20, "cd": 9.0, "mult": 1.5, "range": 160.0, "type": "area", "dmg_type": "espiritual"},
		"passive": {"name": "Vínculo arcano", "text": "+30 maná máximo", "mp": 30},
	},
}

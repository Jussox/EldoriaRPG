extends Node
# Reloj del juego y conteo de días (36 minutos reales por día de juego).

signal time_changed(day_number: int, hour: int, minute: int)

const MINUTES_PER_DAY := 1440.0
const MINUTES_PER_SECOND := 2.0 / 3.0
const DEFAULT_DAY := 1
const DEFAULT_MINUTES := 8.0 * 60.0

var day_number: int = DEFAULT_DAY
var game_minutes: float = DEFAULT_MINUTES
var _last_day: int = -1
var _last_hour: int = -1
var _last_minute: int = -1

func _process(delta: float) -> void:
	game_minutes += delta * MINUTES_PER_SECOND
	if game_minutes >= MINUTES_PER_DAY:
		var days_elapsed := int(game_minutes / MINUTES_PER_DAY)
		game_minutes = fmod(game_minutes, MINUTES_PER_DAY)
		day_number += days_elapsed
	var h := hour()
	var m := minute()
	if day_number != _last_day or h != _last_hour or m != _last_minute:
		_last_day = day_number
		_last_hour = h
		_last_minute = m
		time_changed.emit(day_number, h, m)

func hour() -> int:
	return int(game_minutes / 60.0)

func minute() -> int:
	return int(game_minutes) % 60

func emit_current() -> void:
	_last_day = day_number
	_last_hour = hour()
	_last_minute = minute()
	time_changed.emit(_last_day, _last_hour, _last_minute)

func sleep_until_morning() -> void:
	const MORNING_MINUTES := 6.0 * 60.0
	if game_minutes >= MORNING_MINUTES:
		day_number += 1
	game_minutes = MORNING_MINUTES
	emit_current()

func from_data(data: Dictionary) -> void:
	game_minutes = float(data.get("game_minutes", DEFAULT_MINUTES))
	day_number = int(data.get("day_number", DEFAULT_DAY))
	_last_day = -1
	_last_hour = -1
	_last_minute = -1

func to_data() -> Dictionary:
	return {
		"game_minutes": game_minutes,
		"day_number": day_number,
	}

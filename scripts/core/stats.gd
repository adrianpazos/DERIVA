class_name Stats
extends RefCounted
## Estadísticas del jugador durante una partida, modificadas por las mejoras.

const BASE := {
	"max_hp": 8.0,
	"speed": 128.0,
	"damage": 1.0,
	"fire_rate": 1.0,
	"projectiles": 0.0,
	"bounces": 0.0,
	"pierce": 0.0,
	"homing": 0.0,
	"dash_cooldown": 0.85,
	"dash_damage": 0.0,
	"shield_per_room": 0.0,
	"low_hp_damage": 0.0,
}

var _values := BASE.duplicate()


func value(key: String) -> float:
	assert(_values.has(key), "Estadística desconocida: " + key)
	return _values[key]


func count(key: String) -> int:
	return int(value(key))


func apply(upgrade: UpgradeData) -> void:
	for key: String in upgrade.add:
		_values[key] = value(key) + float(upgrade.add[key])
	for key: String in upgrade.mult:
		_values[key] = value(key) * float(upgrade.mult[key])

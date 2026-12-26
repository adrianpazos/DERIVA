extends Node
## Estado de la partida actual y datos guardados entre partidas.

signal weapon_changed
signal upgrade_taken(upgrade: UpgradeData)

const SAVE_PATH := "user://deriva.cfg"

var all_weapons: Array[WeaponData] = []
var all_upgrades: Array[UpgradeData] = []

var seed_value := 0
var stats := Stats.new()
var weapons: Array[WeaponData] = []
var weapon_index := 0
var upgrades: Array[UpgradeData] = []
var kills := 0
var time := 0.0

var best_time := 0.0
var wins := 0
var music_volume := 0.6
var sfx_volume := 0.8

## Las pruebas lo activan para no tocar los datos reales del jugador.
var saving_disabled := false

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_setup_input()
	for resource in _load_folder("res://data/weapons"):
		all_weapons.append(resource)
	all_weapons.sort_custom(func(a: WeaponData, b: WeaponData) -> bool: return a.order < b.order)
	for resource in _load_folder("res://data/upgrades"):
		all_upgrades.append(resource)
	_load_save()


func start(new_seed: int) -> void:
	seed_value = new_seed
	_rng.seed = hash("mejoras-%d" % new_seed)
	stats = Stats.new()
	weapons = [all_weapons[0]]
	weapon_index = 0
	upgrades = []
	kills = 0
	time = 0.0
	weapon_changed.emit()


func weapon() -> WeaponData:
	return weapons[weapon_index]


func add_weapon(id: StringName) -> void:
	for data in all_weapons:
		if data.id == id and not weapons.has(data):
			weapons.append(data)
			weapon_index = weapons.size() - 1
			weapon_changed.emit()


func select_weapon(index: int) -> void:
	var next := posmod(index, weapons.size())
	if next != weapon_index:
		weapon_index = next
		weapon_changed.emit()


func times_taken(upgrade: UpgradeData) -> int:
	return upgrades.count(upgrade)


## Mejoras distintas al azar que todavía se pueden acumular.
func offer_upgrades(amount: int) -> Array[UpgradeData]:
	var pool: Array[UpgradeData] = []
	for upgrade in all_upgrades:
		if times_taken(upgrade) < upgrade.max_stack:
			pool.append(upgrade)
	var offer: Array[UpgradeData] = []
	while offer.size() < amount and not pool.is_empty():
		offer.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))
	return offer


func take_upgrade(upgrade: UpgradeData) -> void:
	upgrades.append(upgrade)
	stats.apply(upgrade)
	upgrade_taken.emit(upgrade)


## Registra una victoria. Devuelve true si es un nuevo récord.
func register_win() -> bool:
	wins += 1
	var record := best_time <= 0.0 or time < best_time
	if record:
		best_time = time
	save()
	return record


## Convierte lo que escribió el jugador en semilla; vacío significa al azar.
static func parse_seed(text: String) -> int:
	var clean := text.strip_edges()
	if clean.is_empty():
		return randi_range(1, 999999)
	if clean.is_valid_int():
		return clean.to_int()
	return hash(clean.to_lower())


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func save() -> void:
	if saving_disabled:
		return
	var file := ConfigFile.new()
	file.set_value("records", "best_time", best_time)
	file.set_value("records", "wins", wins)
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "sfx", sfx_volume)
	file.save(SAVE_PATH)


func _load_save() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	best_time = file.get_value("records", "best_time", 0.0)
	wins = file.get_value("records", "wins", 0)
	music_volume = file.get_value("audio", "music", music_volume)
	sfx_volume = file.get_value("audio", "sfx", sfx_volume)


func _load_folder(path: String) -> Array[Resource]:
	var found: Array[Resource] = []
	var names := ResourceLoader.list_directory(path)
	names.sort()
	for file_name in names:
		if file_name.ends_with(".tres"):
			found.append(load(path.path_join(file_name)))
	return found


func _setup_input() -> void:
	var keys := {
		&"move_up": [KEY_W, KEY_UP], &"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
		&"dash": [KEY_SPACE, KEY_SHIFT], &"interact": [KEY_E], &"overload": [KEY_F], &"next_weapon": [KEY_Q],
		&"pause": [KEY_ESCAPE, KEY_P], &"fullscreen": [KEY_F11], &"map": [KEY_TAB],
		&"slot_1": [KEY_1], &"slot_2": [KEY_2], &"slot_3": [KEY_3],
	}
	for action: StringName in keys:
		InputMap.add_action(action)
		for key: Key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	var buttons := {
		&"fire": MOUSE_BUTTON_LEFT, &"dash": MOUSE_BUTTON_RIGHT,
		&"next_weapon": MOUSE_BUTTON_WHEEL_DOWN, &"prev_weapon": MOUSE_BUTTON_WHEEL_UP,
	}
	for action: StringName in buttons:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventMouseButton.new()
		event.button_index = buttons[action]
		InputMap.action_add_event(action, event)

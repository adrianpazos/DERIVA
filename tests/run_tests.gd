extends Node
## Pruebas de la lógica. Ejecutar:
##   godot --headless --path . res://tests/run_tests.tscn

const SEEDS := 1500

var _checks := 0
var _failures := 0


func _ready() -> void:
	Run.saving_disabled = true
	_test_maps()
	_test_same_seed_same_map()
	_test_templates()
	_test_waves()
	_test_props()
	_test_health()
	_test_upgrades()
	_test_seed_parsing()
	_test_movement()
	print("%d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: ", message)


func _test_maps() -> void:
	for seed_value in SEEDS:
		var map := MapGenerator.generate(seed_value)
		check(map.size() == MapGenerator.ROOM_COUNT, "semilla %d: número de salas" % seed_value)
		var totals := {}
		var farthest := 0
		var boss_distance := -1
		for info: RoomInfo in map.values():
			totals[info.type] = totals.get(info.type, 0) + 1
			farthest = maxi(farthest, info.distance)
			if info.type == RoomInfo.Type.BOSS:
				boss_distance = info.distance
				check(info.doors.size() == 1, "semilla %d: el jefe tiene una sola puerta" % seed_value)
			for dir in info.doors:
				check(map.has(info.cell + dir) and map[info.cell + dir].doors.has(-dir), "semilla %d: puerta sin pareja" % seed_value)
		check(totals.get(RoomInfo.Type.START) == 1 and totals.get(RoomInfo.Type.BOSS) == 1 and totals.get(RoomInfo.Type.TREASURE) == 1 and totals.get(RoomInfo.Type.MINIBOSS) == 1, "semilla %d: salas especiales" % seed_value)
		var sizes := {}
		for info: RoomInfo in map.values():
			if info.type == RoomInfo.Type.COMBAT:
				sizes[info.size] = sizes.get(info.size, 0) + 1
				check(info.template in RoomTemplates.indices(info.size), "semilla %d: plantilla de otro tamaño" % seed_value)
				check(info.distance > 1 or info.size != RoomInfo.Size.LARGE, "semilla %d: sala grande junto al inicio" % seed_value)
		check(sizes == {RoomInfo.Size.SMALL: 3, RoomInfo.Size.MEDIUM: 3, RoomInfo.Size.LARGE: 2}, "semilla %d: mezcla de tamaños" % seed_value)
		check(boss_distance == farthest, "semilla %d: el jefe está en la sala más lejana" % seed_value)
		check(_reachable_rooms(map) == map.size(), "semilla %d: hay salas aisladas" % seed_value)


func _reachable_rooms(map: Dictionary[Vector2i, RoomInfo]) -> int:
	var seen := {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in map[cell].doors:
			if not seen.has(cell + dir):
				seen[cell + dir] = true
				queue.append(cell + dir)
	return seen.size()


func _test_same_seed_same_map() -> void:
	for seed_value in 50:
		var a := MapGenerator.generate(seed_value)
		var b := MapGenerator.generate(seed_value)
		check(a.keys() == b.keys(), "la semilla %d no se repite" % seed_value)
		for cell in a:
			check(a[cell].type == b[cell].type and a[cell].template == b[cell].template, "la semilla %d cambia salas" % seed_value)


## Todo el suelo de cada plantilla debe estar conectado con las cuatro puertas.
func _test_templates() -> void:
	for i in RoomTemplates.combat().size() + 2:
		var info := RoomInfo.new(Vector2i.ZERO)
		info.template = i
		if i == RoomTemplates.combat().size():
			info.type = RoomInfo.Type.BOSS
		elif i > RoomTemplates.combat().size():
			info.type = RoomInfo.Type.MINIBOSS
		info.doors.assign(MapGenerator.DIRS)
		var quarter := RoomTemplates.for_room(info)
		var expected: int = {6: 13, 7: 15, 9: 19}.get(quarter.size(), 0)
		check(expected > 0, "plantilla %d: %d filas no es un tamaño válido" % [i, quarter.size()])
		for line: String in quarter:
			check(line.length() == expected, "plantilla %d: fila de %d columnas" % [i, line.length()])
		var room := Room.new()
		room.setup(info)
		room.update_flow(room.entry_point(Vector2i.UP))
		for y in room.grid.y:
			for x in room.grid.x:
				if not room.is_solid(Vector2i(x, y)):
					check(room._flow[y * room.grid.x + x] < Room.UNREACHABLE, "plantilla %d: celda aislada %d,%d" % [i, x, y])
		for dir in MapGenerator.DIRS:
			check(room.box_free(room.entry_point(dir), Player.HALF), "plantilla %d: entrada bloqueada" % i)
		room.free()


func _test_waves() -> void:
	var rng := RandomNumberGenerator.new()
	for size: RoomInfo.Size in RoomInfo.Size.values():
		var info := RoomInfo.new(Vector2i.ZERO)
		info.size = size
		for distance in range(1, 8):
			info.distance = distance
			for i in 50:
				for wave in World.plan_waves(info, rng):
					check(not wave.is_empty() and wave.size() <= World.BUDGET[size] + 5, "oleada fuera de rango")


## Cajas y barriles nunca deben cerrar un paso ni tapar una entrada.
func _test_props() -> void:
	var rng := RandomNumberGenerator.new()
	for i in RoomTemplates.combat().size():
		for attempt in 12:
			rng.seed = attempt
			var info := RoomInfo.new(Vector2i.ZERO)
			info.template = i
			for size: RoomInfo.Size in RoomInfo.Size.values():
				if i in RoomTemplates.indices(size):
					info.size = size
			info.doors.assign(MapGenerator.DIRS)
			var room := Room.new()
			room.setup(info)
			room.furnish(rng)
			check(info.props.size() >= 5, "plantilla %d: solo %d objetos" % [i, info.props.size()])
			var prop := Prop.new()
			for data in info.props:
				room.set_prop(data.cell, prop)
			room.update_flow(room.entry_point(Vector2i.UP))
			for y in range(1, room.grid.y - 1):
				for x in range(1, room.grid.x - 1):
					if not room.is_solid(Vector2i(x, y)):
						check(room._flow[y * room.grid.x + x] < Room.UNREACHABLE, "plantilla %d: objetos cierran el paso" % i)
			for dir in MapGenerator.DIRS:
				check(room.box_free(room.entry_point(dir), Player.HALF), "plantilla %d: objeto en la entrada" % i)
			for n in 40:
				var spot := room.random_floor(rng, room.size / 2.0, 100.0)
				check(not room.is_solid_at(spot), "plantilla %d: un enemigo aparece dentro de un objeto" % i)
			prop.free()
			room.free()


func _test_health() -> void:
	var health := Health.new()
	health.setup(3)
	health.shield = 1
	health.hurt(1)
	check(health.current == 3 and health.shield == 0, "el escudo absorbe el golpe")
	health.hurt(1)
	health.heal(10)
	check(health.current == 3, "curar no pasa del máximo")
	var deaths := [0]
	health.died.connect(func() -> void: deaths[0] += 1)
	health.hurt(5)
	health.hurt(5)
	health.heal(1)
	check(deaths[0] == 1 and health.is_dead(), "se muere una sola vez")
	health.free()


func _test_upgrades() -> void:
	check(Run.all_upgrades.size() == 12, "hay 12 mejoras")
	check(Run.all_weapons.size() == 3, "hay 3 armas")
	Run.start(1)
	for upgrade in Run.all_upgrades:
		check(not upgrade.title.is_empty() and upgrade.icon.size() == 8, "mejora incompleta: %s" % upgrade.id)
		var before: Dictionary = Run.stats._values.duplicate()
		Run.take_upgrade(upgrade)
		check(before != Run.stats._values, "la mejora %s no hace nada" % upgrade.id)
	Run.start(1)
	# Tomar todas las que se ofrezcan: nunca se debe superar el máximo.
	while true:
		var offer := Run.offer_upgrades(3)
		if offer.is_empty():
			break
		for i in offer.size():
			check(offer.count(offer[i]) == 1, "oferta con mejoras repetidas")
		Run.take_upgrade(offer[0])
	for upgrade in Run.all_upgrades:
		check(Run.times_taken(upgrade) == upgrade.max_stack, "tope de %s" % upgrade.id)


func _test_seed_parsing() -> void:
	check(Run.parse_seed(" 42 ") == 42, "semilla numérica")
	check(Run.parse_seed("Deriva") == Run.parse_seed("deriva"), "semilla de texto")
	check(Run.parse_seed("") > 0, "semilla al azar")


func _test_movement() -> void:
	var info := RoomInfo.new(Vector2i.ZERO)
	info.type = RoomInfo.Type.START
	info.doors.assign([Vector2i.RIGHT])
	var room := Room.new()
	room.setup(info)
	var middle := room.size / 2.0
	var blocked := room.move_box(middle, 5.0, Vector2(-2000, 0))
	check(blocked[1] and blocked[0].x >= Room.TILE + 4.0, "el muro detiene el movimiento")
	var through := room.move_box(middle, 5.0, Vector2(2000, 0))
	check(room.door_at(through[0]) == Vector2i.RIGHT, "la puerta abierta deja pasar")
	room.locked = true
	var closed := room.move_box(middle, 5.0, Vector2(2000, 0))
	check(closed[0].x < room.size.x - Room.TILE, "la puerta cerrada no deja pasar")
	room.free()

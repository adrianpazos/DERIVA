class_name MapGenerator
extends RefCounted
## Crea el mapa de la estación. La misma semilla siempre da el mismo mapa.
##
## Las salas forman un árbol: cada una se conecta solo con la que la originó.
## Así la más lejana siempre es un callejón sin salida, ideal para el jefe.

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const ROOM_COUNT := 12
const MIN_BOSS_DISTANCE := 4
const MAX_ATTEMPTS := 500


static func generate(seed_value: int, room_count := ROOM_COUNT) -> Dictionary[Vector2i, RoomInfo]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for attempt in MAX_ATTEMPTS:
		var rooms := _grow(rng, room_count)
		if _assign_types(rooms, rng):
			return rooms
	push_error("No se pudo generar un mapa con la semilla %d" % seed_value)
	return {}


static func _grow(rng: RandomNumberGenerator, room_count: int) -> Dictionary[Vector2i, RoomInfo]:
	var start := RoomInfo.new(Vector2i.ZERO)
	start.type = RoomInfo.Type.START
	start.visited = true
	start.cleared = true
	var rooms: Dictionary[Vector2i, RoomInfo] = {Vector2i.ZERO: start}
	while rooms.size() < room_count:
		var parent: RoomInfo = rooms.values()[rng.randi_range(0, rooms.size() - 1)]
		var dir := DIRS[rng.randi_range(0, 3)]
		var cell := parent.cell + dir
		# Exigir un solo vecino evita bloques compactos de salas.
		if rooms.has(cell) or _neighbour_count(rooms, cell) > 1:
			continue
		var room := RoomInfo.new(cell)
		room.distance = parent.distance + 1
		parent.doors.append(dir)
		room.doors.append(-dir)
		rooms[cell] = room
	return rooms


static func _assign_types(rooms: Dictionary[Vector2i, RoomInfo], rng: RandomNumberGenerator) -> bool:
	var dead_ends: Array[RoomInfo] = []
	for room: RoomInfo in rooms.values():
		if room.type != RoomInfo.Type.START and room.doors.size() == 1:
			dead_ends.append(room)
	if dead_ends.size() < 2:
		return false

	var boss := dead_ends[0]
	for room in dead_ends:
		if room.distance > boss.distance:
			boss = room
	if boss.distance < MIN_BOSS_DISTANCE:
		return false
	boss.type = RoomInfo.Type.BOSS

	dead_ends.erase(boss)
	var treasure := dead_ends[rng.randi_range(0, dead_ends.size() - 1)]
	treasure.type = RoomInfo.Type.TREASURE

	# Las plantillas se reparten sin repetir mientras alcancen.
	var pool: Array[int] = []
	for room: RoomInfo in rooms.values():
		if room.type != RoomInfo.Type.COMBAT:
			continue
		if pool.is_empty():
			pool.assign(range(RoomTemplates.COMBAT.size()))
		room.template = pool.pop_at(rng.randi_range(0, pool.size() - 1))
	return true


static func _neighbour_count(rooms: Dictionary[Vector2i, RoomInfo], cell: Vector2i) -> int:
	var total := 0
	for dir in DIRS:
		if rooms.has(cell + dir):
			total += 1
	return total

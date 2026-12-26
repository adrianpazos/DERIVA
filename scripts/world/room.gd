class_name Room
extends Node2D
## La sala visible: dibujo, colisiones por cuadrícula, puertas y rutas.

const TILE := 16

const HAZARD_PERIOD := 3.2
const HAZARD_ON := 1.3
const HAZARD_WARN := 0.6
const UNREACHABLE := 9999

const TINTS := {
	RoomInfo.Type.START: Color("41a6f6"),
	RoomInfo.Type.TREASURE: Color("ffcd75"),
	RoomInfo.Type.MINIBOSS: Color("ff8a4a"),
	RoomInfo.Type.BOSS: Color("d6405a"),
}
## Objetos rompibles según el tamaño de la sala.
const PROP_COUNT := {RoomInfo.Size.SMALL: 9, RoomInfo.Size.MEDIUM: 13, RoomInfo.Size.LARGE: 20}

var info: RoomInfo
## Dimensiones en celdas y en píxeles.
var grid := Vector2i.ZERO
var size := Vector2.ZERO
var cells: PackedInt32Array
var locked := false
## Celdas ocupadas por cajas o barriles.
var blocked: Dictionary[Vector2i, Prop] = {}
var tint := Color.WHITE

var _flow := PackedInt32Array()
var _flow_cell := Vector2i(-1, -1)
var _flow_dirty := true
var _time := 0.0
## 0 = puertas abiertas, 1 = cerradas. Solo afecta al dibujo.
var _door_anim := 0.0
var _overlay := Node2D.new()


func setup(room_info: RoomInfo) -> void:
	info = room_info
	cells = RoomTemplates.build(info)
	grid = RoomTemplates.grid(info)
	size = Vector2(grid * TILE)
	tint = TINTS.get(info.type, Decor.THEMES[info.theme].tint)
	_overlay.material = Art.unshaded()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_add_lamps()


func _process(delta: float) -> void:
	_time += delta
	_door_anim = move_toward(_door_anim, 1.0 if locked else 0.0, delta * 5.0)
	_overlay.queue_redraw()


# --- Consultas de la cuadrícula ---

static func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i((pos / TILE).floor())


static func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func kind(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= grid.x or cell.y >= grid.y:
		return RoomTemplates.WALL
	return cells[cell.y * grid.x + cell.x]


func is_solid(cell: Vector2i) -> bool:
	if kind(cell) == RoomTemplates.WALL:
		return true
	return blocked.has(cell) or (locked and _on_border(cell))


func is_solid_at(pos: Vector2) -> bool:
	return is_solid(cell_at(pos))


func hazard_active() -> bool:
	return fmod(_time, HAZARD_PERIOD) > HAZARD_PERIOD - HAZARD_ON


func hazard_at(pos: Vector2) -> bool:
	return hazard_active() and kind(cell_at(pos)) == RoomTemplates.HAZARD


func box_free(pos: Vector2, half: float) -> bool:
	return not (is_solid_at(pos + Vector2(-half, -half)) or is_solid_at(pos + Vector2(half, -half))
		or is_solid_at(pos + Vector2(-half, half)) or is_solid_at(pos + Vector2(half, half)))


## Mueve una caja sin atravesar muros. Devuelve [posición final, chocó].
func move_box(pos: Vector2, half: float, motion: Vector2) -> Array:
	var steps := maxi(1, ceili(maxf(absf(motion.x), absf(motion.y))))
	var step := motion / steps
	var hit := false
	for i in steps:
		var next := pos + Vector2(step.x, 0)
		if box_free(next, half):
			pos = next
		elif step.x != 0.0:
			hit = true
		next = pos + Vector2(0, step.y)
		if box_free(next, half):
			pos = next
		elif step.y != 0.0:
			hit = true
	return [pos, hit]


## Línea de visión con grosor: solo es cierta si una bala cabría por ahí.
func has_sight(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / 5.0)
	var side := from.direction_to(to).orthogonal() * 4.0
	for i in range(1, steps):
		var at := from.lerp(to, float(i) / steps)
		if is_solid_at(at + side) or is_solid_at(at - side):
			return false
	return true


## Dirección de la puerta abierta que toca esta posición, o ZERO.
func door_at(pos: Vector2) -> Vector2i:
	if locked:
		return Vector2i.ZERO
	var dir := Vector2i.ZERO
	if pos.x < 8.0: dir = Vector2i.LEFT
	elif pos.x > size.x - 8.0: dir = Vector2i.RIGHT
	elif pos.y < 8.0: dir = Vector2i.UP
	elif pos.y > size.y - 8.0: dir = Vector2i.DOWN
	return dir if info.doors.has(dir) else Vector2i.ZERO


## Punto donde aparece el jugador al entrar por una puerta.
func entry_point(door: Vector2i) -> Vector2:
	return size / 2.0 + Vector2(door) * (size / 2.0 - Vector2(30, 30))


func random_floor(rng: RandomNumberGenerator, away_from: Vector2, min_distance: float) -> Vector2:
	var best := size / 2.0
	var best_distance := -1.0
	for attempt in 60:
		var cell := Vector2i(rng.randi_range(2, grid.x - 3), rng.randi_range(2, grid.y - 3))
		var pos := cell_center(cell)
		if kind(cell) != RoomTemplates.FLOOR or is_solid(cell) or not box_free(pos, 9.0):
			continue
		var distance := pos.distance_to(away_from)
		if distance >= min_distance:
			return pos
		if distance > best_distance:
			best = pos
			best_distance = distance
	return best


# --- Rutas: distancia de cada celda al jugador ---

func update_flow(target: Vector2) -> void:
	var goal := cell_at(target)
	if (goal == _flow_cell and not _flow_dirty) or is_solid(goal):
		return
	_flow_cell = goal
	_flow_dirty = false
	_flow.resize(grid.x * grid.y)
	_flow.fill(UNREACHABLE)
	_flow[goal.y * grid.x + goal.x] = 0
	var queue: Array[Vector2i] = [goal]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var next_distance := _flow[cell.y * grid.x + cell.x] + 1
		for dir in MapGenerator.DIRS:
			var next := cell + dir
			if is_solid(next) or _flow[next.y * grid.x + next.x] <= next_distance:
				continue
			_flow[next.y * grid.x + next.x] = next_distance
			queue.append(next)


## Hacia dónde caminar desde `pos` para llegar al jugador rodeando muros.
func flow_direction(pos: Vector2) -> Vector2:
	if _flow.is_empty():
		return Vector2.ZERO
	var cell := cell_at(pos)
	var best := cell
	var best_distance := UNREACHABLE
	for dir in MapGenerator.DIRS:
		var next := cell + dir
		if is_solid(next):
			continue
		var distance := _flow[next.y * grid.x + next.x]
		if distance < best_distance:
			best = next
			best_distance = distance
	return pos.direction_to(cell_center(best))


# --- Cajas y barriles ---

func set_prop(cell: Vector2i, prop: Prop) -> void:
	if prop:
		blocked[cell] = prop
	else:
		blocked.erase(cell)
	_flow_dirty = true


func prop_at(pos: Vector2) -> Prop:
	return blocked.get(cell_at(pos))


## Elige dónde van los objetos sin cerrar ningún paso.
func furnish(rng: RandomNumberGenerator) -> void:
	info.furnished = true
	if info.type == RoomInfo.Type.BOSS:
		return
	var amount: int = PROP_COUNT[info.size]
	var peaceful := info.type == RoomInfo.Type.START or info.type == RoomInfo.Type.TREASURE
	if peaceful or info.type == RoomInfo.Type.MINIBOSS:
		amount = 8
	var taken := {}
	var last := Vector2i(-1, -1)
	for attempt in amount * 12:
		if taken.size() >= amount:
			break
		var cell := Vector2i(rng.randi_range(1, grid.x - 2), rng.randi_range(1, grid.y - 2))
		# La mitad se agrupa junto al anterior: se ve más natural.
		if last.x > 0 and rng.randf() < 0.5:
			cell = last + MapGenerator.DIRS[rng.randi_range(0, 3)]
		if kind(cell) != RoomTemplates.FLOOR or taken.has(cell) or _on_border(cell) or _near_door(cell):
			continue
		if (peaceful or info.type == RoomInfo.Type.MINIBOSS) and (Vector2(cell) + Vector2(0.5, 0.5) - Vector2(grid) / 2.0).length() < 6.0:
			continue
		taken[cell] = true
		if not _still_connected(taken):
			taken.erase(cell)
			continue
		last = cell
		var prop_kind := Prop.BARREL if not peaceful and rng.randf() < 0.25 else Prop.CRATE
		info.props.append({"kind": prop_kind, "cell": cell})


func _near_door(cell: Vector2i) -> bool:
	for dir in MapGenerator.DIRS:
		if cell_center(cell).distance_to(entry_point(dir)) < TILE * 3.2:
			return true
	return false


## Comprueba que todo el suelo siga unido y con pasos cómodos.
func _still_connected(taken: Dictionary) -> bool:
	var start := cell_at(entry_point(Vector2i.UP))
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in MapGenerator.DIRS:
			var next := cell + dir
			if not seen.has(next) and not taken.has(next) and not _on_border(next) and kind(next) != RoomTemplates.WALL:
				seen[next] = true
				queue.append(next)
	var open := 0
	for y in range(1, grid.y - 1):
		for x in range(1, grid.x - 1):
			if kind(Vector2i(x, y)) != RoomTemplates.WALL:
				open += 1
	return seen.size() == open - taken.size()


# --- Dibujo ---

func _on_border(cell: Vector2i) -> bool:
	return cell.x == 0 or cell.y == 0 or cell.x == grid.x - 1 or cell.y == grid.y - 1


func _add_lamps() -> void:
	for at: Vector2 in [Vector2(0.2, 0.25), Vector2(0.8, 0.25), Vector2(0.2, 0.78), Vector2(0.8, 0.78)]:
		var lamp := PointLight2D.new()
		lamp.texture = Art.light()
		lamp.color = tint
		lamp.energy = 0.55
		lamp.texture_scale = 1.3
		lamp.position = at * size
		add_child(lamp)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(info.cell)
	for y in grid.y:
		for x in grid.x:
			var cell := Vector2i(x, y)
			if kind(cell) == RoomTemplates.WALL:
				_draw_wall(cell, rng)
			else:
				_draw_floor(cell, rng)
	if info.type == RoomInfo.Type.COMBAT and kind(grid / 2) != RoomTemplates.WALL:
		Decor.draw_emblem(self, info.theme, size / 2.0, "S-%02d" % (absi(hash(info.cell)) % 90 + 10))
	_draw_decor(rng)


func _draw_decor(rng: RandomNumberGenerator) -> void:
	for y in range(1, grid.y - 1):
		for x in range(1, grid.x - 1):
			var cell := Vector2i(x, y)
			if kind(cell) != RoomTemplates.FLOOR:
				continue
			var at := Vector2(cell) * TILE
			var under_wall := kind(cell + Vector2i.UP) == RoomTemplates.WALL
			if under_wall and rng.randf() < 0.3:
				Decor.draw_wall_item(self, info.theme, rng.randi_range(0, 3), at, tint)
			elif not under_wall and rng.randf() < 0.055:
				Decor.draw_floor_item(self, info.theme, rng.randi_range(0, 3), at, rng)
	for dir in info.doors:
		_draw_door_stripes(dir)


## Franjas de precaución en el suelo, frente a cada puerta.
func _draw_door_stripes(dir: Vector2i) -> void:
	for cell in RoomTemplates.door_cells(dir, grid):
		var at := Vector2(cell - dir) * TILE
		for i in 2:
			var offset := Vector2(i * 8, 0) if dir.x == 0 else Vector2(0, i * 8)
			var stripe := Vector2(4, 3) if dir.x == 0 else Vector2(3, 4)
			var edge := Vector2(0, 13 if dir == Vector2i.DOWN else 0) if dir.x == 0 else Vector2(13 if dir == Vector2i.RIGHT else 0, 0)
			draw_rect(Rect2(at + offset + edge, stripe), Color(1, 0.8, 0.46, 0.45))


func _draw_floor(cell: Vector2i, rng: RandomNumberGenerator) -> void:
	var at := Vector2(cell) * TILE
	var shade := 0.94 + rng.randf() * 0.12
	# Placas de 2x2 celdas, con juntas oscuras.
	var plate := (cell.x / 2 + cell.y / 2) % 2 == 0
	var theme := Decor.THEMES[info.theme]
	var base: Color = theme.a if plate else theme.b
	var joint: Color = theme.line
	draw_rect(Rect2(at, Vector2(TILE, TILE)), base * Color(shade, shade, shade))
	if cell.x % 2 == 0:
		draw_rect(Rect2(at, Vector2(1, TILE)), joint)
	if cell.y % 2 == 0:
		draw_rect(Rect2(at, Vector2(TILE, 1)), joint)
	var roll := rng.randf()
	if roll < 0.03:
		for i in 4:
			draw_rect(Rect2(at + Vector2(3, 3 + i * 3), Vector2(10, 1)), Color("20253c"))
	elif roll < 0.07:
		draw_rect(Rect2(at + Vector2(3, 3), Vector2(1, 1)), Color("8b9bb4"))
		draw_rect(Rect2(at + Vector2(12, 12), Vector2(1, 1)), Color("8b9bb4"))
	elif roll < 0.09:
		draw_line(at + Vector2(2, 11), at + Vector2(9, 5), Color("20253c"), 1.0)
	if kind(cell) == RoomTemplates.HAZARD:
		draw_rect(Rect2(at + Vector2.ONE, Vector2(TILE - 2, TILE - 2)), Color("20253c"))
		for i in 3:
			draw_rect(Rect2(at + Vector2(3 + i * 4, 2), Vector2(2, TILE - 4)), Color("566c86"))
	# Sombra que proyecta el muro de arriba.
	if kind(cell + Vector2i.UP) == RoomTemplates.WALL:
		draw_rect(Rect2(at, Vector2(TILE, 5)), Color(0, 0, 0, 0.32))


func _draw_wall(cell: Vector2i, rng: RandomNumberGenerator) -> void:
	var at := Vector2(cell) * TILE
	draw_rect(Rect2(at, Vector2(TILE, TILE)), Color("5a6988"))
	var open_below := kind(cell + Vector2i.DOWN) != RoomTemplates.WALL and cell.y < grid.y - 1
	if rng.randf() < 0.25:
		draw_rect(Rect2(at + Vector2(4, 4), Vector2(8, 5)), Color("4d5b7a"))
	# Bordes claros solo donde el muro da al suelo.
	for dir in MapGenerator.DIRS:
		if kind(cell + dir) == RoomTemplates.WALL:
			continue
		match dir:
			Vector2i.UP: draw_rect(Rect2(at, Vector2(TILE, 2)), Color("8b9bb4"))
			Vector2i.LEFT: draw_rect(Rect2(at, Vector2(2, TILE)), Color("8b9bb4"))
			Vector2i.RIGHT: draw_rect(Rect2(at + Vector2(TILE - 2, 0), Vector2(2, TILE)), Color("46536f"))
	if open_below:
		draw_rect(Rect2(at + Vector2(0, 7), Vector2(TILE, 9)), Color("2b3350"))
		draw_rect(Rect2(at + Vector2(0, 7), Vector2(TILE, 1)), Color("8b9bb4"))
		if cell.x % 4 == 1:
			draw_rect(Rect2(at + Vector2(2, 11), Vector2(12, 2)), tint.darkened(0.25))


## Partes animadas: puertas y suelo electrificado.
func _draw_overlay() -> void:
	for dir in info.doors:
		_draw_door(dir)
	var phase := fmod(_time, HAZARD_PERIOD)
	var active := hazard_active()
	var warning := not active and phase > HAZARD_PERIOD - HAZARD_ON - HAZARD_WARN
	if not (active or warning):
		return
	for y in grid.y:
		for x in grid.x:
			if cells[y * grid.x + x] != RoomTemplates.HAZARD:
				continue
			var at := Vector2(x, y) * TILE
			if warning:
				if int(_time * 12.0) % 2 == 0:
					_overlay.draw_rect(Rect2(at + Vector2.ONE, Vector2(14, 14)), Color(1, 0.8, 0.46, 0.35))
				continue
			_overlay.draw_rect(Rect2(at + Vector2.ONE, Vector2(14, 14)), Color(0.45, 0.94, 0.97, 0.35))
			var points := PackedVector2Array()
			for i in 5:
				points.append(at + Vector2(i * 4, randf_range(2, 14)))
			_overlay.draw_polyline(points, Color("f4f4f4"), 1.0)


func _draw_door(dir: Vector2i) -> void:
	var door := RoomTemplates.door_cells(dir, grid)
	var rect := Rect2(Vector2(door[0]) * TILE, Vector2.ONE * TILE).merge(Rect2(Vector2(door[3]) * TILE, Vector2.ONE * TILE))
	var color := Color("d6405a") if locked else Color("5bd97e")
	var horizontal := dir.x == 0
	if _door_anim > 0.01:
		var panel := rect.size * 0.5 * _door_anim
		if horizontal:
			_overlay.draw_rect(Rect2(rect.position, Vector2(panel.x, TILE)), Color("46536f"))
			_overlay.draw_rect(Rect2(rect.end - Vector2(panel.x, TILE), Vector2(panel.x, TILE)), Color("3b4663"))
			_overlay.draw_rect(Rect2(rect.position + Vector2(0, 7), Vector2(panel.x, 2)), color)
			_overlay.draw_rect(Rect2(rect.end - Vector2(panel.x, 9), Vector2(panel.x, 2)), color)
		else:
			_overlay.draw_rect(Rect2(rect.position, Vector2(TILE, panel.y)), Color("46536f"))
			_overlay.draw_rect(Rect2(rect.end - Vector2(TILE, panel.y), Vector2(TILE, panel.y)), Color("3b4663"))
			_overlay.draw_rect(Rect2(rect.position + Vector2(7, 0), Vector2(2, panel.y)), color)
			_overlay.draw_rect(Rect2(rect.end - Vector2(9, panel.y), Vector2(2, panel.y)), color)
	# Luces a los lados del marco.
	var side := Vector2(1, 0) if horizontal else Vector2(0, 1)
	var center := rect.get_center()
	for s: float in [-1.0, 1.0]:
		var at := center + side * s * (2 * TILE + 4)
		_overlay.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), color)
	if not locked:
		# Flecha que invita a pasar.
		var tip := center + Vector2(dir) * (1.0 + sin(_time * 5.0) * 2.0)
		var forward := Vector2(dir) * 4.0
		_overlay.draw_polyline([tip - forward + side * 5.0, tip + forward, tip - forward - side * 5.0], color, 1.5)

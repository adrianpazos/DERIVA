class_name RoomTemplates
extends RefCounted
## Distribución de las salas, diseñada a mano.
##
## Solo se dibuja el cuarto superior izquierdo del interior; el resto se obtiene
## por simetría y el tamaño de la sala se deduce del dibujo:
##   13x6 -> pequeña (28x14)   15x7 -> mediana (32x16)   19x9 -> grande (40x20)  '.' suelo   '#' muro   '^' suelo electrificado

const FLOOR := 0
const WALL := 1
const HAZARD := 2

const EMPTY := [
	".............",
	".............",
	".............",
	".............",
	".............",
	".............",
]

const BOSS := [
	"##.................",
	"#..................",
	"...................",
	"...................",
	"...................",
	"....##.............",
	"....##.............",
	"...................",
	"...................",
]

const MINIBOSS := [
	"##.............",
	"#..............",
	"...............",
	"......#........",
	"...............",
	"...............",
	"...............",
]

const SMALL := [
	[ # Pilares
		".............",
		".............",
		"...##........",
		".........##..",
		".............",
		".............",
	],
	[ # Pasarela
		".............",
		".............",
		"....#####....",
		".............",
		".............",
		".......^^....",
	],
	[ # Esquinas
		"###..........",
		"##...........",
		".............",
		"......#......",
		"......#......",
		".............",
	],
	[ # Generador
		".............",
		".............",
		".............",
		"....#........",
		"..........###",
		"..........###",
	],
	[ # Cableado
		".............",
		"..^^.........",
		"..^^.........",
		".......##....",
		".............",
		".............",
	],
]

const MEDIUM := [
	[ # Escuadras
		"...............",
		"...............",
		"...###.........",
		"...#......##...",
		"...............",
		".........^^....",
		"...............",
	],
	[ # Andenes
		"...............",
		"...............",
		".....######....",
		"...............",
		"...............",
		"..........#....",
		"..........#....",
	],
	[ # Cruces
		"...............",
		".......#.......",
		".......#.......",
		"...............",
		"...####........",
		"...............",
		"...............",
	],
	[ # Bodega
		"####...........",
		"###............",
		"...............",
		".........##....",
		".........##....",
		"...............",
		"..............#",
	],
	[ # Descargas
		"...............",
		"...............",
		"....^^^^.......",
		"....#..........",
		"....#......#...",
		"...........#...",
		"...............",
	],
	[ # Contenedores
		"...............",
		"...............",
		"..##...##......",
		"...............",
		".....##...##...",
		"...............",
		"...............",
	],
]

const LARGE := [
	[ # Pilares
		"...................",
		"...................",
		".....##............",
		".....##............",
		"...................",
		"...........##......",
		"...........##......",
		"...................",
		"...................",
	],
	[ # Escuadras
		"...................",
		"...................",
		"....###............",
		"....#..............",
		"....#..............",
		"...................",
		"..............###..",
		"..............##...",
		"...................",
	],
	[ # Pasillos
		"...................",
		"...................",
		"...................",
		"...#########.......",
		"...................",
		"...................",
		"...................",
		"......#####........",
		"...................",
	],
	[ # Reactor
		"...................",
		"...................",
		"...##..............",
		"...#...............",
		".........^^^.......",
		".........^^^.......",
		"...................",
		"...................",
		"................##.",
	],
	[ # Compuertas
		"...................",
		"...................",
		"......#.....#......",
		"......#.....#......",
		"......#.....#......",
		"......#............",
		"...................",
		"...................",
		"...................",
	],
	[ # Bodega
		"####...............",
		"###................",
		"##.................",
		"...................",
		"..........##.......",
		"..........##.......",
		"...................",
		"...................",
		"...............^^..",
	],
	[ # Columnas
		"...................",
		"...................",
		"....#....#....#....",
		"...................",
		"...................",
		".......#....#......",
		"...................",
		"...................",
		"....^.......^......",
	],
	[ # Anillo
		"...................",
		"...................",
		"...................",
		"........######.....",
		"........#..........",
		"........#..........",
		"...................",
		"...................",
		"...................",
	],
	[ # Rejillas
		"...................",
		"...................",
		"...^^^^^^^.........",
		"...................",
		"...........###.....",
		"...................",
		"...^^^^^^^.........",
		"...................",
		"..............##...",
	],
	[ # Laboratorio
		"...................",
		"...................",
		"...###.....###.....",
		"...#.........#.....",
		"...................",
		"...................",
		".......^^^.........",
		".......^^^.........",
		"...................",
	],
]


static func for_room(info: RoomInfo) -> Array:
	match info.type:
		RoomInfo.Type.COMBAT:
			return combat()[info.template]
		RoomInfo.Type.MINIBOSS:
			return MINIBOSS
		RoomInfo.Type.BOSS:
			return BOSS
	return EMPTY


## Todas las salas de combate; `RoomInfo.template` es un índice de esta lista.
static func combat() -> Array:
	return SMALL + MEDIUM + LARGE


## Índices de las plantillas de cada tamaño, dentro de `combat()`.
static func indices(size: RoomInfo.Size) -> Array[int]:
	var result: Array[int] = []
	match size:
		RoomInfo.Size.SMALL: result.assign(range(SMALL.size()))
		RoomInfo.Size.MEDIUM: result.assign(range(SMALL.size(), SMALL.size() + MEDIUM.size()))
		_: result.assign(range(SMALL.size() + MEDIUM.size(), combat().size()))
	return result


## Columnas y filas de la sala completa.
static func grid(info: RoomInfo) -> Vector2i:
	var quarter := for_room(info)
	var line: String = quarter[0]
	return Vector2i(line.length() + 1, quarter.size() + 1) * 2


## Devuelve todas las celdas, con el borde y los huecos de las puertas.
static func build(info: RoomInfo) -> PackedInt32Array:
	var quarter := for_room(info)
	var size := grid(info)
	var cells := PackedInt32Array()
	cells.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var qx := mini(x, size.x - 1 - x)
			var qy := mini(y, size.y - 1 - y)
			var kind := FLOOR
			if qx == 0 or qy == 0:
				kind = WALL
			else:
				var line: String = quarter[qy - 1]
				match line[qx - 1]:
					"#": kind = WALL
					"^": kind = HAZARD
			cells[y * size.x + x] = kind
	for dir in info.doors:
		for cell in door_cells(dir, size):
			cells[cell.y * size.x + cell.x] = FLOOR
	return cells


static func door_cells(dir: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in 4:
		match dir:
			Vector2i.UP: cells.append(Vector2i(size.x / 2 - 2 + i, 0))
			Vector2i.DOWN: cells.append(Vector2i(size.x / 2 - 2 + i, size.y - 1))
			Vector2i.LEFT: cells.append(Vector2i(0, size.y / 2 - 2 + i))
			Vector2i.RIGHT: cells.append(Vector2i(size.x - 1, size.y / 2 - 2 + i))
	return cells

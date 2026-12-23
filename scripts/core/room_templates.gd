class_name RoomTemplates
extends RefCounted
## Distribución de las salas, diseñada a mano.
##
## Solo se dibuja el cuarto superior izquierdo del interior (19x9); el resto
## se obtiene por simetría.  '.' suelo   '#' muro   '^' suelo electrificado

const COLS := 40
const ROWS := 20
const FLOOR := 0
const WALL := 1
const HAZARD := 2

const EMPTY := ["", "", "", "", "", "", "", "", ""]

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

const COMBAT := [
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
			return COMBAT[info.template]
		RoomInfo.Type.BOSS:
			return BOSS
	return EMPTY


## Devuelve COLS * ROWS celdas, con el borde y los huecos de las puertas.
static func build(info: RoomInfo) -> PackedInt32Array:
	var quarter := for_room(info)
	var cells := PackedInt32Array()
	cells.resize(COLS * ROWS)
	for y in ROWS:
		for x in COLS:
			var qx := mini(x, COLS - 1 - x)
			var qy := mini(y, ROWS - 1 - y)
			var kind := FLOOR
			if qx == 0 or qy == 0:
				kind = WALL
			else:
				var line: String = quarter[qy - 1]
				if line.length() >= qx:
					match line[qx - 1]:
						"#": kind = WALL
						"^": kind = HAZARD
			cells[y * COLS + x] = kind
	for dir in info.doors:
		for cell in door_cells(dir):
			cells[cell.y * COLS + cell.x] = FLOOR
	return cells


static func door_cells(dir: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in 4:
		match dir:
			Vector2i.UP: cells.append(Vector2i(COLS / 2 - 2 + i, 0))
			Vector2i.DOWN: cells.append(Vector2i(COLS / 2 - 2 + i, ROWS - 1))
			Vector2i.LEFT: cells.append(Vector2i(0, ROWS / 2 - 2 + i))
			Vector2i.RIGHT: cells.append(Vector2i(COLS - 1, ROWS / 2 - 2 + i))
	return cells

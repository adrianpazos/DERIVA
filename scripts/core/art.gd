class_name Art
extends RefCounted
## Todo el arte del juego: los sprites se escriben como texto y se convierten
## en texturas al arrancar. Se dibuja media figura y la otra se refleja.

const PALETTE := {
	"k": Color("1a1c2c"), "n": Color("333c57"), "d": Color("566c86"),
	"g": Color("94b0c2"), "w": Color("f4f4f4"), "r": Color("d6405a"),
	"o": Color("ef7d57"), "y": Color("ffcd75"), "c": Color("73eff7"),
	"b": Color("41a6f6"), "B": Color("3b5dc9"), "l": Color("5bd97e"),
	"p": Color("d49bff"), "P": Color("9b5de5"),
}

const PLAYER := [
	"....kkk",
	"..kkwww",
	".kwwwww",
	".kwkkkk",
	"kkwkccc",
	"kbwkccw",
	"kkwwkkk",
	".kkgwww",
	"..kkkkk",
	".kookgg",
	".kookgb",
	".kkkkgg",
	"..kgggg",
	"..kggkk",
	"..kddk.",
	"..kkkk.",
]

const DRONE := [
	".....kk",
	"...kkgg",
	"..kgggg",
	".kggddd",
	"kkgdkkk",
	"kdgkrrr",
	"kdgkrry",
	"kkgdkkk",
	".kggddd",
	"..kdddd",
	".kkkkkk",
	"kok..k.",
	".k.....",
]

const TURRET := [
	"......kk",
	"....kkgg",
	"...kgggg",
	"..kggddd",
	"..kgdkkk",
	"..kgkooo",
	"..kgkoyy",
	"..kgdkkk",
	"..kkgddd",
	".kddkkkk",
	"kdddddgg",
	"knnddddd",
	"kknnnnnn",
	".kkkkkkk",
]

const CHARGER := [
	".kk.....",
	"kyyk....",
	"kwyykkkk",
	".kyykooo",
	"..kkoooo",
	".kkooooo",
	"kkokkooo",
	"kookykko",
	"kookkkoo",
	"kooooook",
	"kkoooknn",
	".kkoooko",
	".kddkkkk",
	".kkkk...",
]

const SNIPER := [
	"......kk",
	".....kww",
	"....kwgg",
	"....kgkk",
	"...kkgkl",
	"...kgkll",
	"...kkgkl",
	"....kgkk",
	"....kdgg",
	"...kkddd",
	"..kdk.kk",
	".kdk..kd",
	"kdk...kd",
	"kk....kk",
]

const SPLITTER := [
	"....kkkk",
	"..kkpppp",
	".kpppPPP",
	".kpPPPPP",
	"kppPkkPP",
	"kpPkwwkP",
	"kpPkwrkP",
	"kpPPkkPk",
	"kPPPPPkk",
	".kPPPPPk",
	".kkPPPPP",
	"..kkkkkk",
]

const MINI := [
	"..kkk",
	".kppp",
	"kpPPP",
	"kPkwk",
	"kPkrk",
	"kPPkP",
	".kPPP",
	"..kkk",
]

const SHIELD := [
	".....kkk",
	"...kkbbb",
	"..kbbbbb",
	"..kbkkkk",
	"..kbkccc",
	"..kbbkkk",
	".kkBbbbb",
	"kbbkBBBB",
	"kbBkBBbb",
	"kkkkBBBB",
	"..kBBkkk",
	"..kBBk..",
	"..kkkk..",
]

const FOREMAN := [
	".........kkk",
	".......kkyyy",
	"......kyyyyy",
	"......kykkkk",
	"......kkkrrr",
	".kkkk.kykkkk",
	"kooookkoyyyy",
	"kokkookooooo",
	"kokkokoooooo",
	"koooookokkkk",
	".kkkokookyyk",
	"..kookookkyy",
	".kkkkkoooyyk",
	"kgggkkookkkk",
	"kgkgk.kooooo",
	"kgkgk.kkkkkk",
	"kkkkk.kddkk.",
	"......kddk..",
	".....kkddk..",
	".....kkkkk..",
]

static var _cache := {}


static func sprite(id: StringName) -> Texture2D:
	if not _cache.has(id):
		var rows: Array
		match id:
			&"player": rows = PLAYER
			&"drone": rows = DRONE
			&"turret": rows = TURRET
			&"charger": rows = CHARGER
			&"sniper": rows = SNIPER
			&"splitter": rows = SPLITTER
			&"mini": rows = MINI
			&"shield": rows = SHIELD
			&"foreman": rows = FOREMAN
		_cache[id] = _mirrored(rows)
	return _cache[id]


## Destello circular para mezclar de forma aditiva.
static func glow() -> Texture2D:
	return _radial(&"glow", 64, [0.0, 0.25, 1.0], [0.9, 0.3, 0.0])


## Luz amplia para PointLight2D.
static func light() -> Texture2D:
	return _radial(&"light", 256, [0.0, 0.45, 1.0], [1.0, 0.4, 0.0])


static func additive() -> CanvasItemMaterial:
	if not _cache.has(&"additive"):
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_cache[&"additive"] = material
	return _cache[&"additive"]


static func unshaded() -> CanvasItemMaterial:
	if not _cache.has(&"unshaded"):
		var material := CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_cache[&"unshaded"] = material
	return _cache[&"unshaded"]


## Material que pinta el sprite de blanco: se usa al recibir daño.
static func flash() -> ShaderMaterial:
	if not _cache.has(&"flash"):
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; render_mode unshaded;\nvoid fragment() { COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a); }"
		var material := ShaderMaterial.new()
		material.shader = shader
		_cache[&"flash"] = material
	return _cache[&"flash"]


static func crosshair() -> Texture2D:
	if not _cache.has(&"crosshair"):
		var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for i in 32:
			for t in range(14, 18):
				var gap := absf(i - 15.5) < 5.0
				if not gap:
					var inner: bool = t in [15, 16] and i > 0 and i < 31
					var color: Color = PALETTE["c"] if inner else PALETTE["k"]
					image.set_pixel(i, t, color)
					image.set_pixel(t, i, color)
		for x in range(15, 17):
			for y in range(15, 17):
				image.set_pixel(x, y, Color.WHITE)
		_cache[&"crosshair"] = ImageTexture.create_from_image(image)
	return _cache[&"crosshair"]


## Dibuja un icono de texto ('#' encendido) con el tamaño de píxel indicado.
static func draw_icon(canvas: CanvasItem, rows: PackedStringArray, at: Vector2, pixel: float, color: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				canvas.draw_rect(Rect2(at + Vector2(x, y) * pixel, Vector2(pixel, pixel)), color)


static func _mirrored(rows: Array) -> Texture2D:
	var half := 0
	for row: String in rows:
		half = maxi(half, row.length())
	var image := Image.create_empty(half * 2, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if PALETTE.has(row[x]):
				image.set_pixel(x, y, PALETTE[row[x]])
				image.set_pixel(half * 2 - 1 - x, y, PALETTE[row[x]])
	return ImageTexture.create_from_image(image)


static func _radial(id: StringName, size: int, offsets: Array, alphas: Array) -> Texture2D:
	if not _cache.has(id):
		var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		var center := (size - 1) / 2.0
		for y in size:
			for x in size:
				var d := Vector2(x - center, y - center).length() / center
				var alpha := 0.0
				for i in offsets.size() - 1:
					if d >= offsets[i] and d < offsets[i + 1]:
						alpha = lerpf(alphas[i], alphas[i + 1], inverse_lerp(offsets[i], offsets[i + 1], d))
				image.set_pixel(x, y, Color(1, 1, 1, alpha))
		_cache[id] = ImageTexture.create_from_image(image)
	return _cache[id]

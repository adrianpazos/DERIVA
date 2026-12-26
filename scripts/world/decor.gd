class_name Decor
extends RefCounted
## Ambientes de la estación: colores y objetos que visten cada sala.

const THEMES: Array[Dictionary] = [
	{"name": "Mantenimiento", "a": Color("3a4466"), "b": Color("353f5e"), "line": Color("262b44"), "tint": Color("73eff7")},
	{"name": "Hidroponía", "a": Color("34534a"), "b": Color("2f4a42"), "line": Color("1f342f"), "tint": Color("8ff08a")},
	{"name": "Fundición", "a": Color("594640"), "b": Color("4e3d3a"), "line": Color("35292a"), "tint": Color("ffa05a")},
	{"name": "Dormitorios", "a": Color("4b416b"), "b": Color("42395f"), "line": Color("2c2543"), "tint": Color("c89bff")},
]


## Objeto pegado a la cara de un muro. `at` es la esquina de la celda de suelo.
static func draw_wall_item(canvas: CanvasItem, theme: int, variant: int, at: Vector2, tint: Color) -> void:
	var ink := Color("1a1c2c")
	if variant == 0:
		# Rejilla de ventilación, común a todos los ambientes.
		canvas.draw_rect(Rect2(at + Vector2(2, -8), Vector2(12, 7)), ink)
		for i in 3:
			canvas.draw_rect(Rect2(at + Vector2(3, -7 + i * 2), Vector2(10, 1)), Color("566c86"))
		return
	match theme:
		0: # Consola con pantalla
			canvas.draw_rect(Rect2(at + Vector2(1, -10), Vector2(14, 15)), ink)
			canvas.draw_rect(Rect2(at + Vector2(2, -9), Vector2(12, 7)), tint.darkened(0.55))
			canvas.draw_rect(Rect2(at + Vector2(3, -8), Vector2(7, 1)), tint)
			canvas.draw_rect(Rect2(at + Vector2(3, -6), Vector2(9, 1)), tint.darkened(0.2))
			canvas.draw_rect(Rect2(at + Vector2(2, -1), Vector2(12, 5)), Color("566c86"))
			for i in 4:
				canvas.draw_rect(Rect2(at + Vector2(3 + i * 3, 1), Vector2(1, 1)), Color("ffcd75"))
		1: # Jardinera
			canvas.draw_rect(Rect2(at + Vector2(1, -1), Vector2(14, 7)), ink)
			canvas.draw_rect(Rect2(at + Vector2(2, 0), Vector2(12, 5)), Color("6b5140"))
			for i in 4:
				var x := 3.0 + i * 3.0
				var height := 6.0 + (i * 5 + variant * 3) % 5
				canvas.draw_line(at + Vector2(x, 1), at + Vector2(x + (i % 2) * 2 - 1, 1 - height), Color("3f9b58"), 2.0)
				canvas.draw_circle(at + Vector2(x + (i % 2) * 2 - 1, 1 - height), 2.5, Color("6fd07a") if i % 2 == 0 else Color("4db866"))
		2: # Horno
			canvas.draw_rect(Rect2(at + Vector2(0, -11), Vector2(16, 17)), ink)
			canvas.draw_rect(Rect2(at + Vector2(1, -10), Vector2(14, 15)), Color("5b5560"))
			canvas.draw_rect(Rect2(at + Vector2(3, -5), Vector2(10, 7)), Color("ef7d57"))
			canvas.draw_rect(Rect2(at + Vector2(5, -3), Vector2(6, 4)), Color("ffcd75"))
			for i in 3:
				canvas.draw_rect(Rect2(at + Vector2(4 + i * 3, -5), Vector2(1, 7)), ink)
		_: # Casilleros
			canvas.draw_rect(Rect2(at + Vector2(0, -11), Vector2(16, 16)), ink)
			for i in 2:
				canvas.draw_rect(Rect2(at + Vector2(1 + i * 7, -10), Vector2(6, 14)), Color("7a6ca8") if (variant + i) % 2 else Color("6a5d95"))
				canvas.draw_rect(Rect2(at + Vector2(2 + i * 7, -8), Vector2(4, 1)), ink)
				canvas.draw_rect(Rect2(at + Vector2(2 + i * 7, -6), Vector2(4, 1)), ink)
				canvas.draw_rect(Rect2(at + Vector2(5 + i * 7, -2), Vector2(1, 2)), Color("ffcd75"))


## Detalle plano sobre el suelo.
static func draw_floor_item(canvas: CanvasItem, theme: int, variant: int, at: Vector2, rng: RandomNumberGenerator) -> void:
	var middle := at + Vector2(8, 8)
	match variant:
		0: # Cable suelto
			var points := PackedVector2Array()
			for i in 6:
				points.append(at + Vector2(i * 6 - 6, 8 + rng.randf_range(-6, 6)))
			canvas.draw_polyline(points, Color("1a1c2c"), 2.0)
			canvas.draw_polyline(points, Color("b13e53") if theme % 2 else Color("3b5dc9"), 1.0)
		1: # Mancha
			for i in 5:
				canvas.draw_circle(middle + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6)), rng.randf_range(2, 6), Color(0.05, 0.06, 0.1, 0.22))
		2: # Escombros
			for i in 7:
				var size := rng.randf_range(1, 3)
				canvas.draw_rect(Rect2(middle + Vector2(rng.randf_range(-10, 10), rng.randf_range(-8, 8)), Vector2(size, size)), Color("8b9bb4") if i % 2 else Color("566c86"))
		3: # Propio del ambiente
			match theme:
				1:
					for i in 6:
						var base := middle + Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 7))
						canvas.draw_line(base, base + Vector2(rng.randf_range(-2, 2), -4), Color("4db866"), 1.0)
				2:
					canvas.draw_circle(middle, 6.0, Color("2a1f22"))
					canvas.draw_circle(middle, 4.0, Color("4a3030"))
					canvas.draw_circle(middle + Vector2(-1, 0), 2.0, Color("6b3d33"))
				3:
					canvas.draw_rect(Rect2(at + Vector2(1, 3), Vector2(15, 10)), Color("8d7fc0"))
					canvas.draw_rect(Rect2(at + Vector2(3, 5), Vector2(11, 6)), Color("5c4f8a"))
				_:
					canvas.draw_rect(Rect2(at + Vector2(3, 4), Vector2(9, 7)), Color("1a1c2c"))
					canvas.draw_rect(Rect2(at + Vector2(4, 5), Vector2(7, 5)), Color("94b0c2"))


## Señalización pintada en el centro de la sala.
static func draw_emblem(canvas: CanvasItem, theme: int, center: Vector2, label: String) -> void:
	var paint := Color(THEMES[theme].tint, 0.13)
	canvas.draw_arc(center, 40.0, 0.0, TAU, 48, paint, 3.0)
	for i in 4:
		var angle := i * TAU / 4.0 + PI / 4.0
		canvas.draw_line(center + Vector2.from_angle(angle) * 44.0, center + Vector2.from_angle(angle) * 54.0, paint, 5.0)
	canvas.draw_string(ThemeDB.fallback_font, center + Vector2(-40, 8), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, paint)

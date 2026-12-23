class_name Starfield
extends Control
## Fondo del menú: estrellas a la deriva y la silueta de la estación.

var _stars: Array[Vector3] = []
var _time := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 140:
		_stars.append(Vector3(randf() * 640, randf() * 360, randf_range(0.15, 1.0)))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("090b14"))
	draw_circle(Vector2(560, 400), 190, Color("131a33"))
	draw_arc(Vector2(560, 400), 190, PI, TAU, 90, Color("3b5dc9"), 1.5)
	for star in _stars:
		var x := fposmod(star.x - _time * star.z * 9.0, 640.0)
		draw_rect(Rect2(x, star.y, 1 + star.z, 1 + star.z), Color(0.75, 0.85, 1.0, star.z * 0.8))
	_draw_station(Vector2(108, 180 + sin(_time * 0.4) * 5.0))


func _draw_station(at: Vector2) -> void:
	var turn := _time * 0.08
	var hull := Color("333c57")
	for i in 6:
		var from := turn + i * TAU / 6.0
		draw_arc(at, 74, from, from + 0.85, 14, hull, 15.0)
		draw_arc(at, 80, from, from + 0.85, 14, Color("566c86"), 2.0)
		var lamp := at + Vector2.from_angle(from + 0.42) * 73
		draw_rect(Rect2(lamp - Vector2(2, 2), Vector2(4, 4)), Color("ffcd75") if i % 2 == 0 else Color("73eff7"))
		draw_line(at, at + Vector2.from_angle(from + 0.42) * 66, hull, 4.0)
	draw_circle(at, 24, hull)
	draw_arc(at, 24, 0, TAU, 30, Color("566c86"), 2.0)
	var pulse := 0.5 + 0.5 * sin(_time * 2.0)
	draw_circle(at, 10 + pulse * 3.0, Color(1, 0.3, 0.43, 0.25))
	draw_circle(at, 8, Color("d6405a"))
	draw_circle(at, 3.5, Color("ffcd75"))

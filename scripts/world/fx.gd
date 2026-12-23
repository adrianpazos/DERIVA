class_name Fx
extends Node2D
## Partículas, destellos, anillos y números de daño, en un solo nodo.

const MAX_PARTICLES := 400

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _texts: Array[Dictionary] = []


func _ready() -> void:
	material = Art.additive()
	z_index = 20


func clear() -> void:
	_particles.clear()
	_rings.clear()
	_texts.clear()


func burst(at: Vector2, color: Color, amount: int, speed := 90.0, direction := Vector2.ZERO) -> void:
	for i in amount:
		if _particles.size() >= MAX_PARTICLES:
			return
		var angle := randf() * TAU
		if direction != Vector2.ZERO:
			angle = direction.angle() + randf_range(-0.6, 0.6)
		var life := randf_range(0.18, 0.5)
		_particles.append({
			"pos": at, "vel": Vector2.from_angle(angle) * speed * randf_range(0.3, 1.0),
			"life": life, "max": life, "size": randf_range(1.0, 2.6), "color": color,
		})


func ring(at: Vector2, color: Color, radius: float, duration := 0.35) -> void:
	_rings.append({"pos": at, "color": color, "radius": radius, "life": duration, "max": duration})


func text(at: Vector2, content: String, color: Color) -> void:
	_texts.append({"pos": at, "text": content, "color": color, "life": 0.6})


func explosion(at: Vector2, color: Color, size := 1.0) -> void:
	burst(at, color, int(22 * size), 130.0 * size)
	burst(at, Color("ffcd75"), int(10 * size), 70.0 * size)
	ring(at, color, 26.0 * size)


func _process(delta: float) -> void:
	for p in _particles:
		p.life -= delta
		p.pos += p.vel * delta
		p.vel *= exp(-4.0 * delta)
	for r in _rings:
		r.life -= delta
	for t in _texts:
		t.life -= delta
		t.pos.y -= 26.0 * delta
	_particles = _particles.filter(_alive)
	_rings = _rings.filter(_alive)
	_texts = _texts.filter(_alive)
	queue_redraw()


func _alive(item: Dictionary) -> bool:
	return item.life > 0.0


func _draw() -> void:
	for p in _particles:
		var k: float = p.life / p.max
		var color: Color = p.color
		color.a = k
		var size: float = p.size * (0.5 + k * 0.5)
		draw_rect(Rect2(p.pos - Vector2(size, size) / 2.0, Vector2(size, size)), color)
	for r in _rings:
		var k: float = 1.0 - r.life / r.max
		var color: Color = r.color
		color.a = 1.0 - k
		draw_arc(r.pos, maxf(1.0, r.radius * sqrt(k)), 0.0, TAU, 32, color, 2.0 * (1.0 - k) + 0.5)
	for t in _texts:
		var color: Color = t.color
		color.a = clampf(t.life * 3.0, 0.0, 1.0)
		draw_string(ThemeDB.fallback_font, t.pos - Vector2(20, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 8, color)

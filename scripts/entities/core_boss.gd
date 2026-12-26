class_name CoreBoss
extends Enemy
## El Núcleo: encadena patrones de disparo. A media vida se enfurece y
## empieza a llamar drones.

signal phase_changed

const PATTERNS_1: Array[StringName] = [&"rings", &"fans", &"spiral"]
const PATTERNS_2: Array[StringName] = [&"summon", &"spiral", &"fans", &"cross", &"rings"]
const MAX_DRONES := 4

var phase := 1

var _home := Vector2.ZERO
var _pattern: StringName
var _pattern_index := -1
var _pattern_left := 0.0
var _rest := 1.0
var _shot_wait := 0.0
var _angle := 0.0
var _drift := 0.0
var _transition := 0.0


func _init() -> void:
	max_health = 950.0
	radius = 24.0
	half = 20.0
	color = Color("ff4d6d")
	spawn_time = 1.8
	knockback_factor = 0.0
	death_size = 3.0
	title = "EL NÚCLEO"


func _ready() -> void:
	super()
	material = Art.unshaded()
	_home = position
	health.changed.connect(_check_phase)


func can_be_hit() -> bool:
	return super() and _transition <= 0.0


func _on_spawned() -> void:
	Sfx.play(&"roar")
	world.shake(6.0)


func _check_phase() -> void:
	if phase == 1 and health.ratio() <= 0.5 and not health.is_dead():
		phase = 2
		_transition = 1.4
		_pattern = &""
		_pattern_index = -1
		_rest = 0.4
		world.clear_enemy_bullets.call_deferred()
		world.shake(8.0)
		world.fx.ring(position, color, 160.0, 0.8)
		Sfx.play(&"roar")
		phase_changed.emit()


func _act(delta: float) -> void:
	if _transition > 0.0:
		_transition -= delta
		return
	_drift += delta * (0.6 if phase == 1 else 0.95)
	var goal := _home + Vector2(sin(_drift) * 150.0, sin(_drift * 2.0) * 34.0)
	position = position.move_toward(goal, 90.0 * delta)

	if _pattern == &"":
		_rest -= delta
		if _rest <= 0.0:
			_next_pattern()
		return
	_pattern_left -= delta
	_shot_wait -= delta
	if _shot_wait <= 0.0:
		_fire()
	if _pattern_left <= 0.0:
		_pattern = &""
		_rest = 1.0 if phase == 1 else 0.65


func _next_pattern() -> void:
	var patterns := PATTERNS_1 if phase == 1 else PATTERNS_2
	_pattern_index = (_pattern_index + 1) % patterns.size()
	_pattern = patterns[_pattern_index]
	_shot_wait = 0.0
	_pattern_left = {&"rings": 2.4, &"fans": 2.2, &"spiral": 3.0, &"cross": 2.6, &"summon": 0.1}[_pattern]


func _fire() -> void:
	var to_player := position.direction_to(world.player.position)
	match _pattern:
		&"rings":
			_shot_wait = 0.8
			_angle += 0.2
			var amount := 14 if phase == 1 else 18
			for i in amount:
				shoot(Vector2.from_angle(_angle + TAU * i / amount), 95.0)
		&"fans":
			_shot_wait = 0.55 if phase == 1 else 0.42
			for i in range(-2, 3):
				shoot(to_player.rotated(i * 0.2), 160.0)
		&"spiral":
			_shot_wait = 0.1
			_angle += 0.27
			for i in (2 if phase == 1 else 3):
				shoot(Vector2.from_angle(_angle + TAU * i / (2 if phase == 1 else 3)), 105.0)
		&"cross":
			_shot_wait = 0.13
			_angle += 0.06
			for i in 4:
				shoot(Vector2.from_angle(_angle + TAU * i / 4.0), 130.0)
		&"summon":
			_shot_wait = 1.0
			var amount := mini(2, MAX_DRONES - (world.enemies.size() - 1))
			for i in amount:
				var x := clampf(position.x - 60 + 120 * i, 130.0, world.room.size.x - 130.0)
				world.spawn_enemy(Drone.new(), Vector2(x, position.y + 20))
	Sfx.play(&"enemy_shoot", -7.0)


func _draw_extra() -> void:
	var white := _flash > 0.0
	var rage := 1.0 if phase == 1 else 1.8
	var pulse := 0.5 + 0.5 * sin(_time * 4.0 * rage)
	draw_texture_rect(Art.glow(), Rect2(-52, -52, 104, 104), false, Color(color, 0.35 + pulse * 0.25))
	# Placas giratorias exteriores.
	for i in 6:
		var from := _time * 0.7 * rage + i * TAU / 6.0
		var ring := 26.0 + (0.0 if phase == 1 else 3.0 * pulse)
		draw_arc(Vector2.ZERO, ring, from, from + 0.78, 8, Color("1a1c2c"), 9.0)
		draw_arc(Vector2.ZERO, ring, from + 0.05, from + 0.73, 8, Color.WHITE if white else Color("94b0c2"), 5.0)
	draw_circle(Vector2.ZERO, 19.0, Color("1a1c2c"))
	draw_circle(Vector2.ZERO, 17.0, Color.WHITE if white else Color("566c86"))
	draw_circle(Vector2.ZERO, 12.0, Color("1a1c2c"))
	# El ojo sigue al jugador.
	var look := position.direction_to(world.player.position) * 4.0
	draw_circle(look, 7.5, color)
	draw_circle(look, 3.5 + pulse, Color("ffcd75") if phase == 1 else Color.WHITE)
	if _transition > 0.0:
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 40, Color(1, 1, 1, 0.4 + 0.4 * sin(_time * 30.0)), 2.0)

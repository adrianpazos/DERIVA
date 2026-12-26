class_name Foreman
extends Enemy
## El Capataz, minijefe a mitad del mapa. Golpea el suelo, embiste y llama
## drones. Si choca contra un muro queda atascado y recibe el doble de daño.

enum State { CHASE, SLAM, WINDUP, CHARGE, STUCK }

const SPEED := 58.0
const CHARGE_SPEED := 310.0
const SLAM_RADIUS := 48.0
const MAX_DRONES := 3

var _state := State.CHASE
var _timer := 1.2
var _turn := 0
var _direction := Vector2.RIGHT


func _init() -> void:
	sprite_id = &"foreman"
	max_health = 420.0
	radius = 13.0
	half = 7.5
	color = Color("ffa14a")
	spawn_time = 1.5
	knockback_factor = 0.0
	death_size = 2.2
	shards = 14
	title = "EL CAPATAZ"


func _on_spawned() -> void:
	Sfx.play(&"roar")
	world.shake(5.0)


func take_hit(damage: float, direction: Vector2) -> void:
	super(damage * (2.0 if _state == State.STUCK else 1.0), direction)


func _act(delta: float) -> void:
	_timer -= delta
	var target := world.player.position
	_sprite.position = Vector2.ZERO
	match _state:
		State.CHASE:
			walk(chase_direction() * SPEED * delta)
			_sprite.position.y = -absf(sin(_time * 6.0)) * 2.0
			if _timer <= 0.0:
				_choose_attack(target)
		State.SLAM:
			_sprite.position.y = -8.0 * sin(clampf(1.0 - _timer / 0.75, 0.0, 1.0) * PI)
			if _timer <= 0.0:
				_slam()
		State.WINDUP:
			if _timer > 0.25:
				_direction = position.direction_to(target)
			_sprite.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) - _direction * 3.0
			if _timer <= 0.0:
				_enter(State.CHARGE, 1.4)
		State.CHARGE:
			world.fx.burst(position, color, 1, 40.0)
			var hit := walk(_direction * CHARGE_SPEED * delta)
			if hit and not world.smash_props(position + _direction * 12.0, 20.0):
				world.shake(7.0)
				world.fx.burst(position + _direction * 10.0, Color("ffcd75"), 20, 150.0, -_direction)
				Sfx.play(&"slam")
				_enter(State.STUCK, 1.7)
			elif _timer <= 0.0:
				_enter(State.CHASE, 0.8)
		State.STUCK:
			if _timer <= 0.0:
				_enter(State.CHASE, 0.9)


func _choose_attack(target: Vector2) -> void:
	_turn += 1
	if health.ratio() < 0.6 and _turn % 3 == 0:
		for i in mini(2, MAX_DRONES - (world.enemies.size() - 1)):
			world.spawn_enemy(Drone.new(), world.room.random_floor(world._rng, target, 90.0))
		Sfx.play(&"roar", -8.0)
		_enter(State.CHASE, 1.0)
	elif _turn % 2 == 0 and world.room.has_sight(position, target):
		_direction = position.direction_to(target)
		_enter(State.WINDUP, 0.7)
		Sfx.play(&"charge")
	else:
		_enter(State.SLAM, 0.75)


func _slam() -> void:
	world.shake(7.0)
	world.fx.ring(position, color, SLAM_RADIUS, 0.3)
	world.smash_props(position, SLAM_RADIUS)
	Sfx.play(&"slam")
	if position.distance_to(world.player.position) < SLAM_RADIUS:
		world.player.take_hit()
	var amount := 10 if health.ratio() > 0.5 else 14
	var offset := randf() * TAU
	for i in amount:
		shoot(Vector2.from_angle(offset + TAU * i / amount), 105.0)
	_enter(State.CHASE, randf_range(1.2, 1.7))


func _enter(state: State, duration: float) -> void:
	_state = state
	_timer = duration


func _draw_extra() -> void:
	match _state:
		State.SLAM:
			draw_arc(Vector2.ZERO, SLAM_RADIUS, 0.0, TAU, 40, Color(1, 0.35, 0.3, 0.7), 1.5)
			draw_circle(Vector2.ZERO, SLAM_RADIUS * (1.0 - _timer / 0.75), Color(1, 0.35, 0.3, 0.18))
		State.WINDUP:
			draw_line(_direction * 14.0, _direction * 300.0, Color(1, 0.35, 0.3, 0.3), 14.0)
		State.STUCK:
			for i in 4:
				var angle := _time * 6.0 + i * TAU / 4.0
				draw_circle(Vector2(cos(angle) * 14.0, -18.0 + sin(angle) * 4.0), 2.0, Color("ffcd75"))

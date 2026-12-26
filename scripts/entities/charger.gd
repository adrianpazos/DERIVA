class_name Charger
extends Enemy
## Se acerca, avisa y embiste en línea recta. Si choca, queda aturdido.

enum State { CHASE, WINDUP, CHARGE, STUN }

const WALK_SPEED := 48.0
const CHARGE_SPEED := 330.0
const CHARGE_RANGE := 170.0

var _state := State.CHASE
var _timer := 0.6
var _direction := Vector2.RIGHT


func _init() -> void:
	sprite_id = &"charger"
	max_health = 24.0
	radius = 8.5
	half = 6.0
	color = Color("ffa14a")
	knockback_factor = 0.3
	death_size = 1.3
	shards = 3


func _act(delta: float) -> void:
	_timer -= delta
	var player_pos := world.player.position
	_sprite.position = Vector2.ZERO
	match _state:
		State.CHASE:
			walk((chase_direction() + separation()).normalized() * WALK_SPEED * delta)
			_sprite.position.y = -absf(sin(_time * 8.0)) * 1.5
			if _timer <= 0.0 and position.distance_to(player_pos) < CHARGE_RANGE and world.room.has_sight(position, player_pos):
				_direction = position.direction_to(player_pos)
				_enter(State.WINDUP, 0.6)
				Sfx.play(&"charge", -5.0)
		State.WINDUP:
			# Sigue apuntando solo al principio: así se puede esquivar.
			if _timer > 0.25:
				_direction = position.direction_to(player_pos)
			_sprite.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) - _direction * 2.0
			if _timer <= 0.0:
				_enter(State.CHARGE, 1.0)
		State.CHARGE:
			world.fx.burst(position, color, 1, 30.0)
			if walk(_direction * CHARGE_SPEED * delta) and not world.smash_props(position + _direction * 10.0, 16.0):
				world.shake(3.5)
				world.fx.burst(position, Color("ffcd75"), 12, 110.0, -_direction)
				Sfx.play(&"hit")
				_enter(State.STUN, 1.1)
			elif _timer <= 0.0:
				_enter(State.CHASE, 0.8)
		State.STUN:
			if _timer <= 0.0:
				_enter(State.CHASE, 0.7)


func _enter(state: State, duration: float) -> void:
	_state = state
	_timer = duration


func _draw_extra() -> void:
	if _state == State.WINDUP:
		var width := 2.0 + (0.6 - _timer) * 10.0
		draw_line(_direction * 10.0, _direction * 190.0, Color(1, 0.35, 0.3, 0.3), width)
	elif _state == State.STUN:
		for i in 3:
			var angle := _time * 6.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(angle) * 9.0, -13.0 + sin(angle) * 3.0), 1.5, Color("ffcd75"))

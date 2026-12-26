class_name Turret
extends Enemy
## No se mueve. Apunta, avisa y dispara ráfagas de tres.

enum State { WAIT, AIM, BURST }

const BURST_SHOTS := 3
const SHOT_GAP := 0.14
const BULLET_SPEED := 150.0

var _state := State.WAIT
var _timer := randf_range(0.4, 1.2)
var _shots := 0
var _aim := Vector2.DOWN


func _init() -> void:
	sprite_id = &"turret"
	max_health = 14.0
	radius = 8.0
	color = Color("ef7d57")
	knockback_factor = 0.0
	shards = 2


func _act(delta: float) -> void:
	_timer -= delta
	match _state:
		State.WAIT:
			if _timer <= 0.0:
				if world.room.has_sight(position, world.player.position):
					_enter(State.AIM, 0.5)
				else:
					_timer = 0.2
		State.AIM:
			_aim = position.direction_to(world.player.position)
			if _timer <= 0.0:
				_shots = BURST_SHOTS
				_enter(State.BURST, 0.0)
		State.BURST:
			if _timer <= 0.0:
				shoot(_aim, BULLET_SPEED)
				Sfx.play(&"enemy_shoot", -8.0)
				_shots -= 1
				_timer = SHOT_GAP
				if _shots <= 0:
					_enter(State.WAIT, randf_range(1.1, 1.7))


func _enter(state: State, duration: float) -> void:
	_state = state
	_timer = duration


func _draw_extra() -> void:
	if _state == State.AIM:
		draw_line(_aim * 10.0, _aim * 60.0, Color(color, 0.5), 1.0)
		draw_circle(_aim * 10.0, 3.0, Color(1, 0.8, 0.46, 0.9))

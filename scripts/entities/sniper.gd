class_name Sniper
extends Enemy
## Guarda distancia, te marca con un láser y dispara una bala muy rápida.

enum State { MOVE, AIM, LOCK }

const SPEED := 60.0
const KEEP_AWAY := 120.0
const BULLET_SPEED := 430.0

var _state := State.MOVE
var _timer := randf_range(0.8, 1.6)
var _aim := Vector2.RIGHT


func _init() -> void:
	sprite_id = &"sniper"
	max_health = 11.0
	color = Color("5bd97e")
	shards = 2


func _act(delta: float) -> void:
	_timer -= delta
	var target := world.player.position
	var sees := world.room.has_sight(position, target)
	match _state:
		State.MOVE:
			var direction := separation()
			if position.distance_to(target) < KEEP_AWAY:
				direction -= position.direction_to(target)
			elif not sees:
				direction += chase_direction()
			walk(direction.limit_length() * SPEED * delta)
			if _timer <= 0.0 and sees:
				_enter(State.AIM, 0.85)
		State.AIM:
			_aim = position.direction_to(target)
			if not sees:
				_enter(State.MOVE, 0.5)
			elif _timer <= 0.0:
				# Deja de seguirte: es el momento de esquivar.
				_enter(State.LOCK, 0.32)
				Sfx.play(&"charge", -14.0)
		State.LOCK:
			if _timer <= 0.0:
				shoot(_aim, BULLET_SPEED, 3.5)
				world.shake(2.0)
				Sfx.play(&"sniper", -6.0)
				_enter(State.MOVE, randf_range(1.5, 2.2))


func _enter(state: State, duration: float) -> void:
	_state = state
	_timer = duration


func _draw_extra() -> void:
	if _state == State.MOVE:
		return
	var reach := 10.0
	while reach < 640.0 and not world.room.is_solid_at(position + _aim * reach):
		reach += 6.0
	var locked := _state == State.LOCK
	draw_line(_aim * 8.0, _aim * reach, Color(1, 0.3, 0.35, 0.95 if locked else 0.4), 2.0 if locked else 1.0)

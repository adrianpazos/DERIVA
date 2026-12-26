class_name ShieldBearer
extends Enemy
## Su escudo detiene las balas de frente. Lo baja un momento para disparar.

enum State { ADVANCE, ATTACK }

const SPEED := 46.0
const TURN_SPEED := 1.7
## Mitad del ángulo que cubre el escudo.
const COVER := 1.05

var _state := State.ADVANCE
var _timer := randf_range(1.8, 2.6)
var _facing := Vector2.DOWN
var _spark := 0.0
var _fired := false


func _init() -> void:
	sprite_id = &"shield"
	max_health = 22.0
	radius = 8.0
	color = Color("41a6f6")
	knockback_factor = 0.3
	shards = 3


func _on_spawned() -> void:
	_facing = position.direction_to(world.player.position)


func take_hit(damage: float, direction: Vector2) -> void:
	if _state == State.ADVANCE and absf(_facing.angle_to(-direction)) < COVER:
		_spark = 0.12
		world.fx.burst(position + _facing * 12.0, Color("73eff7"), 4, 80.0, _facing)
		Sfx.play(&"block", -9.0)
		return
	super(damage, direction)


func _act(delta: float) -> void:
	_timer -= delta
	_spark = maxf(_spark - delta, 0.0)
	var to_player := position.direction_to(world.player.position)
	match _state:
		State.ADVANCE:
			var turn := _facing.angle_to(to_player)
			_facing = _facing.rotated(clampf(turn, -TURN_SPEED * delta, TURN_SPEED * delta))
			walk((chase_direction() + separation()).normalized() * SPEED * delta)
			if _timer <= 0.0 and world.room.has_sight(position, world.player.position):
				_state = State.ATTACK
				_timer = 1.1
				_fired = false
		State.ATTACK:
			if not _fired and _timer <= 0.6:
				_fired = true
				for i in range(-1, 2):
					shoot(to_player.rotated(i * 0.24), 135.0)
				Sfx.play(&"enemy_shoot", -7.0)
			if _timer <= 0.0:
				_state = State.ADVANCE
				_timer = randf_range(1.8, 2.6)
				_facing = to_player


func _draw_extra() -> void:
	var angle := _facing.angle()
	if _state == State.ATTACK:
		if not _fired:
			draw_circle(position.direction_to(world.player.position) * 10.0, 3.0, Color("ffcd75"))
		return
	var shine := Color.WHITE if _spark > 0.0 else Color("73eff7")
	draw_arc(Vector2.ZERO, 14.0, angle - COVER, angle + COVER, 14, Color("1a1c2c"), 6.0)
	draw_arc(Vector2.ZERO, 14.0, angle - COVER + 0.05, angle + COVER - 0.05, 14, shine, 3.0)

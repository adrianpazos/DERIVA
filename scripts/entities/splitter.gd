class_name Splitter
extends Enemy
## Persigue despacio. Al morir se parte en dos copias pequeñas y veloces.

const SPEED := 56.0
const MINI_SPEED := 100.0

var small := false

var _direction := Vector2.ZERO


func _init(is_small := false) -> void:
	small = is_small
	color = Color("c77dff")
	if small:
		sprite_id = &"mini"
		max_health = 5.0
		radius = 5.0
		half = 4.0
		spawn_time = 0.3
	else:
		sprite_id = &"splitter"
		max_health = 15.0
		radius = 8.0


func _act(delta: float) -> void:
	var wanted := (chase_direction() + separation() * 1.5).normalized()
	_direction = _direction.lerp(wanted, 1.0 - exp(-5.0 * delta))
	walk(_direction * (MINI_SPEED if small else SPEED) * delta)
	var stretch := sin(_time * (14.0 if small else 8.0)) * 0.1
	_sprite.scale = Vector2(1.0 + stretch, 1.0 - stretch)


func _die() -> void:
	if not small:
		for side: float in [-1.0, 1.0]:
			var at := position + Vector2(side * 9.0, 0)
			world.spawn_enemy(Splitter.new(true), at if world.room.box_free(at, 4.0) else position)
	super()

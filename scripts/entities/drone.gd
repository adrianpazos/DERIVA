class_name Drone
extends Enemy
## Persigue al jugador y golpea al contacto. Zigzaguea un poco.

const SPEED := 74.0

var _direction := Vector2.ZERO


func _init() -> void:
	sprite_id = &"drone"
	max_health = 8.0
	color = Color("ff6b81")


func _act(delta: float) -> void:
	var wanted := (chase_direction() + separation() * 1.4).normalized()
	wanted = wanted.rotated(sin(_time * 3.0) * 0.35)
	_direction = _direction.lerp(wanted, 1.0 - exp(-6.0 * delta))
	walk(_direction * SPEED * delta)
	_sprite.position.y = sin(_time * 6.0) * 1.5 - 2.0
	_sprite.rotation = _direction.x * 0.2

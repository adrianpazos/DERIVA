class_name Shard
extends Node2D
## Fragmento de energía: carga la sobrecarga del jugador.

const MAGNET_RANGE := 75.0
const LIFE := 14.0

var world: World
var velocity := Vector2.ZERO

var _life := LIFE
var _age := 0.0


func _ready() -> void:
	material = Art.unshaded()


func _physics_process(delta: float) -> void:
	_age += delta
	_life -= delta
	var player := world.player
	if _life <= 0.0:
		queue_free()
		return
	if player.health.is_dead():
		return
	var distance := position.distance_to(player.position)
	# Al limpiar la sala, todos vuelan hacia el jugador.
	if _age > 0.25 and (distance < MAGNET_RANGE or not world.room.locked):
		velocity = velocity.lerp(position.direction_to(player.position) * 330.0, 1.0 - exp(-9.0 * delta))
	else:
		velocity *= exp(-5.0 * delta)
	position += velocity * delta
	position = position.clamp(Vector2(18, 18), world.room.size - Vector2(18, 18))
	if _age > 0.2 and distance < 11.0:
		player.add_energy(1.0)
		Sfx.play(&"shard", -12.0, 0.15)
		queue_free()


func _draw() -> void:
	draw_texture_rect(Art.glow(), Rect2(-9, -9, 18, 18), false, Color(1, 0.8, 0.46, 0.5))
	draw_colored_polygon([Vector2(0, -3.5), Vector2(2.5, 0), Vector2(0, 3.5), Vector2(-2.5, 0)], Color("ffcd75"))
	draw_rect(Rect2(-0.7, -1.5, 1.4, 3), Color.WHITE)

class_name Enemy
extends Node2D
## Base de todos los enemigos: aparición, daño, empuje, contacto y muerte.
## Cada enemigo concreto implementa `_act`.

var world: World
var health := Health.new()
var max_health := 8.0
var radius := 7.0
var half := 5.0
var color := Color("d6405a")
## Tiempo de aviso antes de aparecer del todo.
var spawn_time := 0.8
var knockback_factor := 1.0
var sprite_id: StringName
var death_size := 1.0
## Fragmentos que suelta al morir.
var shards := 1
## Nombre para la barra de vida de los jefes.
var title := ""

var _spawn_left := 0.0
var _flash := 0.0
var _knockback := Vector2.ZERO
var _time := randf() * 10.0
var _sprite := Sprite2D.new()


func _ready() -> void:
	add_child(health)
	health.setup(max_health)
	health.died.connect(_die)
	_spawn_left = spawn_time
	if sprite_id:
		_sprite.texture = Art.sprite(sprite_id)
	add_child(_sprite)
	_sprite.visible = false


func is_spawning() -> bool:
	return _spawn_left > 0.0


func can_be_hit() -> bool:
	return not is_spawning() and not health.is_dead()


func take_hit(damage: float, direction: Vector2) -> void:
	Enemy.apply_hit(self, damage, direction)


static func apply_hit(enemy: Enemy, damage: float, direction: Vector2) -> void:
	enemy._flash = 0.08
	enemy._knockback += direction * 70.0 * enemy.knockback_factor
	enemy.world.fx.text(enemy.position + Vector2(randf_range(-6, 6), -12), str(maxi(1, roundi(damage))), Color.WHITE)
	Sfx.play(&"hit", -8.0)
	enemy.health.hurt(damage)


## Daño de una explosión: ningún escudo lo detiene.
func take_blast(damage: float, direction: Vector2) -> void:
	Enemy.apply_hit(self, damage, direction)


func _physics_process(delta: float) -> void:
	_time += delta
	if health.is_dead():
		return
	if is_spawning():
		_spawn_left -= delta
		if not is_spawning():
			_sprite.visible = true
			world.fx.ring(position, color, 20.0)
			_on_spawned()
		return
	if world.transitioning:
		return
	_act(delta)
	if _knockback.length() > 2.0:
		walk(_knockback * delta)
		_knockback *= exp(-10.0 * delta)
	var player := world.player
	if player.can_be_hit() and position.distance_to(player.position) < radius + Player.HIT_RADIUS:
		player.take_hit()


func _on_spawned() -> void:
	pass


## Comportamiento propio de cada enemigo.
func _act(_delta: float) -> void:
	pass


## Se mueve respetando los muros. Devuelve true si chocó.
func walk(motion: Vector2) -> bool:
	var result := world.room.move_box(position, half, motion)
	position = result[0]
	return result[1]


## Dirección hacia el jugador, rodeando obstáculos si no lo ve.
func chase_direction() -> Vector2:
	var target := world.player.position
	if world.room.has_sight(position, target):
		return position.direction_to(target)
	return world.room.flow_direction(position)


## Empuje suave para que los enemigos no se amontonen.
func separation() -> Vector2:
	var push := Vector2.ZERO
	for other in world.enemies:
		if other == self or other.is_spawning():
			continue
		var gap := position - other.position
		var distance := gap.length()
		if distance > 0.1 and distance < 20.0:
			push += gap / distance * (1.0 - distance / 20.0)
	return push


func shoot(direction: Vector2, speed: float, bullet_radius := 4.0) -> void:
	world.spawn_bullet(Bullet.enemy_shot(position + direction * radius, direction * speed, bullet_radius))


func _die() -> void:
	world.fx.explosion(position, color, death_size)
	world.shake(2.5 * death_size)
	Sfx.play(&"explode", -4.0)
	world.remove_enemy(self)
	queue_free()


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_sprite.material = Art.flash() if _flash > 0.0 else Art.unshaded()
	queue_redraw()


func _draw() -> void:
	if is_spawning():
		_draw_warning()
		return
	draw_set_transform(Vector2(0, radius), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(Art.glow(), Rect2(-18, -18, 36, 36), false, Color(color, 0.22))
	_draw_extra()


func _draw_extra() -> void:
	pass


func _draw_warning() -> void:
	var k := 1.0 - _spawn_left / spawn_time
	var size := lerpf(radius * 2.6, radius, k)
	draw_arc(Vector2.ZERO, size, 0.0, TAU, 24, Color(color, 0.3 + k * 0.7), 1.5)
	draw_circle(Vector2.ZERO, radius * k, Color(color, 0.35))

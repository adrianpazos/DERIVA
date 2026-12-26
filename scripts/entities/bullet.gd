class_name Bullet
extends Node2D
## Proyectil del jugador o de los enemigos.

const HOMING_RANGE := 130.0

var world: World
var velocity := Vector2.ZERO
var damage := 1.0
var friendly := false
var radius := 3.0
var life := 4.0
var bounces := 0
var pierce := 0
## Qué tan rápido gira hacia el objetivo; 0 = va recto.
var homing := 0.0
var color := Color("ef7d57")

var _already_hit: Array[int] = []


static func enemy_shot(at: Vector2, shot_velocity: Vector2, shot_radius := 4.0) -> Bullet:
	var bullet := Bullet.new()
	bullet.position = at
	bullet.velocity = shot_velocity
	bullet.radius = shot_radius
	return bullet


func _ready() -> void:
	material = Art.additive()
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if homing > 0.0:
		var target := world.nearest_enemy(position, HOMING_RANGE, _already_hit)
		if target:
			var turn := velocity.angle_to(target.position - position)
			velocity = velocity.rotated(clampf(turn, -homing * delta, homing * delta))
	var from := position
	if not _advance(velocity * delta):
		_break()
		return
	rotation = velocity.angle()
	if friendly:
		_check_enemies(from)
	else:
		_check_player(from)


## Avanza en pasos cortos; devuelve false si se estrelló contra un muro.
func _advance(motion: Vector2) -> bool:
	var steps := maxi(1, ceili(motion.length() / 5.0))
	var step := motion / steps
	for i in steps:
		var prop := world.room.prop_at(position + step)
		if prop:
			prop.take_hit(damage)
			return false
		var hit_x := world.room.is_solid_at(position + Vector2(step.x, 0))
		var hit_y := world.room.is_solid_at(position + Vector2(0, step.y))
		if not hit_x and not hit_y and world.room.is_solid_at(position + step):
			hit_x = true
			hit_y = true
		if hit_x or hit_y:
			if bounces <= 0:
				return false
			bounces -= 1
			life += 0.25
			_already_hit.clear()
			velocity *= Vector2(-1.0 if hit_x else 1.0, -1.0 if hit_y else 1.0)
			world.fx.burst(position, color, 3, 50.0)
			return true
		position += step
	return true


func _check_enemies(from: Vector2) -> void:
	for enemy in world.enemies.duplicate():
		if not enemy.can_be_hit() or _already_hit.has(enemy.get_instance_id()):
			continue
		if not _touches(from, enemy.position, enemy.radius):
			continue
		_already_hit.append(enemy.get_instance_id())
		enemy.take_hit(damage, velocity.normalized())
		world.fx.burst(position, color, 5, 90.0, -velocity)
		pierce -= 1
		if pierce < 0:
			queue_free()
			return


func _check_player(from: Vector2) -> void:
	var player := world.player
	if player.can_be_hit() and _touches(from, player.position, Player.HIT_RADIUS):
		player.take_hit()
		_break()


func _touches(from: Vector2, center: Vector2, other_radius: float) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(center, from, position)
	return closest.distance_to(center) <= radius + other_radius


func _break() -> void:
	world.fx.burst(position, color, 4, 60.0)
	queue_free()


func _draw() -> void:
	var glow := radius * 4.5
	draw_texture_rect(Art.glow(), Rect2(-glow, -glow, glow * 2, glow * 2), false, Color(color, 0.8))
	if friendly:
		var length := clampf(velocity.length() * 0.018, 4.0, 12.0)
		draw_line(Vector2(-length, 0), Vector2(2, 0), color, radius * 1.3)
		draw_line(Vector2(-length * 0.5, 0), Vector2(2, 0), Color.WHITE, radius * 0.6)
	else:
		draw_circle(Vector2.ZERO, radius, color)
		draw_circle(Vector2.ZERO, radius * 0.55, Color.WHITE)

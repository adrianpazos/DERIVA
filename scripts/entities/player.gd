class_name Player
extends Node2D
## El jugador: movimiento, puntería, disparo y esquive.

signal dashed

const HALF := 5.0
const HIT_RADIUS := 4.5
const DASH_SPEED := 430.0
const DASH_TIME := 0.16
const DASH_HIT_RANGE := 16.0
const HURT_INVULNERABLE := 0.9
const LOW_HP := 2.0
const MAX_ENERGY := 40.0
const OVERLOAD_DAMAGE := 22.0

var world: World
var health := Health.new()
## Segundos restantes sin poder recibir daño.
var invulnerable := 0.0
var dash_wait := 0.0
## Fragmentos acumulados; al llenarse se puede usar la sobrecarga.
var energy := 0.0

# Intenciones de este fotograma: vienen del teclado o del bot de pruebas.
var move_input := Vector2.ZERO
var aim_point := Vector2.ZERO
var wants_fire := false
var wants_dash := false
var wants_interact := false
var wants_overload := false
## Si se asigna, sustituye al teclado: func(player: Player) -> void
var bot: Callable

var _velocity := Vector2.ZERO
var _dash_left := 0.0
var _dash_dir := Vector2.RIGHT
var _dash_hits: Array[int] = []
var _fire_wait := 0.0
var _dash_buffer := 0.0
var _kick := 0.0
var _walk := 0.0
var _trail: Array[Dictionary] = []
var _sprite := Sprite2D.new()
var _gun := Node2D.new()


func _ready() -> void:
	add_child(health)
	health.setup(Run.stats.value("max_hp"))
	z_index = 5
	_sprite.texture = Art.sprite(&"player")
	_sprite.offset.y = -4
	add_child(_sprite)
	_gun.position.y = 1
	_gun.draw.connect(func() -> void: draw_gun(_gun, Run.weapon()))
	add_child(_gun)
	var light := PointLight2D.new()
	light.texture = Art.light()
	light.color = Color("c8f0ff")
	light.energy = 0.75
	light.texture_scale = 1.1
	add_child(light)
	Run.weapon_changed.connect(_gun.queue_redraw)
	Run.upgrade_taken.connect(_on_upgrade_taken)


func enter(at: Vector2) -> void:
	position = at
	_velocity = Vector2.ZERO
	_dash_left = 0.0
	_trail.clear()


func can_be_hit() -> bool:
	return invulnerable <= 0.0 and _dash_left <= 0.0 and not health.is_dead()


func dash_ratio() -> float:
	return 1.0 - clampf(dash_wait / Run.stats.value("dash_cooldown"), 0.0, 1.0)


func take_hit() -> void:
	if not can_be_hit():
		return
	invulnerable = HURT_INVULNERABLE
	health.hurt(1.0)
	world.shake(6.0)
	world.fx.burst(position, Color("d6405a"), 18, 130.0)
	Sfx.play(&"hurt")
	if health.is_dead():
		world.fx.explosion(position, Color("73eff7"), 1.8)
		visible = false


func add_energy(amount: float) -> void:
	var was_full := energy >= MAX_ENERGY
	energy = minf(energy + amount, MAX_ENERGY)
	if energy >= MAX_ENERGY and not was_full:
		world.fx.ring(position, Color("ffcd75"), 30.0, 0.5)
		Sfx.play(&"upgrade", -8.0)


## Onda que borra las balas, daña a todos los enemigos y rompe objetos cercanos.
func _overload() -> void:
	energy = 0.0
	invulnerable = maxf(invulnerable, 0.8)
	world.clear_enemy_bullets()
	world.shake(9.0)
	Sfx.play(&"overload")
	for i in 4:
		world.fx.ring(position, Color("ffcd75"), 90.0 + i * 90.0, 0.4 + i * 0.12)
	world.fx.burst(position, Color("ffcd75"), 50, 320.0)
	world.smash_props(position, 70.0)
	for enemy in world.enemies.duplicate():
		if enemy.can_be_hit():
			enemy.take_blast(OVERLOAD_DAMAGE * Run.stats.value("damage"), position.direction_to(enemy.position) * 3.0)


func _on_upgrade_taken(upgrade: UpgradeData) -> void:
	health.set_maximum(Run.stats.value("max_hp"))
	if upgrade.heal > 0:
		health.heal(upgrade.heal)


func _physics_process(delta: float) -> void:
	if health.is_dead() or world.transitioning:
		return
	if bot.is_valid():
		bot.call(self)
	else:
		_read_input()
	invulnerable = maxf(invulnerable - delta, 0.0)
	dash_wait = maxf(dash_wait - delta, 0.0)
	_fire_wait = maxf(_fire_wait - delta, 0.0)
	_dash_buffer = 0.12 if wants_dash else maxf(_dash_buffer - delta, 0.0)

	if wants_overload and energy >= MAX_ENERGY:
		_overload()
	if _dash_left > 0.0:
		_dash(delta)
	else:
		_walk_around(delta)
		if _dash_buffer > 0.0 and dash_wait <= 0.0:
			_start_dash()
		if wants_fire and _fire_wait <= 0.0:
			_shoot()
	if world.room.hazard_at(position):
		take_hit()


func _read_input() -> void:
	move_input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	aim_point = world.get_local_mouse_position()
	wants_fire = Input.is_action_pressed(&"fire")
	wants_dash = Input.is_action_just_pressed(&"dash")
	wants_interact = Input.is_action_just_pressed(&"interact")
	wants_overload = Input.is_action_just_pressed(&"overload")
	if Input.is_action_just_pressed(&"next_weapon"):
		Run.select_weapon(Run.weapon_index + 1)
	elif Input.is_action_just_pressed(&"prev_weapon"):
		Run.select_weapon(Run.weapon_index - 1)
	for i in 3:
		if Input.is_action_just_pressed(StringName("slot_%d" % (i + 1))) and i < Run.weapons.size():
			Run.select_weapon(i)


func _walk_around(delta: float) -> void:
	var target := move_input.limit_length() * Run.stats.value("speed")
	_velocity = _velocity.lerp(target, 1.0 - exp(-18.0 * delta))
	position = world.room.move_box(position, HALF, _velocity * delta)[0]
	if move_input != Vector2.ZERO:
		_walk += delta * 13.0


func _start_dash() -> void:
	_dash_dir = move_input.normalized() if move_input != Vector2.ZERO else position.direction_to(aim_point)
	_dash_left = DASH_TIME
	_dash_buffer = 0.0
	_dash_hits.clear()
	dash_wait = Run.stats.value("dash_cooldown")
	world.fx.burst(position, Color("73eff7"), 10, 80.0, -_dash_dir)
	Sfx.play(&"dash")
	dashed.emit()


func _dash(delta: float) -> void:
	_dash_left -= delta
	_velocity = _dash_dir * DASH_SPEED * 0.4
	var moved := world.room.move_box(position, HALF, _dash_dir * DASH_SPEED * delta)
	position = moved[0]
	if moved[1]:
		world.smash_props(position + _dash_dir * 10.0, 13.0)
	_trail.append({"pos": position, "life": 0.22})
	if _dash_left <= 0.0:
		# Un instante de gracia al salir del esquive.
		invulnerable = maxf(invulnerable, 0.06)
	var damage := Run.stats.value("dash_damage")
	if damage <= 0.0:
		return
	for enemy in world.enemies.duplicate():
		var id: int = enemy.get_instance_id()
		if enemy.can_be_hit() and not _dash_hits.has(id) and enemy.position.distance_to(position) < DASH_HIT_RANGE + enemy.radius:
			_dash_hits.append(id)
			enemy.take_hit(damage, _dash_dir)
			world.fx.ring(enemy.position, Color("b27fff"), 22.0)


func damage_factor() -> float:
	var factor := Run.stats.value("damage")
	if health.current <= LOW_HP:
		factor *= 1.0 + Run.stats.value("low_hp_damage")
	return factor


func _shoot() -> void:
	var weapon := Run.weapon()
	var stats := Run.stats
	_fire_wait = 1.0 / (weapon.fire_rate * stats.value("fire_rate"))
	var aim := position.direction_to(aim_point)
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	var amount := weapon.projectiles + stats.count("projectiles")
	# Los proyectiles extra se abren 7 grados cada uno.
	var spread := deg_to_rad(weapon.spread + 7.0 * stats.count("projectiles"))
	for i in amount:
		var offset := 0.0 if amount == 1 else lerpf(-spread / 2.0, spread / 2.0, float(i) / (amount - 1))
		offset += deg_to_rad(randf_range(-weapon.jitter, weapon.jitter))
		var bullet := Bullet.new()
		bullet.friendly = true
		bullet.position = position + aim * 8.0
		if world.room.is_solid_at(bullet.position):
			bullet.position = position
		bullet.velocity = aim.rotated(offset) * weapon.bullet_speed
		bullet.damage = weapon.damage * damage_factor()
		bullet.life = weapon.bullet_life
		bullet.radius = weapon.bullet_radius
		bullet.color = weapon.color
		bullet.pierce = weapon.pierce + stats.count("pierce")
		bullet.bounces = stats.count("bounces")
		bullet.homing = stats.value("homing")
		world.spawn_bullet(bullet)
	_velocity -= aim * weapon.recoil
	_kick = 1.0
	world.shake(weapon.shake)
	world.fx.burst(position + aim * 12.0, weapon.color, 3, 70.0, aim)
	Sfx.play(weapon.sound, -5.0)


func _process(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, delta * 9.0)
	var aim := position.direction_to(aim_point)
	_gun.rotation = aim.angle()
	_gun.scale.y = -1.0 if aim.x < 0.0 else 1.0
	_gun.position = Vector2(0, 1) - aim * _kick * 3.0
	_gun.show_behind_parent = aim.y < -0.3
	_sprite.position.y = -absf(sin(_walk)) * 1.6
	_sprite.rotation = _velocity.x * 0.0009
	var blink := invulnerable > 0.0 and int(invulnerable * 16.0) % 2 == 0
	_sprite.modulate.a = 0.35 if blink else 1.0
	for ghost in _trail:
		ghost.life -= delta
	_trail = _trail.filter(func(g: Dictionary) -> bool: return g.life > 0.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 5), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var texture := Art.sprite(&"player")
	for ghost in _trail:
		var at: Vector2 = ghost.pos - position - texture.get_size() / 2.0 + Vector2(0, -4)
		draw_texture(texture, at, Color(0.45, 0.94, 0.97, ghost.life * 2.2))
	if health.shield > 0:
		draw_arc(Vector2(0, -3), 13.0, 0.0, TAU, 28, Color(0.45, 0.94, 0.97, 0.8), 1.5)


## Dibuja un arma apuntando a la derecha desde el origen.
static func draw_gun(canvas: CanvasItem, weapon: WeaponData) -> void:
	var dark := Color("1a1c2c")
	var metal := Color("94b0c2")
	match weapon.id:
		&"escopeta":
			canvas.draw_rect(Rect2(2, -3, 13, 6), dark)
			canvas.draw_rect(Rect2(3, -2, 11, 2), metal)
			canvas.draw_rect(Rect2(3, 0, 11, 2), Color("566c86"))
			canvas.draw_rect(Rect2(6, -2, 2, 4), weapon.color)
		&"laser":
			canvas.draw_rect(Rect2(2, -2, 15, 4), dark)
			canvas.draw_rect(Rect2(3, -1, 13, 2), metal)
			canvas.draw_rect(Rect2(4, -4, 5, 2), weapon.color)
			canvas.draw_rect(Rect2(15, -1, 2, 2), weapon.color)
		_:
			canvas.draw_rect(Rect2(2, -2, 10, 5), dark)
			canvas.draw_rect(Rect2(3, -1, 8, 2), metal)
			canvas.draw_rect(Rect2(9, -1, 2, 2), weapon.color)

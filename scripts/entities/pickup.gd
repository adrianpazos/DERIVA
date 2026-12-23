class_name Pickup
extends Node2D
## Objeto en el suelo: célula de energía (vida) o arma en su pedestal.

const HEAL := 2.0
const MAGNET_RANGE := 45.0
const GRAB_RANGE := 13.0
const WEAPON_RANGE := 26.0

var world: World
var data: Dictionary

var _time := randf() * TAU
var _weapon: WeaponData


func _ready() -> void:
	position = data.pos
	material = Art.unshaded()
	for weapon in Run.all_weapons:
		if weapon.id == data.id:
			_weapon = weapon


func in_reach() -> bool:
	return position.distance_to(world.player.position) < WEAPON_RANGE


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := world.player
	if player.health.is_dead():
		return
	if _weapon:
		if in_reach() and player.wants_interact:
			Run.add_weapon(_weapon.id)
			world.fx.explosion(position, _weapon.color, 0.8)
			Sfx.play(&"upgrade")
			world.take_pickup(self)
		return
	if player.health.current >= player.health.maximum:
		return
	var distance := position.distance_to(player.position)
	if distance < MAGNET_RANGE:
		position = position.move_toward(player.position, 110.0 * delta)
		data.pos = position
	if distance < GRAB_RANGE:
		player.health.heal(HEAL)
		world.fx.burst(position, Color("5bd97e"), 14, 80.0)
		Sfx.play(&"pickup")
		world.take_pickup(self)


func _draw() -> void:
	var bob := sin(_time * 3.0) * 2.0
	if _weapon:
		_draw_weapon(bob)
		return
	var green := Color("5bd97e")
	draw_texture_rect(Art.glow(), Rect2(-16, -16 + bob, 32, 32), false, Color(green, 0.5))
	draw_rect(Rect2(-5, -5 + bob, 10, 10), Color("1a1c2c"))
	draw_rect(Rect2(-4, -4 + bob, 8, 8), green)
	draw_rect(Rect2(-1, -3 + bob, 2, 6), Color.WHITE)
	draw_rect(Rect2(-3, -1 + bob, 6, 2), Color.WHITE)


func _draw_weapon(bob: float) -> void:
	draw_rect(Rect2(-12, 6, 24, 8), Color("333c57"))
	draw_rect(Rect2(-12, 6, 24, 2), Color("94b0c2"))
	draw_texture_rect(Art.glow(), Rect2(-24, -28 + bob, 48, 48), false, Color(_weapon.color, 0.55))
	draw_set_transform(Vector2(-9, -4 + bob), 0.0, Vector2(1.6, 1.6))
	Player.draw_gun(self, _weapon)
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-60, -24), _weapon.title, HORIZONTAL_ALIGNMENT_CENTER, 120, 9, _weapon.color)
	if in_reach():
		draw_string(font, Vector2(-90, 28), _weapon.description, HORIZONTAL_ALIGNMENT_CENTER, 180, 8, Color("c0cbdc"))
		draw_string(font, Vector2(-60, 40), "[E] Tomar", HORIZONTAL_ALIGNMENT_CENTER, 120, 9, Color.WHITE)

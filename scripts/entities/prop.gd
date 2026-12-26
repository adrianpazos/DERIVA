class_name Prop
extends Node2D
## Objeto que ocupa una celda y se puede romper: caja o barril explosivo.

const CRATE := &"crate"
const BARREL := &"barrel"

const CRATE_HEALTH := 6.0
const BARREL_HEALTH := 3.0
const HEART_CHANCE := 0.08
const FUSE := 0.4
const BLAST_RADIUS := 50.0
const BLAST_DAMAGE := 16.0

var world: World
## Datos guardados en la sala: { "kind": StringName, "cell": Vector2i }
var data: Dictionary

var _health := CRATE_HEALTH
var _fuse := -1.0
var _flash := 0.0


func _ready() -> void:
	position = Room.cell_center(data.cell)
	if data.kind == BARREL:
		_health = BARREL_HEALTH


func take_hit(damage: float) -> void:
	if _health <= 0.0:
		return
	_health -= damage
	_flash = 0.08
	if _health > 0.0:
		Sfx.play(&"hit", -12.0)
	elif data.kind == BARREL:
		_fuse = FUSE
		Sfx.play(&"charge", -10.0)
	else:
		_break()


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if _fuse > 0.0:
		_fuse -= delta
		if _fuse <= 0.0:
			_break()
			world.explode(position, BLAST_RADIUS, BLAST_DAMAGE, true)
	queue_redraw()


func _break() -> void:
	world.remove_prop(self)
	if data.kind == BARREL:
		return
	world.fx.burst(position, Color("c28d5b"), 14, 100.0)
	Sfx.play(&"crate", -4.0)
	world.drop_shards(position, 2)
	if randf() < HEART_CHANCE:
		world.drop_heart(position)


func _draw() -> void:
	draw_rect(Rect2(-7, 5, 15, 4), Color(0, 0, 0, 0.35))
	if data.kind == BARREL:
		_draw_barrel()
	else:
		_draw_crate()
	if _flash > 0.0:
		draw_rect(Rect2(-7, -9, 14, 16), Color(1, 1, 1, 0.7))


func _draw_crate() -> void:
	draw_rect(Rect2(-8, -10, 16, 17), Color("1a1c2c"))
	draw_rect(Rect2(-7, -9, 14, 6), Color("b98a5e"))
	draw_rect(Rect2(-7, -3, 14, 9), Color("8a6244"))
	draw_rect(Rect2(-7, -3, 14, 1), Color("d9ad7c"))
	draw_rect(Rect2(-2, -9, 4, 15), Color("5f4433"))
	draw_rect(Rect2(-1, 0, 2, 3), Color("ffcd75"))


func _draw_barrel() -> void:
	var hot := _fuse > 0.0 and int(_fuse * 24.0) % 2 == 0
	draw_rect(Rect2(-6, -11, 12, 18), Color("1a1c2c"))
	draw_rect(Rect2(-5, -10, 10, 16), Color.WHITE if hot else Color("d6405a"))
	draw_rect(Rect2(-5, -10, 10, 3), Color("ff8b9c"))
	draw_rect(Rect2(-5, -3, 10, 5), Color("ffcd75"))
	draw_rect(Rect2(-1, -2, 2, 3), Color("1a1c2c"))
	if _fuse > 0.0:
		draw_arc(Vector2.ZERO, BLAST_RADIUS, 0.0, TAU, 40, Color(1, 0.4, 0.3, 0.6), 1.0)

class_name World
extends Node2D
## Contiene la sala actual y todo lo que ocurre dentro de ella.

signal room_entered(info: RoomInfo)
signal room_cleared(info: RoomInfo)
signal door_reached(dir: Vector2i)
signal boss_appeared(boss: Enemy)
signal boss_defeated
signal player_died

## La franja superior de la pantalla es para la interfaz.
const VIEW := Rect2(0, 40, 640, 320)
## Costo de cada enemigo, distancia desde la que aparece y máximo por oleada.
const ENEMIES := {
	&"drone": {"cost": 1, "from": 1, "max": 99},
	&"turret": {"cost": 2, "from": 1, "max": 3},
	&"splitter": {"cost": 2, "from": 1, "max": 3},
	&"charger": {"cost": 3, "from": 2, "max": 3},
	&"sniper": {"cost": 3, "from": 2, "max": 2},
	&"shield": {"cost": 3, "from": 3, "max": 2},
}
## Puntos para gastar en enemigos por oleada, según el tamaño de la sala.
const BUDGET := {RoomInfo.Size.SMALL: 4, RoomInfo.Size.MEDIUM: 6, RoomInfo.Size.LARGE: 9}
## La siguiente oleada llega cuando quedan estos enemigos o menos.
const NEXT_WAVE_AT := 1
const HEART_DROP := 0.06
const HEART_ON_CLEAR := 0.65

var map: Dictionary[Vector2i, RoomInfo] = {}
var room: Room
var player: Player
var enemies: Array[Enemy] = []
var fx := Fx.new()
## Se activa durante el fundido entre salas.
var transitioning := false

var _entities := Node2D.new()
var _bullets := Node2D.new()
var _rng := RandomNumberGenerator.new()
var _waves: Array[Array] = []
var _shake := 0.0
var _origin := VIEW.position


func _ready() -> void:
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.5, 0.52, 0.66)
	add_child(ambient)
	add_child(_entities)
	add_child(_bullets)
	add_child(fx)


func start(seed_value: int) -> void:
	map = MapGenerator.generate(seed_value)
	_fill_treasure()
	player = Player.new()
	player.world = self
	_entities.add_child(player)
	player.health.died.connect(_on_player_died)
	enter_room(Vector2i.ZERO, Vector2i.ZERO)


func enter_room(cell: Vector2i, moved: Vector2i) -> void:
	for node in _entities.get_children():
		if node != player:
			node.queue_free()
	for bullet in _bullets.get_children():
		bullet.queue_free()
	enemies.clear()
	_waves.clear()
	fx.clear()
	if room:
		room.queue_free()

	var info := map[cell]
	info.visited = true
	_rng.seed = hash([Run.seed_value, cell])
	room = Room.new()
	room.setup(info)
	add_child(room)
	move_child(room, 0)
	_fit_camera()
	player.enter(room.entry_point(-moved) if moved != Vector2i.ZERO else room.size / 2.0)
	for data in info.pickups:
		_add_pickup_node(data)
	if not info.furnished:
		room.furnish(_rng)
	for data in info.props:
		var prop := Prop.new()
		prop.data = data
		prop.world = self
		_entities.add_child(prop)
		room.set_prop(data.cell, prop)

	if not info.cleared:
		if info.type == RoomInfo.Type.TREASURE:
			info.cleared = true
		else:
			_begin_combat(info)
	room_entered.emit(info)


## Acerca la cámara para que la sala llene la pantalla.
func _fit_camera() -> void:
	var zoom := minf(VIEW.size.x / room.size.x, VIEW.size.y / room.size.y)
	scale = Vector2(zoom, zoom)
	_origin = VIEW.get_center() - room.size * zoom / 2.0
	position = _origin


func _begin_combat(info: RoomInfo) -> void:
	room.locked = true
	Sfx.play(&"door")
	player.health.shield = Run.stats.count("shield_per_room")
	player.health.changed.emit()
	if info.type == RoomInfo.Type.BOSS:
		var boss := CoreBoss.new()
		spawn_enemy(boss, Vector2(room.size.x / 2.0, 110))
		boss_appeared.emit(boss)
		return
	if info.type == RoomInfo.Type.MINIBOSS:
		var foreman := Foreman.new()
		spawn_enemy(foreman, room.size / 2.0)
		boss_appeared.emit(foreman)
		return
	_waves = plan_waves(info, _rng)
	_spawn_wave(_waves.pop_front())


## Oleadas de una sala según su tamaño y su distancia al inicio.
static func plan_waves(info: RoomInfo, rng: RandomNumberGenerator) -> Array[Array]:
	var distance := info.distance
	# Cada sala combina drones con dos tipos más: así no se sienten iguales.
	var roster: Array[StringName] = []
	for id: StringName in ENEMIES:
		if id != &"drone" and distance >= ENEMIES[id].from:
			roster.append(id)
	while roster.size() > 2:
		roster.remove_at(rng.randi_range(0, roster.size() - 1))
	var waves: Array[Array] = []
	for i in (2 if distance <= 1 else 3):
		var budget := mini(BUDGET[info.size] + (distance + 1) / 2 + i, BUDGET[info.size] + 5)
		var wave: Array[StringName] = []
		while budget > 0:
			var options: Array[StringName] = [&"drone"]
			for id in roster:
				if ENEMIES[id].cost <= budget and wave.count(id) < ENEMIES[id].max:
					options.append(id)
			var pick := options[rng.randi_range(0, options.size() - 1)]
			budget -= ENEMIES[pick].cost
			wave.append(pick)
		waves.append(wave)
	return waves


func _spawn_wave(wave: Array) -> void:
	for id: StringName in wave:
		var enemy: Enemy
		match id:
			&"turret": enemy = Turret.new()
			&"charger": enemy = Charger.new()
			&"splitter": enemy = Splitter.new()
			&"sniper": enemy = Sniper.new()
			&"shield": enemy = ShieldBearer.new()
			_: enemy = Drone.new()
		spawn_enemy(enemy, room.random_floor(_rng, player.position, 130.0))


func spawn_enemy(enemy: Enemy, at: Vector2) -> void:
	enemy.world = self
	enemy.position = at
	enemies.append(enemy)
	_entities.add_child(enemy)


func spawn_bullet(bullet: Bullet) -> void:
	bullet.world = self
	_bullets.add_child(bullet)


func clear_enemy_bullets() -> void:
	for bullet: Bullet in _bullets.get_children():
		if not bullet.friendly:
			fx.burst(bullet.position, bullet.color, 3, 40.0)
			bullet.queue_free()


func remove_enemy(enemy: Enemy) -> void:
	enemies.erase(enemy)
	Run.kills += 1
	if enemy is CoreBoss:
		_on_boss_defeated()
		return
	drop_shards(enemy.position, enemy.shards)
	if enemy is Foreman:
		drop_heart(enemy.position)
		clear_enemy_bullets()
		for other in enemies.duplicate():
			other.health.hurt(9999)
	if randf() < HEART_DROP:
		drop_heart(enemy.position)
	if not room.locked or room.info.type == RoomInfo.Type.BOSS:
		return
	if not _waves.is_empty() and enemies.size() <= NEXT_WAVE_AT:
		_spawn_wave(_waves.pop_front())
	elif enemies.is_empty():
		_clear_room()


func _clear_room() -> void:
	room.info.cleared = true
	room.locked = false
	clear_enemy_bullets()
	Sfx.play(&"door")
	if _rng.randf() < HEART_ON_CLEAR:
		drop_heart(room.random_floor(_rng, player.position, 40.0))
	room_cleared.emit(room.info)


func _on_boss_defeated() -> void:
	room.info.cleared = true
	clear_enemy_bullets()
	for enemy in enemies.duplicate():
		enemy.health.hurt(9999)
	player.invulnerable = 99.0
	boss_defeated.emit()


func _on_player_died() -> void:
	player_died.emit()


# --- Objetos ---

func _fill_treasure() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tesoro-%d" % Run.seed_value)
	for info: RoomInfo in map.values():
		if info.type != RoomInfo.Type.TREASURE:
			continue
		var center := Vector2(RoomTemplates.grid(info) * Room.TILE) / 2.0
		var x := -48.0
		for weapon in Run.all_weapons.slice(1):
			info.pickups.append({"kind": &"weapon", "id": weapon.id, "pos": center + Vector2(x, 0)})
			x += 96.0
		info.pickups.append({"kind": &"heart", "id": &"", "pos": center + Vector2(0, 50)})


func drop_heart(at: Vector2) -> void:
	var data := {"kind": &"heart", "id": &"", "pos": at}
	room.info.pickups.append(data)
	_add_pickup_node(data)


func _add_pickup_node(data: Dictionary) -> void:
	var pickup := Pickup.new()
	pickup.data = data
	pickup.world = self
	_entities.add_child(pickup)


## Al elegir un arma del depósito, las demás se retiran.
func take_pickup(pickup: Pickup) -> void:
	room.info.pickups.erase(pickup.data)
	pickup.queue_free()
	if pickup.data.kind != &"weapon":
		return
	for node in _entities.get_children():
		if node is Pickup and node != pickup and node.data.kind == &"weapon":
			room.info.pickups.erase(node.data)
			fx.burst(node.position, Color("566c86"), 12)
			node.queue_free()


# --- Cajas, barriles y explosiones ---

func drop_shards(at: Vector2, amount: int) -> void:
	for i in amount:
		var shard := Shard.new()
		shard.world = self
		shard.position = at
		shard.velocity = Vector2.from_angle(randf() * TAU) * randf_range(50.0, 130.0)
		_entities.add_child.call_deferred(shard)


func remove_prop(prop: Prop) -> void:
	room.info.props.erase(prop.data)
	room.set_prop(prop.data.cell, null)
	prop.queue_free()


## Rompe lo que haya cerca. Devuelve true si golpeó algo.
func smash_props(at: Vector2, reach: float) -> bool:
	var hit := false
	for prop: Prop in room.blocked.values():
		if prop.position.distance_to(at) < reach:
			prop.take_hit(99.0)
			hit = true
	return hit


func explode(at: Vector2, radius: float, damage: float, hurts_player: bool) -> void:
	fx.explosion(at, Color("ffa05a"), radius / 26.0)
	shake(5.0)
	Sfx.play(&"explode")
	for enemy in enemies.duplicate():
		if enemy.can_be_hit() and enemy.position.distance_to(at) < radius + enemy.radius:
			enemy.take_blast(damage, at.direction_to(enemy.position))
	smash_props(at, radius)
	if hurts_player and player.position.distance_to(at) < radius:
		player.take_hit()


# --- Consultas y efectos ---

func nearest_enemy(from: Vector2, max_distance: float, skip: Array = []) -> Enemy:
	var best: Enemy = null
	var best_distance := max_distance
	for enemy in enemies:
		if not enemy.can_be_hit() or skip.has(enemy.get_instance_id()):
			continue
		var distance := enemy.position.distance_to(from)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func shake(amount: float) -> void:
	_shake = minf(maxf(_shake, amount), 9.0)


func _physics_process(_delta: float) -> void:
	if transitioning or not is_instance_valid(player) or player.health.is_dead():
		return
	room.update_flow(player.position)
	var dir := room.door_at(player.position)
	if dir != Vector2i.ZERO:
		door_reached.emit(dir)


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 22.0)
	position = _origin + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.6

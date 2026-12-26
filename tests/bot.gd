class_name Bot
extends RefCounted
## Juega solo: esquiva, dispara, recoge objetos y recorre el mapa.

var strafe := 1.0
var _switch := 0.0


func play(player: Player) -> void:
	var world := player.world
	player.wants_fire = false
	player.wants_dash = false
	player.wants_interact = false
	player.wants_overload = false
	if world.enemies.is_empty():
		player.move_input = _explore(player)
		player.aim_point = player.position + player.move_input * 50.0
	else:
		_fight(player)


func _fight(player: Player) -> void:
	var world := player.world
	_switch -= 1.0 / 60.0
	if _switch <= 0.0:
		_switch = randf_range(0.7, 1.8)
		strafe = -strafe
	var move := Vector2.ZERO
	var target: Enemy = null
	var best := INF
	for enemy in world.enemies:
		var distance := enemy.position.distance_to(player.position)
		if distance < 75.0 + enemy.radius and world.room.has_sight(player.position, enemy.position):
			move += enemy.position.direction_to(player.position) * 1.6
		var score := distance + (0.0 if world.room.has_sight(player.position, enemy.position) else 400.0)
		if not enemy.is_spawning() and score < best:
			best = score
			target = enemy
	if target:
		var to_target := player.position.direction_to(target.position)
		player.aim_point = target.position
		player.wants_fire = best < 400.0
		move += to_target.orthogonal() * strafe * 0.7
		if best >= 400.0:
			move += _path(world.room, player.position, target.position) * 1.5
		elif best > 170.0:
			move += to_target * 0.6
	for bullet: Bullet in world._bullets.get_children():
		if bullet.friendly:
			continue
		var gap := player.position - bullet.position
		var ahead := gap.dot(bullet.velocity.normalized())
		var side := gap - bullet.velocity.normalized() * ahead
		if ahead > -5.0 and ahead < 70.0 and side.length() < 16.0:
			move += (side.normalized() if side.length() > 0.5 else bullet.velocity.orthogonal().normalized()) * 2.2
			if ahead < 22.0:
				player.wants_dash = true
	# Se aleja de los barriles a punto de estallar.
	for prop: Prop in world.room.blocked.values():
		if prop._fuse > 0.0 and prop.position.distance_to(player.position) < Prop.BLAST_RADIUS + 15.0:
			move += prop.position.direction_to(player.position) * 3.0
	player.wants_overload = world.enemies.size() >= 4 or world.enemies.any(func(e: Enemy) -> bool: return e.title != "")
	move += (world.room.size / 2.0 - player.position) / world.room.size * 1.6
	var probe := player.position + move.normalized() * 14.0
	if world.room.hazard_at(probe):
		move = -move
	player.move_input = move.normalized()


func _explore(player: Player) -> Vector2:
	var world := player.world
	var room := world.room
	for data in room.info.pickups:
		var needed: bool = data.kind == &"weapon" or player.health.current < player.health.maximum
		if needed:
			player.wants_interact = data.kind == &"weapon"
			return _path(room, player.position, data.pos)
	var dir := _next_door(world)
	if dir == Vector2i.ZERO:
		return Vector2.ZERO
	var exit := world.room.size / 2.0 + Vector2(dir) * (world.room.size / 2.0 - Vector2(6, 6))
	return _path(room, player.position, exit)


## Primera puerta hacia la sala sin visitar más cercana; el jefe, al final.
func _next_door(world: World) -> Vector2i:
	var start := world.room.info.cell
	for allow_boss: bool in [false, true]:
		var first := {start: Vector2i.ZERO}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_front()
			var info := world.map[cell]
			if not info.visited and (allow_boss or info.type != RoomInfo.Type.BOSS):
				return first[cell]
			for dir in info.doors:
				if not first.has(cell + dir):
					first[cell + dir] = dir if cell == start else first[cell]
					queue.append(cell + dir)
	return Vector2i.ZERO


static func _path(room: Room, from: Vector2, to: Vector2) -> Vector2:
	var start := Room.cell_at(from)
	var goal := Room.cell_at(to)
	if start == goal:
		return from.direction_to(to)
	var distance := {goal: 0}
	var queue: Array[Vector2i] = [goal]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for dir in MapGenerator.DIRS:
			var next := cell + dir
			if not distance.has(next) and not room.is_solid(next):
				distance[next] = distance[cell] + 1
				if next == start:
					return from.direction_to(Room.cell_center(cell))
				queue.append(next)
	return Vector2.ZERO

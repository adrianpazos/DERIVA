class_name Hud
extends Control
## Interfaz durante la partida: energía, esquive, armas, minimapa y jefe.

const INK := Color("c0cbdc")
const DIM := Color("5a6988")

var world: World
var boss: Enemy

var _banner := ""
var _banner_left := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func banner(text: String, seconds := 2.0) -> void:
	_banner = text
	_banner_left = seconds


func _process(delta: float) -> void:
	_banner_left = maxf(_banner_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if world == null or world.player == null:
		return
	draw_rect(Rect2(0, 0, 640, 40), Color("0b0e1c"))
	draw_rect(Rect2(0, 39, 640, 1), Color("262b44"))
	_draw_health(world.player)
	_draw_weapons()
	_draw_upgrades()
	_draw_text(Vector2(484, 25), Run.format_time(Run.time), INK, 11, HORIZONTAL_ALIGNMENT_RIGHT, 50)
	_draw_minimap()
	if Input.is_action_pressed(&"map"):
		_draw_big_map()
	if is_instance_valid(boss) and not boss.health.is_dead():
		_draw_boss_bar()
	if _banner_left > 0.0:
		var alpha := clampf(_banner_left * 2.0, 0.0, 1.0)
		draw_rect(Rect2(0, 92, 640, 26), Color(0.03, 0.04, 0.08, 0.7 * alpha))
		_draw_text(Vector2(0, 110), _banner, Color(1, 1, 1, alpha), 13, HORIZONTAL_ALIGNMENT_CENTER, 640)


func _draw_health(player: Player) -> void:
	var health := player.health
	var critical := health.current <= Player.LOW_HP
	# Con mucha vida las celdas se estrechan para no tapar las armas.
	var pitch := minf(11.0, 126.0 / (health.maximum + health.shield))
	var cell := Vector2(pitch - 2.0, 12)
	var x := 10.0
	for i in int(health.maximum):
		var filled := i < int(health.current)
		draw_rect(Rect2(Vector2(x, 8), cell), Color("262b44"))
		if filled:
			var color := Color("5bd97e")
			if critical:
				color = Color("ff6b81").lerp(Color("8a2f45"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
			draw_rect(Rect2(Vector2(x + 1, 9), cell - Vector2(2, 2)), color)
			draw_rect(Rect2(x + 1, 9, cell.x - 2, 2), Color(1, 1, 1, 0.45))
		x += pitch
	for i in health.shield:
		draw_rect(Rect2(Vector2(x, 8), cell), Color("73eff7"))
		draw_rect(Rect2(Vector2(x + 2, 10), cell - Vector2(4, 4)), Color("0b0e1c"))
		x += pitch
	# Energía para la sobrecarga.
	var full := player.energy >= Player.MAX_ENERGY
	draw_rect(Rect2(10, 32, 64, 4), Color("262b44"))
	var gold := Color("ffcd75")
	if full and int(Time.get_ticks_msec() / 150) % 2 == 0:
		gold = Color.WHITE
	draw_rect(Rect2(10, 32, 64 * player.energy / Player.MAX_ENERGY, 4), gold)
	if full:
		_draw_text(Vector2(78, 36), "[F] Sobrecarga", gold, 8)
	# Barra de recarga del esquive.
	var ready := player.dash_ratio()
	draw_rect(Rect2(10, 25, 64, 5), Color("262b44"))
	draw_rect(Rect2(10, 25, 64 * ready, 5), Color("73eff7") if ready >= 1.0 else Color("3b5dc9"))


func _draw_weapons() -> void:
	var x := 142.0
	for i in Run.weapons.size():
		var weapon := Run.weapons[i]
		var active := i == Run.weapon_index
		draw_rect(Rect2(x, 7, 42, 26), Color("262b44") if active else Color("131729"))
		if active:
			draw_rect(Rect2(x, 31, 42, 2), weapon.color)
		draw_set_transform(Vector2(x + 8, 21), 0.0, Vector2(1.6, 1.6))
		Player.draw_gun(self, weapon)
		draw_set_transform(Vector2.ZERO)
		_draw_text(Vector2(x + 3, 15), str(i + 1), INK if active else DIM, 7)
		x += 46.0


func _draw_upgrades() -> void:
	var seen: Array[UpgradeData] = []
	for upgrade in Run.upgrades:
		if seen.has(upgrade):
			continue
		var at := Vector2(296 + seen.size() * 24, 12)
		seen.append(upgrade)
		Art.draw_icon(self, upgrade.icon, at, 2.0, upgrade.color)
		var amount := Run.times_taken(upgrade)
		if amount > 1:
			_draw_text(at + Vector2(12, 21), "x%d" % amount, Color.WHITE, 7)


## Minimapa centrado en la sala actual, recortado a su recuadro.
func _draw_minimap() -> void:
	var view := Rect2(545, 3, 90, 34)
	draw_rect(view, Color("131729"))
	var current := world.room.info.cell
	_draw_map(view.get_center() - Vector2(current) * Vector2(11, 7), Vector2(11, 7), Vector2(8, 4), view.grow(-1))


## Mapa grande, mientras se mantiene Tab.
func _draw_big_map() -> void:
	draw_rect(Rect2(0, 40, 640, 320), Color(0.03, 0.04, 0.08, 0.85))
	var bounds := Rect2(Vector2.ZERO, Vector2.ZERO)
	for info: RoomInfo in world.map.values():
		if _is_known(info):
			bounds = bounds.expand(info.cell)
	var step := Vector2(44, 28)
	_draw_map(Vector2(320, 200) - bounds.get_center() * step, step, Vector2(34, 18), Rect2(0, 40, 640, 320))
	_draw_text(Vector2(0, 350), "Rojo: el Núcleo   ·   Naranja: el Capataz   ·   Amarillo: depósito de armas   ·   Oscuro: sin explorar", DIM.lightened(0.3), 9, HORIZONTAL_ALIGNMENT_CENTER, 640)


func _draw_map(origin: Vector2, step: Vector2, size: Vector2, clip: Rect2) -> void:
	for info: RoomInfo in world.map.values():
		if not _is_known(info):
			continue
		var at := origin + Vector2(info.cell) * step
		if not clip.encloses(Rect2(at - size / 2.0, size)):
			continue
		if info.visited:
			for dir in info.doors:
				draw_line(at, at + Vector2(dir) * (step - size / 2.0), Color("5a6988"), size.y * 0.3)
	for info: RoomInfo in world.map.values():
		var at := origin + Vector2(info.cell) * step
		if not _is_known(info) or not clip.encloses(Rect2(at - size / 2.0, size)):
			continue
		var color := Color("8b9bb4")
		if info.type == RoomInfo.Type.BOSS:
			color = Color("d6405a")
		elif info.type == RoomInfo.Type.MINIBOSS:
			color = Color("ff8a4a")
		elif info.type == RoomInfo.Type.TREASURE:
			color = Color("ffcd75")
		if not info.visited:
			color = color.darkened(0.5)
		draw_rect(Rect2(at - size / 2.0, size), color)
		if info == world.room.info:
			draw_rect(Rect2(at - size / 2.0, size).grow(1), Color.WHITE, false, 1.0)


## Se conocen las salas visitadas y las que están tras una de sus puertas.
func _is_known(info: RoomInfo) -> bool:
	if info.visited:
		return true
	for dir in info.doors:
		if world.map[info.cell + dir].visited:
			return true
	return false


func _draw_boss_bar() -> void:
	var rect := Rect2(170, 341, 300, 7)
	draw_rect(rect.grow(2), Color("0b0e1c"))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * boss.health.ratio(), rect.size.y)), Color("ff4d6d"))
	draw_rect(Rect2(rect.get_center().x, rect.position.y, 1, rect.size.y), Color("0b0e1c"))
	_draw_text(Vector2(170, 336), boss.title, Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, 300)


func _draw_text(at: Vector2, text: String, color: Color, font_size := 9, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(ThemeDB.fallback_font, at, text, align, width, font_size, color)

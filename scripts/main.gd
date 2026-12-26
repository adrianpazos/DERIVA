class_name Main
extends Node
## Dirige el juego: menús, partida, recompensas, pausa y final.

enum State { MENU, PLAYING, REWARD, PAUSED, ENDING, OVER }

const FADE := 0.14

var state := State.MENU
var world: World
var offer: Array[UpgradeData] = []
## Función opcional que juega sola; la usan las pruebas.
var bot: Callable

var _hud := Hud.new()
var _screens := Control.new()
var _fade := ColorRect.new()
var _seed_field: LineEdit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_hud)
	_hud.visible = false
	_fade.color = Color("05070d")
	_fade.modulate.a = 0.0
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_screens.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_screens)
	show_menu()


func _process(delta: float) -> void:
	if state == State.PLAYING:
		Run.time += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif event.is_action_pressed(&"pause"):
		if state == State.PLAYING:
			pause()
		elif state == State.PAUSED:
			resume()
	elif state == State.REWARD:
		for i in offer.size():
			if event.is_action_pressed(StringName("slot_%d" % (i + 1))):
				choose_upgrade(i)
				return


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not bot.is_valid():
		pause()


# --- Menú ---

func show_menu() -> void:
	state = State.MENU
	_end_world()
	_clear_screens()
	Sfx.music(&"music_station")
	_screens.add_child(Starfield.new())
	var parts := UiKit.screen(0.0)
	var box: VBoxContainer = parts[1]
	_screens.add_child(parts[0])
	box.add_child(UiKit.label("D E R I V A", 44, Color.WHITE))
	box.add_child(UiKit.label("Las máquinas despertaron. Apaga el Núcleo.", 11, UiKit.ACCENT))
	box.add_child(_spacer(8))
	box.add_child(_centered(UiKit.button("Jugar", func() -> void: start_run(Run.parse_seed(_seed_field.text)))))
	_seed_field = LineEdit.new()
	_seed_field.placeholder_text = "Semilla (opcional)"
	_seed_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seed_field.custom_minimum_size.x = 170
	_seed_field.max_length = 20
	_seed_field.text_submitted.connect(func(text: String) -> void: start_run(Run.parse_seed(text)))
	box.add_child(_centered(_seed_field))
	if not OS.has_feature("web"):
		box.add_child(_centered(UiKit.button("Salir", func() -> void: get_tree().quit())))
	box.add_child(_spacer(2))
	UiKit.add_volume_rows(box)
	if Run.wins > 0:
		box.add_child(UiKit.label("Victorias: %d   ·   Mejor tiempo: %s" % [Run.wins, Run.format_time(Run.best_time)], 10, Color("ffcd75")))
	var version := UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version")), 9, Color("5a6988"))
	version.position = Vector2(8, 342)
	parts[0].add_child(version)
	box.add_child(UiKit.label("WASD moverse  ·  Ratón apuntar y disparar  ·  Espacio esquivar  ·  F sobrecarga\nE tomar  ·  Q o rueda cambiar arma  ·  Tab mapa  ·  Esc pausa  ·  F11 pantalla completa", 9, Color("8b9bb4")))


# --- Partida ---

func start_run(seed_value: int) -> void:
	_end_world()
	_clear_screens()
	Run.start(seed_value)
	world = World.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.room_entered.connect(_on_room_entered)
	world.room_cleared.connect(_on_room_cleared)
	world.door_reached.connect(_on_door_reached)
	world.boss_appeared.connect(_on_boss_appeared)
	world.boss_defeated.connect(_on_boss_defeated)
	world.player_died.connect(_on_player_died)
	add_child(world)
	move_child(world, 0)
	state = State.PLAYING
	world.start(seed_value)
	world.player.bot = bot
	_hud.world = world
	_hud.boss = null
	_hud.visible = true
	_hud.banner("Encuentra el Núcleo y destrúyelo", 3.0)
	_set_crosshair(true)
	Sfx.music(&"music_station")


func _end_world() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	_hud.visible = false
	_hud.world = null
	_fade.modulate.a = 0.0
	_set_crosshair(false)
	if world:
		world.queue_free()
		world = null


func _on_door_reached(dir: Vector2i) -> void:
	if state != State.PLAYING:
		return
	world.transitioning = true
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE)
	tween.tween_callback(func() -> void:
		if world:
			world.enter_room(world.room.info.cell + dir, dir))
	tween.tween_property(_fade, "modulate:a", 0.0, FADE)
	tween.tween_callback(func() -> void:
		if world:
			world.transitioning = false)


func _on_room_entered(info: RoomInfo) -> void:
	if info.type == RoomInfo.Type.TREASURE and not info.pickups.is_empty():
		_hud.banner("Depósito: elige un arma", 2.0)


func _on_boss_appeared(boss: Enemy) -> void:
	_hud.boss = boss
	_hud.banner(boss.title, 2.2)
	Sfx.music(&"music_boss")


func _on_room_cleared(info: RoomInfo) -> void:
	if info.type == RoomInfo.Type.MINIBOSS:
		Sfx.music(&"music_station")
	var played := world
	await get_tree().create_timer(0.7, false).timeout
	if state != State.PLAYING or world != played or world.player.health.is_dead():
		return
	offer = Run.offer_upgrades(3)
	if not offer.is_empty():
		_show_reward()


func _show_reward() -> void:
	state = State.REWARD
	get_tree().paused = true
	_set_crosshair(false)
	Sfx.play(&"upgrade")
	var parts := UiKit.screen(0.78)
	var box: VBoxContainer = parts[1]
	box.add_theme_constant_override("separation", 16)
	box.add_child(UiKit.label("Sala asegurada: elige una mejora", 16, Color.WHITE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i in offer.size():
		var card := UpgradeCard.new(offer[i], i + 1)
		card.pressed.connect(choose_upgrade.bind(i))
		row.add_child(card)
	_screens.add_child(parts[0])


func choose_upgrade(index: int) -> void:
	if state != State.REWARD:
		return
	Run.take_upgrade(offer[index])
	Sfx.play(&"pickup")
	world.fx.ring(world.player.position, offer[index].color, 40.0, 0.5)
	_clear_screens()
	_back_to_game()


# --- Pausa ---

func pause() -> void:
	state = State.PAUSED
	get_tree().paused = true
	_set_crosshair(false)
	var parts := UiKit.screen(0.78)
	var box: VBoxContainer = parts[1]
	box.add_child(UiKit.label("Pausa", 24, Color.WHITE))
	box.add_child(UiKit.label("Semilla: %d" % Run.seed_value, 10, Color("8b9bb4")))
	box.add_child(_centered(UiKit.button("Continuar", resume)))
	box.add_child(_centered(UiKit.button("Reiniciar esta semilla", func() -> void: start_run(Run.seed_value))))
	box.add_child(_centered(UiKit.button("Volver al menú", show_menu)))
	UiKit.add_volume_rows(box)
	_screens.add_child(parts[0])


func resume() -> void:
	_clear_screens()
	_back_to_game()


func _back_to_game() -> void:
	state = State.PLAYING
	get_tree().paused = false
	_set_crosshair(true)


# --- Final ---

func _on_boss_defeated() -> void:
	state = State.ENDING
	Sfx.music(&"")
	Sfx.play(&"boss_death")
	Engine.time_scale = 0.35
	world.shake(9.0)
	_finish(true, 2.4)


func _on_player_died() -> void:
	state = State.ENDING
	Sfx.music(&"")
	Sfx.play(&"lose")
	Engine.time_scale = 0.4
	_finish(false, 1.4)


func _finish(won: bool, wait: float) -> void:
	var played := world
	await get_tree().create_timer(wait, true, false, true).timeout
	if world != played or state != State.ENDING:
		return
	Engine.time_scale = 1.0
	get_tree().paused = true
	state = State.OVER
	_set_crosshair(false)
	var record := won and Run.register_win()
	if won:
		Sfx.play(&"win")
	var parts := UiKit.screen(0.86)
	var box: VBoxContainer = parts[1]
	if won:
		box.add_child(UiKit.label("Núcleo destruido", 28, Color("5bd97e")))
		box.add_child(UiKit.label("La estación vuelve a estar en silencio.", 11))
	else:
		box.add_child(UiKit.label("Señal perdida", 28, Color("ff6b81")))
		box.add_child(UiKit.label("La estación sigue a la deriva.", 11))
	if record:
		box.add_child(UiKit.label("¡Nuevo mejor tiempo!", 12, Color("ffcd75")))
	box.add_child(UiKit.label("Tiempo %s   ·   Máquinas destruidas %d   ·   Mejoras %d" % [Run.format_time(Run.time), Run.kills, Run.upgrades.size()], 11, Color.WHITE))
	box.add_child(UiKit.label("Semilla: %d" % Run.seed_value, 10, Color("8b9bb4")))
	box.add_child(_spacer(4))
	box.add_child(_centered(UiKit.button("Nueva partida", func() -> void: start_run(Run.parse_seed("")))))
	box.add_child(_centered(UiKit.button("Repetir esta semilla", func() -> void: start_run(Run.seed_value))))
	box.add_child(_centered(UiKit.button("Volver al menú", show_menu)))
	_screens.add_child(parts[0])


# --- Ayudas ---

func _clear_screens() -> void:
	for screen in _screens.get_children():
		screen.queue_free()


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _centered(control: Control) -> Control:
	control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return control


func _set_crosshair(active: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_custom_mouse_cursor(Art.crosshair() if active else null, Input.CURSOR_ARROW, Vector2(16, 16) if active else Vector2.ZERO)

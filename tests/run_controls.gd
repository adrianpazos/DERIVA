extends Node
## Prueba el teclado, el ratón, la pausa y los menús con pulsaciones simuladas.
##   godot --headless --fixed-fps 60 --path . res://tests/run_controls.tscn

var _failures := 0
var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Run.saving_disabled = true
	_main = Main.new()
	add_child(_main)
	await _wait(5)
	check(_main.state == Main.State.MENU, "empieza en el menú")
	_press_button("Jugar")
	await _wait(5)
	check(_main.state == Main.State.PLAYING, "Jugar inicia la partida")

	var player := _main.world.player
	var start := player.position
	_key(KEY_D, true)
	await _wait(20)
	_key(KEY_D, false)
	check(player.position.x > start.x + 20.0, "D mueve a la derecha")
	await _wait(10)
	start = player.position
	_key(KEY_A, true)
	_key(KEY_SPACE, true)
	await _wait(8)
	_key(KEY_SPACE, false)
	_key(KEY_A, false)
	check(start.x - player.position.x > 35.0, "Espacio esquiva")
	check(player.dash_ratio() < 1.0, "el esquive se recarga")

	player.add_energy(Player.MAX_ENERGY)
	_tap(KEY_F)
	await _wait(3)
	check(player.energy == 0.0, "F usa la sobrecarga")
	_tap(KEY_F)
	await _wait(3)
	check(player.energy == 0.0 and player.health.current == player.health.maximum, "sin energía no hay sobrecarga")

	_mouse(true)
	await _wait(10)
	_mouse(false)
	check(_main.world._bullets.get_child_count() > 0, "el clic dispara")

	Run.add_weapon(&"laser")
	check(Run.weapon().id == &"laser", "el arma nueva queda equipada")
	_tap(KEY_1)
	await _wait(3)
	check(Run.weapon().id == &"pistola", "la tecla 1 cambia de arma")
	_tap(KEY_Q)
	await _wait(3)
	check(Run.weapon().id == &"laser", "Q cambia de arma")

	_tap(KEY_ESCAPE)
	await _wait(3)
	check(_main.state == Main.State.PAUSED and get_tree().paused, "Esc pausa")
	var frozen := Run.time
	await _wait(10)
	check(Run.time == frozen, "la pausa detiene el reloj")
	_tap(KEY_ESCAPE)
	await _wait(3)
	check(_main.state == Main.State.PLAYING and not get_tree().paused, "Esc continúa")

	_main.offer = Run.offer_upgrades(3)
	_main._show_reward()
	await _wait(3)
	_tap(KEY_2)
	await _wait(3)
	check(Run.upgrades.size() == 1 and _main.state == Main.State.PLAYING, "la tecla 2 elige mejora")

	_tap(KEY_ESCAPE)
	await _wait(3)
	var same_seed := Run.seed_value
	_press_button("Reiniciar esta semilla")
	await _wait(3)
	check(Run.seed_value == same_seed and Run.upgrades.is_empty() and _main.state == Main.State.PLAYING, "reiniciar conserva la semilla")

	_main.world.player.health.hurt(99)
	for i in 400:
		await _wait(1)
		if _main.state == Main.State.OVER:
			break
	check(_main.state == Main.State.OVER, "morir lleva a la pantalla final")
	_press_button("Volver al menú")
	await _wait(3)
	check(_main.state == Main.State.MENU and not get_tree().paused, "se vuelve al menú")
	print("controles y menús: %d fallos" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	print("  ok     " if condition else "  FALLO  ", message)
	_failures += 0 if condition else 1


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _tap(code: Key) -> void:
	_key(code, true)
	await _wait(2)
	_key(code, false)


func _mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = Vector2(500, 200)
	event.global_position = event.position
	event.pressed = down
	Input.parse_input_event(event)


func _press_button(text: String) -> void:
	for button: Button in _main.find_children("*", "Button", true, false):
		if button.text == text and not button.is_queued_for_deletion():
			button.pressed.emit()
			return
	check(false, "existe el botón " + text)

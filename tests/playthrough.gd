extends Node
## Un bot juega partidas completas para detectar errores y medir el balance.
##   godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn -- --seeds=1-5
## Opciones: --immortal (no puede morir)   --shots=carpeta (guarda capturas)
##           --clip (captura seguida del inicio y del jefe, para hacer un GIF)

## Segundos en la misma sala antes de darla por atascada.
const MAX_SECONDS := 150.0

var main: Main
var _bot := Bot.new()
var seeds := range(1, 4)
var immortal := false
var shots := ""
var clip := false

var _elapsed := 0.0
var _hits := 0
var _finished := 0
var _stuck := 0
var _over_wait := 0.0
var _shot_index := 0
var _shot_wait := 0.0
var _boss_start := 0.0
var _hits_before_boss := 0
var _foreman_hits := 0
var _foreman_start := 0.0
var _foreman_report := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Run.saving_disabled = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			var parts := arg.trim_prefix("--seeds=").split("-")
			seeds = range(int(parts[0]), int(parts[-1]) + 1)
		elif arg == "--immortal":
			immortal = true
		elif arg == "--clip":
			clip = true
		elif arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	main = Main.new()
	main.bot = _bot.play
	add_child(main)
	if shots:
		await get_tree().create_timer(0.6).timeout
		await _capture("menu")
	_next()


func _next() -> void:
	if seeds.is_empty():
		print("RESUMEN: %d partidas terminadas, %d atascadas" % [_finished, _stuck])
		get_tree().quit(1 if _stuck > 0 else 0)
		return
	var seed_value: int = seeds.pop_front()
	seed(seed_value)
	_elapsed = 0.0
	_hits = 0
	_boss_start = 0.0
	main.start_run(seed_value)
	main.world.player.health.damaged.connect(_on_hit)
	main.world.room_entered.connect(func(_info: RoomInfo) -> void: _elapsed = 0.0)
	_foreman_report = "sin capataz"
	main.world.room_cleared.connect(func(info: RoomInfo) -> void:
		if info.type == RoomInfo.Type.MINIBOSS:
			_foreman_report = "capataz %s (%d)" % [Run.format_time(Run.time - _foreman_start), _hits - _foreman_hits])
	main.world.boss_appeared.connect(func(boss: Enemy) -> void:
		if boss is Foreman:
			_foreman_hits = _hits
			_foreman_start = Run.time
			return
		_boss_start = Run.time
		_hits_before_boss = _hits)


func _on_hit(_amount: float) -> void:
	_hits += 1
	if immortal:
		main.world.player.health.current = main.world.player.health.maximum


func _process(delta: float) -> void:
	if main == null or main.world == null:
		return
	if shots:
		_shot_wait -= delta
		if _shot_wait <= 0.0:
			_shot_wait = 0.08 if clip else 2.5
			var highlight := Run.time < 10.0 or (_boss_start > 0.0 and Run.time - _boss_start < 9.0)
			if not clip or highlight:
				_capture("juego" if _boss_start == 0.0 else "jefe")
	if main.state == Main.State.REWARD:
		if shots:
			if _over_wait == 0.0:
				_capture("mejora")
			_over_wait += delta
			if _over_wait < 0.4:
				return
		_over_wait = 0.0
		main.choose_upgrade(randi() % main.offer.size())
		return
	_elapsed += delta
	if main.state == Main.State.OVER:
		if shots:
			_over_wait += delta
			if _over_wait < 0.5:
				return
			await _capture("final")
			if main.state != Main.State.OVER or _over_wait == 0.0:
				return
		_over_wait = 0.0
		_report("GANA" if not main.world.player.health.is_dead() else "MUERE")
		_finished += 1
		_next()
	elif _elapsed > MAX_SECONDS:
		_report("ATASCADA en %s con %d enemigos" % [main.world.room.info.cell, main.world.enemies.size()])
		for enemy in main.world.enemies:
			print("  ", enemy.get_script().get_global_name(), " en ", enemy.position, " vida ", enemy.health.current, " | jugador en ", main.world.player.position, " | plantilla ", main.world.room.info.template)
		_stuck += 1
		_next()


func _report(result: String) -> void:
	var rooms := 0
	for info: RoomInfo in main.world.map.values():
		rooms += int(info.cleared)
	var boss := "jefe %s (%d golpes)" % [Run.format_time(Run.time - _boss_start), _hits - _hits_before_boss] if _boss_start > 0.0 else "sin jefe"
	print("semilla %d: %s | " % [Run.seed_value, result] + _foreman_report + " | %s | %d golpes | salas %d | %s | %d destruidos, %.0f por minuto" % [Run.format_time(Run.time), _hits, rooms, boss, Run.kills, Run.kills / maxf(Run.time, 1.0) * 60.0])


func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%03d_%s.png" % [shots, _shot_index, label])
	_shot_index += 1

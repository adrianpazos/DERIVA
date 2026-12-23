class_name UpgradeCard
extends Button
## Carta de una mejora en la pantalla de recompensa.

var upgrade: UpgradeData
var number := 1


func _init(data: UpgradeData, position_number: int) -> void:
	upgrade = data
	number = position_number
	custom_minimum_size = Vector2(150, 176)
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	pivot_offset = custom_minimum_size / 2.0
	mouse_entered.connect(func() -> void:
		Sfx.play(&"ui", -14.0)
		create_tween().tween_property(self, "scale", Vector2(1.05, 1.05), 0.08))
	mouse_exited.connect(func() -> void: create_tween().tween_property(self, "scale", Vector2.ONE, 0.08))
	var text := UiKit.label(upgrade.description, 10)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.position = Vector2(12, 106)
	text.size = Vector2(126, 48)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(1, 1, 148, 3), upgrade.color)
	draw_texture_rect(Art.glow(), Rect2(27, 4, 96, 96), false, Color(upgrade.color, 0.3))
	Art.draw_icon(self, upgrade.icon, Vector2(55, 30), 5.0, upgrade.color)
	draw_string(font, Vector2(0, 97), upgrade.title, HORIZONTAL_ALIGNMENT_CENTER, 150, 13, Color.WHITE)
	draw_string(font, Vector2(0, 169), "[%d]" % number, HORIZONTAL_ALIGNMENT_CENTER, 150, 9, Color("5a6988"))
	var owned := Run.times_taken(upgrade)
	if owned > 0:
		draw_string(font, Vector2(0, 18), "Tienes %d" % owned, HORIZONTAL_ALIGNMENT_RIGHT, 142, 8, Color("8b9bb4"))

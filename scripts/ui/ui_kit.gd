class_name UiKit
extends RefCounted
## Piezas comunes de los menús: tema, textos, botones y deslizadores.

const ACCENT := Color("73eff7")


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 11
	result.set_stylebox("normal", "Button", _box(Color("1b2138"), Color("3a4466")))
	result.set_stylebox("hover", "Button", _box(Color("2a3355"), ACCENT))
	result.set_stylebox("pressed", "Button", _box(Color("3a4466"), Color.WHITE))
	result.set_stylebox("disabled", "Button", _box(Color("1b2138"), Color("262b44")))
	result.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	result.set_color("font_color", "Button", Color("c0cbdc"))
	result.set_color("font_hover_color", "Button", Color.WHITE)
	result.set_stylebox("normal", "LineEdit", _box(Color("0b0e1c"), Color("3a4466")))
	result.set_stylebox("focus", "LineEdit", _box(Color("0b0e1c"), ACCENT))
	return result


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_content_margin_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	return box


static func label(text: String, font_size := 11, color := Color("c0cbdc")) -> Label:
	var result := Label.new()
	result.text = text
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	return result


static func button(text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.x = 170
	result.focus_mode = Control.FOCUS_NONE
	result.mouse_entered.connect(func() -> void: Sfx.play(&"ui", -14.0))
	result.pressed.connect(func() -> void:
		Sfx.play(&"ui", -4.0)
		action.call())
	return result


static func volume_row(title: String, value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_label := label(title, 9)
	name_label.custom_minimum_size.x = 48
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(118, 14)
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(new_value: float) -> void:
		on_change.call(new_value)
		Sfx.apply_volume())
	slider.drag_ended.connect(func(_changed: bool) -> void:
		Run.save()
		Sfx.play(&"ui"))
	row.add_child(slider)
	return row


static func add_volume_rows(box: Container) -> void:
	box.add_child(volume_row("Música", Run.music_volume, func(v: float) -> void: Run.music_volume = v))
	box.add_child(volume_row("Efectos", Run.sfx_volume, func(v: float) -> void: Run.sfx_volume = v))


## Pantalla con fondo oscuro y una columna centrada.
static func screen(dim: float) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme()
	var back := ColorRect.new()
	back.color = Color(0.025, 0.03, 0.06, dim)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	return [root, box]

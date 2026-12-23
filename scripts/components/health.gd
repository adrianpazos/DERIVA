class_name Health
extends Node
## Vida y escudo. La usan por igual el jugador, los enemigos y el jefe.

signal changed
signal damaged(amount: float)
signal died

var maximum := 1.0
var current := 1.0
var shield := 0


func setup(amount: float) -> void:
	maximum = amount
	current = amount
	changed.emit()


func is_dead() -> bool:
	return current <= 0.0


func ratio() -> float:
	return clampf(current / maximum, 0.0, 1.0)


func hurt(amount: float) -> void:
	if is_dead():
		return
	if shield > 0:
		shield -= 1
	else:
		current = maxf(current - amount, 0.0)
	changed.emit()
	damaged.emit(amount)
	if is_dead():
		died.emit()


func heal(amount: float) -> void:
	if is_dead():
		return
	current = minf(current + amount, maximum)
	changed.emit()


func set_maximum(amount: float) -> void:
	maximum = amount
	current = minf(current, maximum)
	changed.emit()

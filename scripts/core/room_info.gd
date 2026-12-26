class_name RoomInfo
extends RefCounted
## Datos de una sala del mapa. Sobreviven aunque la sala no esté en pantalla.

enum Type { START, COMBAT, TREASURE, BOSS }
enum Size { SMALL, MEDIUM, LARGE }

var cell: Vector2i
var type := Type.COMBAT
var size := Size.SMALL
## Salas que hay que cruzar desde el inicio.
var distance := 0
var template := 0
var doors: Array[Vector2i] = []
var visited := false
var cleared := false
## Objetos en el suelo: { "kind": StringName, "pos": Vector2, "id": StringName }
var pickups: Array[Dictionary] = []


func _init(at: Vector2i) -> void:
	cell = at

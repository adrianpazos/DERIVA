class_name UpgradeData
extends Resource
## Describe una mejora. Los diccionarios usan las claves de Stats.BASE.

@export var id: StringName
@export var title: String
@export_multiline var description: String
@export var color := Color.WHITE
@export var max_stack := 3
## Cantidades que se suman a cada estadística.
@export var add: Dictionary = {}
## Factores que multiplican cada estadística.
@export var mult: Dictionary = {}
## Vida que recupera al elegirla.
@export var heal := 0
## Dibujo de 8x8: '#' es un píxel encendido.
@export var icon: PackedStringArray

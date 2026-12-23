class_name WeaponData
extends Resource
## Describe un arma. Para crear una nueva basta con otro .tres en data/weapons.

@export var id: StringName
@export var title: String
@export_multiline var description: String
@export var order := 0
@export var damage := 1.0
## Disparos por segundo.
@export var fire_rate := 4.0
@export var projectiles := 1
## Apertura total del abanico, en grados.
@export var spread := 0.0
## Desviación aleatoria máxima, en grados.
@export var jitter := 2.0
@export var bullet_speed := 380.0
## Segundos que vive cada bala: define el alcance.
@export var bullet_life := 1.2
@export var pierce := 0
@export var bullet_radius := 3.0
@export var color := Color.WHITE
@export var sound: StringName = &"pistol"
@export var recoil := 20.0
@export var shake := 0.6

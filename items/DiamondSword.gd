extends Node3D
class_name DiamondSword

## 3D Legendary Crystal Diamond Sword matching the reference artwork.
## Features a faceted crystal blade, dark steel crossguard, leather-wrapped grip with crystal peeking through, and a glowing diamond pommel.

@export var auto_rotate: bool = false
@export var rotation_speed: float = 0.9
@export var auto_bob: bool = false
@export var bob_amplitude: float = 0.03
@export var bob_speed: float = 2.2

var _time: float = 0.0
var _base_y: float = 0.0

@onready var blade_mesh: MeshInstance3D = get_node_or_null("Blade")
@onready var glow_light: OmniLight3D = get_node_or_null("SwordGlowLight")

func _ready() -> void:
	_base_y = position.y

func _process(delta: float) -> void:
	if not auto_rotate and not auto_bob:
		return
	_time += delta
	if auto_rotate:
		rotate_y(rotation_speed * delta)
	if auto_bob:
		position.y = _base_y + sin(_time * bob_speed) * bob_amplitude

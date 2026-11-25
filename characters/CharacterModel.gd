extends Node3D
class_name CharacterModel

## Procedural idle animation, modular outfit support, and rotation for Lily & Lui.

@export var character_gender: String = "girl" # "girl" or "boy"
@export var character_name: String = "Lily"
@export var character_title: String = "The Lightbearer"
@export var character_quote: String = "«Let the lantern guide us through the darkness...»"

@export var breathing_speed: float = 2.4
@export var breathing_intensity: float = 0.035
@export var auto_rotate: bool = false
@export var rotation_speed: float = 0.85

var _time: float = 0.0

@onready var torso: Node3D = get_node_or_null("Torso")
@onready var head: Node3D = get_node_or_null("Torso/Head")
@onready var arm_left: Node3D = get_node_or_null("Torso/ArmL")
@onready var arm_right: Node3D = get_node_or_null("Torso/ArmR")
@onready var lantern: Node3D = get_node_or_null("Torso/ArmL/HandL/Lantern")

# Modular clothing parts for future customization & shop
@onready var outfit_top: MeshInstance3D = get_node_or_null("Torso/OutfitTop")
@onready var outfit_bottom_left: MeshInstance3D = get_node_or_null("LegL/OutfitPantsL")
@onready var outfit_bottom_right: MeshInstance3D = get_node_or_null("LegR/OutfitPantsR")
@onready var shoes_left: MeshInstance3D = get_node_or_null("LegL/ShoeL")
@onready var shoes_right: MeshInstance3D = get_node_or_null("LegR/ShoeR")

func _ready() -> void:
	# Subtle random time offset so previews don't breathe in lockstep
	_time = randf() * 10.0

func _process(delta: float) -> void:
	_time += delta

	# Smooth 360-degree rotation if enabled
	if auto_rotate:
		rotate_y(rotation_speed * delta)

	# Subtle breathing animation
	if torso != null:
		var breath: float = sin(_time * breathing_speed) * breathing_intensity
		torso.scale.y = 1.0 + breath
		torso.scale.x = 1.0 - breath * 0.35
		torso.scale.z = 1.0 - breath * 0.35

	if head != null:
		head.rotation.z = sin(_time * (breathing_speed * 0.5)) * 0.018
		head.rotation.x = cos(_time * (breathing_speed * 0.5)) * 0.012

	# Organic gentle pendulum sway on Lily's vintage lantern
	if lantern != null:
		lantern.rotation.z = sin(_time * 2.4) * 0.06
		lantern.rotation.x = cos(_time * 2.0) * 0.04

## Helper for changing outfits in the future clothing shop
func apply_custom_outfit(top_color: Color, pants_color: Color, shoes_color: Color) -> void:
	if outfit_top != null:
		var mat = outfit_top.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = top_color
	if outfit_bottom_left != null:
		var mat = outfit_bottom_left.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = pants_color
	if outfit_bottom_right != null:
		var mat = outfit_bottom_right.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = pants_color
	if shoes_left != null:
		var mat = shoes_left.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = shoes_color
	if shoes_right != null:
		var mat = shoes_right.get_active_material(0)
		if mat is StandardMaterial3D:
			mat.albedo_color = shoes_color

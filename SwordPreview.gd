extends Node3D
class_name SwordPreview

## Rotates the showcased legendary weapon 360 degrees smoothly with gentle bobbing.
## Seamlessly displays the 3D Diamond Sword model or custom elemental sword textures.

@export var rotation_speed: float = 0.95
@export var bob_amplitude: float = 0.03
@export var bob_frequency: float = 2.0

var _time: float = 0.0
var _base_y: float = 0.0
var _sword_sprite: Sprite3D = null

@onready var diamond_sword_node: Node3D = get_node_or_null("DiamondSword")

func _ready() -> void:
	_base_y = position.y
	if diamond_sword_node != null:
		diamond_sword_node.scale = Vector3(0.78, 0.78, 0.78)
		diamond_sword_node.position = Vector3(0, 0.02, 0)
	_setup_sprite()

func _setup_sprite() -> void:
	if _sword_sprite == null:
		_sword_sprite = Sprite3D.new()
		_sword_sprite.name = "CustomSwordSprite"
		_sword_sprite.pixel_size = 0.0019
		_sword_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_sword_sprite.double_sided = true
		_sword_sprite.transparent = true
		_sword_sprite.shaded = false
		_sword_sprite.position = Vector3(0, 0.38, 0)
		_sword_sprite.visible = false
		add_child(_sword_sprite)

func set_sword(sword_id: String) -> void:
	_setup_sprite()
	var manager: Node = get_node_or_null("/root/GameManager")
	var s_data: Dictionary = {}
	if manager != null and manager.has_method("get_sword_data"):
		s_data = manager.call("get_sword_data", sword_id)

	var pedestal_light: OmniLight3D = get_parent().get_node_or_null("PedestalLight") as OmniLight3D

	if sword_id == "diamond":
		if diamond_sword_node != null:
			diamond_sword_node.visible = true
		if _sword_sprite != null:
			_sword_sprite.visible = false
		if pedestal_light != null:
			# Warm pastel-gold/peach at base with glowing cyan highlights
			pedestal_light.light_color = Color(0.98, 0.84, 0.70, 1.0)
			pedestal_light.light_energy = 4.8
	else:
		if diamond_sword_node != null:
			diamond_sword_node.visible = false
		if _sword_sprite != null:
			_sword_sprite.visible = true
			var tex_path: String = s_data.get("texture", "")
			if tex_path != "" and ResourceLoader.exists(tex_path):
				_sword_sprite.texture = load(tex_path) as Texture2D
		if pedestal_light != null:
			var sword_color: Color = s_data.get("color", Color(0.98, 0.84, 0.70))
			pedestal_light.light_color = sword_color
			pedestal_light.light_energy = 4.5

func _process(delta: float) -> void:
	_time += delta
	rotate_y(rotation_speed * delta)
	position.y = _base_y + sin(_time * bob_frequency) * bob_amplitude

extends Area3D
class_name Food

## Collectible food/rations that restore player health and energy.
## Includes vacuum loot magnetism towards the player.

@export var heal_amount: int = 35
@export var rotation_speed: float = 2.5
@export var bob_amplitude: float = 0.15
@export var bob_frequency: float = 3.0
@export var magnet_radius: float = 3.8
@export var max_pull_speed: float = 13.5

var _initial_y: float = 0.0
var _time_passed: float = 0.0
var _collected: bool = false
var _pull_velocity: Vector3 = Vector3.ZERO
var _player: Node3D = null

@onready var mesh_root: Node3D = $MeshRoot
@onready var light: OmniLight3D = $OmniLight3D

func _ready() -> void:
	_initial_y = position.y
	body_entered.connect(_on_body_entered)
	_find_player()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _process(delta: float) -> void:
	if _collected:
		return
	_time_passed += delta
	# Rotate and bob
	if mesh_root != null:
		mesh_root.rotate_y(rotation_speed * delta)
		mesh_root.position.y = sin(_time_passed * bob_frequency) * bob_amplitude

	# Loot Magnetism towards Player
	if _player == null or not is_instance_valid(_player):
		_find_player()

	if _player != null and is_instance_valid(_player):
		var target_pos: Vector3 = _player.global_position + Vector3(0.0, 0.85, 0.0)
		var to_player: Vector3 = target_pos - global_position
		var dist: float = to_player.length()

		if dist <= magnet_radius:
			var pull_dir: Vector3 = to_player.normalized()
			var pull_accel: float = lerp(20.0, 42.0, 1.0 - (dist / magnet_radius))
			_pull_velocity = _pull_velocity.move_toward(pull_dir * max_pull_speed, pull_accel * delta)
			global_position += _pull_velocity * delta

			if dist <= 0.85:
				collect(_player)

func _on_body_entered(body: Node) -> void:
	if _collected:
		return
	if body.is_in_group("player") or body is Player:
		collect(body)

func interact(player: Node) -> void:
	if _collected:
		return
	collect(player)

func collect(player: Node) -> void:
	if _collected:
		return
	_collected = true
	if player.has_method("add_food"):
		player.call("add_food", 1)
	elif player.has_method("heal"):
		player.call("heal", heal_amount)

	# Pickup pop effect
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_root, "scale", Vector3.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(mesh_root, "position:y", mesh_root.position.y + 0.8, 0.25)
	if light != null:
		tween.tween_property(light, "light_energy", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)

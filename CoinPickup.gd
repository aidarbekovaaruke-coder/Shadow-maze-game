extends Area3D
class_name CoinPickup

## Collectible coin pickup in the maze.
## Features warm pastel-peach and pastel-sand coloring matching the 60-30-10 palette.
## Includes vacuum loot magnetism, pop-out arc physics, and a 5-note pentatonic combo chime.

@export var coin_value: int = 15
@export var rotation_speed: float = 2.4
@export var bob_amplitude: float = 0.08
@export var bob_speed: float = 3.0
@export var magnet_radius: float = 4.2
@export var max_pull_speed: float = 14.5

var _time: float = 0.0
var _base_y: float = 0.0
var _collected: bool = false
var _pull_velocity: Vector3 = Vector3.ZERO
var _player: Node3D = null

@onready var coin_mesh: Node3D = get_node_or_null("CoinMesh")
@onready var glow_light: OmniLight3D = get_node_or_null("CoinLight")

const SFX_COINS: Array[AudioStream] = [
	preload("res://assets/sounds/sfx_coin_1.wav"),
	preload("res://assets/sounds/sfx_coin_2.wav"),
	preload("res://assets/sounds/sfx_coin_3.wav"),
	preload("res://assets/sounds/sfx_coin_4.wav"),
	preload("res://assets/sounds/sfx_coin_5.wav")
]

static var _last_pickup_time: float = -100.0
static var _combo_index: int = 0

func _ready() -> void:
	_base_y = position.y
	body_entered.connect(_on_body_entered)
	_find_player()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	if coin_mesh != null:
		coin_mesh.rotate_y(rotation_speed * delta)
		coin_mesh.position.y = sin(_time * bob_speed) * bob_amplitude

	# Loot Magnetism (Vacuum towards Player)
	if _player == null or not is_instance_valid(_player):
		_find_player()

	if _player != null and is_instance_valid(_player):
		var target_pos: Vector3 = _player.global_position + Vector3(0.0, 0.85, 0.0)
		var to_player: Vector3 = target_pos - global_position
		var dist: float = to_player.length()

		if dist <= magnet_radius:
			var pull_dir: Vector3 = to_player.normalized()
			# Exponential vacuum acceleration
			var pull_accel: float = lerp(22.0, 48.0, 1.0 - (dist / magnet_radius))
			_pull_velocity = _pull_velocity.move_toward(pull_dir * max_pull_speed, pull_accel * delta)
			global_position += _pull_velocity * delta

			if dist <= 0.85:
				_collected = true
				_collect(_player)

func _on_body_entered(body: Node) -> void:
	if _collected:
		return
	if body is Player or body.is_in_group("player"):
		_collected = true
		_collect(body)

func _collect(player_node: Node) -> void:
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", coin_value)
	elif manager != null:
		var cur: int = int(manager.get("coins"))
		manager.set("coins", cur + coin_value)
		if manager.has_signal("coins_changed"):
			manager.emit_signal("coins_changed", cur + coin_value)
		if manager.has_method("save_game"):
			manager.call("save_game")

	if player_node.has_method("restore_energy"):
		player_node.call("restore_energy", 5.0)

	var lang: String = str(manager.get("language")) if manager != null else "EN"
	var text: String = "+%d 🪙 МОНЕТ!" % coin_value if lang == "RU" else "+%d 🪙 COINS!" % coin_value
	if player_node.has_method("show_map_message"):
		player_node.call("show_map_message", text)

	_play_sfx()

	# Pop particles / tween
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.35, 1.35, 1.35), 0.08)
	tween.tween_property(self, "position:y", position.y + 0.35, 0.16)
	tween.chain().tween_property(self, "scale", Vector3.ZERO, 0.12)
	tween.chain().tween_callback(queue_free)

func _play_sfx() -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if now - _last_pickup_time < 2.0:
		_combo_index = (_combo_index + 1) % SFX_COINS.size()
	else:
		_combo_index = 0
	_last_pickup_time = now

	var stream: AudioStream = SFX_COINS[_combo_index]
	var audio: AudioStreamPlayer = AudioStreamPlayer.new()
	audio.stream = stream
	# Pitch modulation for higher tiers
	var pitch: float = 1.0 + float(_combo_index) * 0.02
	audio.pitch_scale = pitch
	audio.bus = &"SFX"
	get_tree().root.add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)

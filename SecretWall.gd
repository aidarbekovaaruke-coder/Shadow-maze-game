extends StaticBody3D
class_name SecretWall

## An illusory wall blending with the maze, distinguishable by subtle rune shimmer.
## Dissolves upon weapon strike, interaction [E], or player touch, revealing secrets.

@export var wall_size: Vector3 = Vector3(4.0, 4.0, 0.22)

var _is_dissolved: bool = false
var _wall_box: CSGBox3D
var _collision_shape: CollisionShape3D
var _prompt: Label3D
var _dust_particles: CPUParticles3D
var _shimmer_light: OmniLight3D
var _wall_material: StandardMaterial3D
var _time: float = 0.0

const SFX_DISSOLVE: AudioStream = preload("res://assets/sounds/ui_click.wav")
const SFX_WHISPER: AudioStream = preload("res://assets/sounds/sfx_secret_whisper.wav")
var _whisper_player: AudioStreamPlayer3D
var _player_ref: Node3D = null

func _init() -> void:
	add_to_group("destructible")
	add_to_group("interactable")

func _ready() -> void:
	_build_wall()

func _build_wall() -> void:
	# Material with subtle rune luminescence (#8FA89B / #E8D2A6)
	_wall_material = StandardMaterial3D.new()
	_wall_material.albedo_color = Color(0.27, 0.38, 0.34, 1.0) # Slightly lighter than regular #3B5249 wall
	_wall_material.roughness = 0.8
	_wall_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wall_material.emission_enabled = true
	_wall_material.emission = Color(0.55, 0.72, 0.65, 1.0)
	_wall_material.emission_energy_multiplier = 0.2

	var grad_tex: Texture2D = load("res://assets/textures/wall_gradient.png") as Texture2D
	if grad_tex != null:
		_wall_material.albedo_texture = grad_tex
		_wall_material.uv1_scale = Vector3(0.25, 0.25, 0.25)
		_wall_material.uv1_triplanar = true

	# Wall Mesh
	_wall_box = CSGBox3D.new()
	_wall_box.name = "WallMesh"
	_wall_box.size = wall_size
	_wall_box.material = _wall_material
	_wall_box.use_collision = false
	add_child(_wall_box)

	# Collision
	_collision_shape = CollisionShape3D.new()
	_collision_shape.name = "WallCollision"
	var box := BoxShape3D.new()
	box.size = wall_size
	_collision_shape.shape = box
	add_child(_collision_shape)

	# Subtle Shimmer Light
	_shimmer_light = OmniLight3D.new()
	_shimmer_light.name = "RuneLight"
	_shimmer_light.light_color = Color(0.68, 0.88, 0.78, 1.0)
	_shimmer_light.light_energy = 0.6
	_shimmer_light.omni_range = 3.2
	add_child(_shimmer_light)

	# Dust/Mote Particles
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "RuneMotes"
	_dust_particles.amount = 10
	_dust_particles.lifetime = 2.4
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(wall_size.x * 0.45, wall_size.y * 0.45, 0.2)
	_dust_particles.direction = Vector3(0.0, 1.0, 0.0)
	_dust_particles.initial_velocity_min = 0.1
	_dust_particles.initial_velocity_max = 0.35
	_dust_particles.color = Color(0.95, 0.86, 0.68, 0.5)
	add_child(_dust_particles)

	# Prompt
	_prompt = Label3D.new()
	_prompt.name = "SecretPrompt"
	_prompt.text = "[E] Рассеять Иллюзию"
	_prompt.position = Vector3(0.0, 1.8, 0.2)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 26
	_prompt.pixel_size = 0.012
	_prompt.modulate = Color(0.85, 0.95, 0.88, 1.0)
	_prompt.visible = false
	add_child(_prompt)

	# Interaction / Proximity Trigger
	var trigger := Area3D.new()
	trigger.name = "ProximityTrigger"
	var trig_col := CollisionShape3D.new()
	var trig_box := BoxShape3D.new()
	trig_box.size = Vector3(wall_size.x * 0.95, wall_size.y * 0.95, 2.2)
	trig_col.shape = trig_box
	trigger.add_child(trig_col)
	add_child(trigger)
	trigger.body_entered.connect(_on_proximity_entered)
	trigger.body_exited.connect(_on_proximity_exited)

	# Positional secret audio whisper
	_whisper_player = AudioStreamPlayer3D.new()
	_whisper_player.name = "SecretWhisperAudio"
	_whisper_player.stream = SFX_WHISPER
	_whisper_player.bus = &"SFX"
	_whisper_player.max_distance = 6.0
	_whisper_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_whisper_player.volume_db = -4.0
	add_child(_whisper_player)

func _process(delta: float) -> void:
	if _is_dissolved:
		return
	_time += delta
	# Subtle breathing glow on illusory wall
	if _wall_material != null:
		var pulse: float = 0.2 + 0.15 * sin(_time * 2.2)
		_wall_material.emission_energy_multiplier = pulse
	if _shimmer_light != null:
		_shimmer_light.light_energy = 0.5 + 0.3 * sin(_time * 2.2)

	# Audio whisper cue when player is near
	if _whisper_player != null:
		if _player_ref == null or not is_instance_valid(_player_ref):
			var players: Array[Node] = get_tree().get_nodes_in_group("player")
			if not players.is_empty() and players[0] is Node3D:
				_player_ref = players[0] as Node3D
		if _player_ref != null and is_instance_valid(_player_ref):
			var dist: float = global_position.distance_to(_player_ref.global_position)
			if dist <= 5.0 and not _whisper_player.playing:
				_whisper_player.play()
			elif dist > 5.5 and _whisper_player.playing:
				_whisper_player.stop()

func _on_proximity_entered(body: Node) -> void:
	if _is_dissolved:
		return
	if body.is_in_group("player") or body is Player:
		_prompt.visible = true

func _on_proximity_exited(body: Node) -> void:
	if body.is_in_group("player") or body is Player:
		_prompt.visible = false

func interact(player: Node = null) -> void:
	dissolve(player)

func take_damage(_amount: float) -> void:
	# Striking the wall with weapon reveals it!
	dissolve(null)

func dissolve(player: Node = null) -> void:
	if _is_dissolved:
		return
	_is_dissolved = true
	_prompt.visible = false

	# Play dissolution sound
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SFX_DISSOLVE
	sfx.bus = &"SFX"
	sfx.pitch_scale = 1.4
	add_child(sfx)
	sfx.play()

	# Burst particles
	if _dust_particles != null:
		_dust_particles.amount = 40
		_dust_particles.initial_velocity_max = 1.8

	# Notify player
	var target_player: Node = player
	if target_player == null:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			target_player = players[0]

	if target_player != null and target_player.has_method("show_map_message"):
		var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
		var lang: String = str(manager.get("language")) if manager != null else "RU"
		var msg: String = "✨ Иллюзорная стена рассеялась! Открыт тайный проход!"
		if lang == "EN":
			msg = "✨ Illusory wall dissolved! Secret passage revealed!"
		target_player.call("show_map_message", msg)

	# Disable collision immediately so player can walk through
	if _collision_shape != null:
		_collision_shape.set_deferred("disabled", true)

	# Fade out visual
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_wall_material, "albedo_color:a", 0.0, 0.7)
	tween.tween_property(_wall_material, "emission_energy_multiplier", 0.0, 0.7)
	if _shimmer_light != null:
		tween.tween_property(_shimmer_light, "light_energy", 0.0, 0.7)
	tween.chain().tween_callback(queue_free)

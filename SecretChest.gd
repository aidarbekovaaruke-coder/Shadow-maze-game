extends StaticBody3D
class_name SecretChest

## Ancient stone chest hidden behind illusory walls.
## Grants coins, rations, and restores energy when unlocked.

@export var coin_reward: int = 60
@export var food_reward: int = 1
@export var energy_reward: float = 40.0

var _is_opened: bool = false
var _player_nearby: bool = false
var _prompt: Label3D
var _light: OmniLight3D
var _lid: Node3D
var _particles: CPUParticles3D

const SFX_OPEN: AudioStream = preload("res://assets/sounds/ui_click.wav")

func _init() -> void:
	add_to_group("interactable")

func _ready() -> void:
	_build_visuals()
	_build_trigger()

func _build_visuals() -> void:
	# Chest Base (Ancient Conifer Stone)
	var base := CSGBox3D.new()
	base.name = "ChestBase"
	base.size = Vector3(0.9, 0.55, 0.6)
	base.position = Vector3(0.0, 0.275, 0.0)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.23, 0.32, 0.28, 1.0) # #3B5249 Conifer
	base_mat.roughness = 0.8
	base.material = base_mat
	add_child(base)

	# Gold Trim & Bands (#E8D2A6)
	var band := CSGBox3D.new()
	band.name = "GoldBand"
	band.size = Vector3(0.92, 0.12, 0.62)
	band.position = Vector3(0.0, 0.275, 0.0)
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.91, 0.82, 0.65, 1.0) # #E8D2A6
	gold_mat.metallic = 0.8
	gold_mat.roughness = 0.25
	band.material = gold_mat
	add_child(band)

	# Chest Lid (pivot for opening)
	_lid = Node3D.new()
	_lid.name = "ChestLidPivot"
	_lid.position = Vector3(0.0, 0.55, -0.3)
	add_child(_lid)

	var lid_mesh := CSGBox3D.new()
	lid_mesh.name = "LidMesh"
	lid_mesh.size = Vector3(0.92, 0.22, 0.62)
	lid_mesh.position = Vector3(0.0, 0.11, 0.3)
	lid_mesh.material = base_mat
	_lid.add_child(lid_mesh)

	# Glowing Rune Crystal on Lid (#F2B8A2 Peach / Gold)
	var gem := CSGBox3D.new()
	gem.name = "RuneGem"
	gem.size = Vector3(0.18, 0.08, 0.18)
	gem.position = Vector3(0.0, 0.24, 0.3)
	var gem_mat := StandardMaterial3D.new()
	gem_mat.albedo_color = Color(0.95, 0.72, 0.64, 1.0) # #F2B8A2
	gem_mat.emission_enabled = true
	gem_mat.emission = Color(0.95, 0.72, 0.64, 1.0)
	gem_mat.emission_energy_multiplier = 2.0
	gem.material = gem_mat
	_lid.add_child(gem)

	# Soft Light
	_light = OmniLight3D.new()
	_light.name = "ChestLight"
	_light.position = Vector3(0.0, 0.8, 0.0)
	_light.light_color = Color(0.98, 0.82, 0.65, 1.0)
	_light.light_energy = 1.6
	_light.omni_range = 4.5
	add_child(_light)

	# Shimmer Particles
	_particles = CPUParticles3D.new()
	_particles.name = "GoldSparkles"
	_particles.amount = 14
	_particles.lifetime = 1.8
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(0.4, 0.1, 0.3)
	_particles.direction = Vector3(0.0, 1.0, 0.0)
	_particles.gravity = Vector3(0.0, 0.2, 0.0)
	_particles.initial_velocity_min = 0.2
	_particles.initial_velocity_max = 0.6
	_particles.color = Color(0.96, 0.84, 0.58, 0.8)
	_particles.position = Vector3(0.0, 0.6, 0.0)
	add_child(_particles)

	# Prompt
	_prompt = Label3D.new()
	_prompt.name = "PromptLabel"
	_prompt.text = "[E] Открыть Тайник"
	_prompt.position = Vector3(0.0, 1.35, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 28
	_prompt.pixel_size = 0.012
	_prompt.modulate = Color(0.96, 0.88, 0.72, 1.0)
	_prompt.visible = false
	add_child(_prompt)

	# Collision
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 0.8, 0.65)
	col.shape = box
	col.position = Vector3(0.0, 0.4, 0.0)
	add_child(col)

func _build_trigger() -> void:
	var area := Area3D.new()
	area.name = "InteractionArea"
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	col.shape = sphere
	col.position = Vector3(0.0, 0.5, 0.0)
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if _is_opened:
		return
	if body.is_in_group("player") or body is Player:
		_player_nearby = true
		_prompt.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body is Player:
		_player_nearby = false
		_prompt.visible = false

func interact(player: Node) -> void:
	if _is_opened:
		return
	open_chest(player)

func open_chest(player: Node) -> void:
	_is_opened = true
	_prompt.visible = false

	# Play UI chime sound
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SFX_OPEN
	sfx.bus = &"SFX"
	sfx.pitch_scale = 1.2
	add_child(sfx)
	sfx.play()

	# Open lid tween
	var tween := create_tween()
	tween.tween_property(_lid, "rotation:x", deg_to_rad(-65.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_light, "light_energy", 3.0, 0.3)
	tween.chain().tween_property(_light, "light_energy", 0.8, 0.8)

	# Particles burst
	if _particles != null:
		_particles.amount = 35
		_particles.initial_velocity_max = 1.4

	# Reward coins to GameManager
	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null:
		if manager.has_method("add_coins"):
			manager.call("add_coins", coin_reward)
		else:
			var cur: int = int(manager.get("coins"))
			manager.set("coins", cur + coin_reward)
			if manager.has_signal("coins_changed"):
				manager.emit_signal("coins_changed", cur + coin_reward)
			if manager.has_method("save_game"):
				manager.call("save_game")

	# Reward food and energy to player
	if player != null:
		if player.has_method("add_food"):
			player.call("add_food", food_reward)
		if player.has_method("restore_energy"):
			player.call("restore_energy", energy_reward)

		var lang: String = str(manager.get("language")) if manager != null else "RU"
		var msg: String = "✨ ТАЙНИК ДРЕВНИХ НАЙДЕН! +%d 🪙 +%d Паек!" % [coin_reward, food_reward]
		if lang == "EN":
			msg = "✨ ANCIENT CACHE DISCOVERED! +%d 🪙 +%d Ration!" % [coin_reward, food_reward]
		if player.has_method("show_map_message"):
			player.call("show_map_message", msg)

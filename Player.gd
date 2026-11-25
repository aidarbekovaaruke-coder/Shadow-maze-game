extends CharacterBody3D
class_name Player

## First-person controls with sprint, jump, head-bob, weapon animations, melee & pistol combat, eating food rations, and full HUD feedback.

@export_group("Movement")
@export var walk_speed: float = 3.6
@export var sprint_speed: float = 6.4
@export var jump_velocity: float = 4.8
@export var mouse_sensitivity: float = 0.002
@export var gravity: float = 9.8
@export var ground_acceleration: float = 26.0
@export var ground_friction: float = 48.0

@export_group("Stats & Combat")
@export var max_hp: int = 100
@export var melee_damage: float = 35.0
@export var pistol_damage: float = 22.0
@export var melee_range: float = 2.8

@export_group("Energy & Light")
@export var max_energy: float = 100.0
@export var base_light_range: float = 13.0
@export var min_light_range: float = 3.5
@export var base_light_energy: float = 2.2
@export var min_light_energy: float = 0.55
@export var energy_drain_idle: float = 0.65
@export var energy_drain_sprint: float = 3.2
@export var energy_drain_jump: float = 1.5
@export var energy_drain_attack: float = 3.5

@export_group("Dash & Evasion")
@export var dash_speed: float = 13.0
@export var dash_duration: float = 0.22
@export var dash_energy_cost: float = 12.0
@export var dash_cooldown_max: float = 0.55

var is_dashing: bool = false
var is_invulnerable: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
var _ghost_timer: float = 0.0

# Sound Effects & Screen Shake
var _step_timer: float = 0.0
var _step_toggle: bool = false
var _shake_trauma: float = 0.0

const SFX_STEP_1: AudioStream = preload("res://assets/sounds/sfx_step_moss_1.wav")
const SFX_STEP_2: AudioStream = preload("res://assets/sounds/sfx_step_moss_2.wav")
const SFX_SWING: AudioStream = preload("res://assets/sounds/sfx_sword_swing.wav")
const SFX_DASH: AudioStream = preload("res://assets/sounds/sfx_dash.wav")
const SFX_FOOD: AudioStream = preload("res://assets/sounds/sfx_food_crunch.wav")
const SFX_ENERGY: AudioStream = preload("res://assets/sounds/sfx_energy_orb.wav")
const SFX_HIT: AudioStream = preload("res://assets/sounds/sfx_hit_impact.wav")
const SFX_SHIELD: AudioStream = preload("res://assets/sounds/sfx_shield_deflect.wav")

var current_hp: int = 100
var current_energy: float = 100.0
var energy_regen_rate: float = 0.0
var food_count: int = 1
var map_fragments: int = 0
var level_elapsed_time: float = 0.0
var _rank_aura_mesh: MeshInstance3D = null
var pistol_bonus_damage: float = 0.0
var _unlocked_fragment_ids: Array[int] = []
var jump_requested: bool = false
var weapon_mode: int = 0 # 0 = melee; 1 = pistol.
var attack_cooldown: float = 0.0
var is_dead: bool = false
var is_sprinting: bool = false
var _coins_count: int = 0
var _flicker_phase: float = 0.0
var _low_energy_pulse: float = 0.0
var _world_environment: WorldEnvironment = null
var _base_fog_density: float = 0.016

# Procedural animation variables
var _bob_timer: float = 0.0
var _idle_breath_timer: float = 0.0
var _default_cam_pos: Vector3 = Vector3.ZERO
var _default_weapon_pos: Vector3 = Vector3.ZERO
var _default_weapon_rot: Vector3 = Vector3.ZERO
var _weapon_sway_target: Vector2 = Vector2.ZERO
var _attack_tween: Tween
var _overlay_tween: Tween

# Node references
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var lantern: OmniLight3D = get_node_or_null("Head/Camera3D/PlayerLantern") as OmniLight3D
@onready var attack_ray: RayCast3D = $Head/Camera3D/AttackRay
@onready var weapon_holder: Node3D = $Head/Camera3D/WeaponHolder
@onready var melee_model: Node3D = $Head/Camera3D/WeaponHolder/MeleeModel
@onready var pistol_model: MeshInstance3D = $Head/Camera3D/WeaponHolder/PistolModel

# HUD references
@onready var hp_label: Label = $HUD/HPLabel
@onready var hearts_label: Label = $HUD/HeartsLabel
@onready var energy_label: Label = get_node_or_null("HUD/EnergyLabel") as Label
@onready var energy_bar: ProgressBar = get_node_or_null("HUD/EnergyBar") as ProgressBar
@onready var coins_label: Label = get_node_or_null("HUD/CoinsLabel") as Label
@onready var weapon_label: Label = $HUD/WeaponLabel
@onready var food_label: Label = get_node_or_null("HUD/FoodLabel") as Label
@onready var crosshair: ColorRect = get_node_or_null("HUD/Crosshair") as ColorRect
@onready var damage_overlay: ColorRect = get_node_or_null("HUD/DamageOverlay") as ColorRect
@onready var low_energy_overlay: ColorRect = get_node_or_null("HUD/LowEnergyOverlay") as ColorRect
@onready var game_over_panel: Panel = $HUD/GameOverPanel
@onready var restart_button: Button = $HUD/GameOverPanel/RestartButton
var _mouse_toggle_button: Button = null
var mouse_toggle_button: Button:
	get:
		if _mouse_toggle_button == null and has_node("HUD/MouseToggleButton"):
			_mouse_toggle_button = get_node_or_null("HUD/MouseToggleButton") as Button
		return _mouse_toggle_button
	set(val):
		_mouse_toggle_button = val
@onready var menu_button: Button = $HUD/MenuButton
@onready var inventory_panel: Panel = $HUD/InventoryPanel
@onready var inventory_button: Button = $HUD/InventoryPanel/InventoryButton
@onready var inventory_label: Label = $HUD/InventoryPanel/InventoryLabel
@onready var jump_button: Button = get_node_or_null("HUD/ActionButtons/JumpButton") as Button
@onready var eat_button: Button = (get_node_or_null("HUD/ActionButtons/EatButton") if get_node_or_null("HUD/ActionButtons/EatButton") else get_node_or_null("HUD/ActionButtons/HuntButton")) as Button
@onready var attack_button: Button = get_node_or_null("HUD/ActionButtons/AttackButton") as Button
@onready var interact_button: Button = get_node_or_null("HUD/ActionButtons/InteractButton") as Button
@onready var fragments_label: Label = $HUD/FragmentsLabel
@onready var map_hint_label: Label = $HUD/MapHintLabel
@onready var map_panel: Panel = $HUD/MapPanel
@onready var map_close_button: Button = $HUD/MapPanel/MapCloseButton
@onready var map_message_label: Label = $HUD/MapMessageLabel

var inventory_items: Array[String] = []

var _autosave_indicator: PanelContainer = null
var _autosave_label: Label = null
var _autosave_tween: Tween = null

var pause_panel: PanelContainer = null
var pause_title_label: Label = null
var pause_inventory_summary: Label = null
var pause_music_slider: HSlider = null
var pause_music_label: Label = null
var pause_sfx_slider: HSlider = null
var pause_sfx_label: Label = null
var pause_fullscreen_btn: Button = null
var pause_vsync_btn: Button = null
var pause_lang_btn: Button = null
var pause_resume_btn: Button = null
var pause_quit_btn: Button = null

signal map_fragment_changed(fragment_count: int)

func _ready() -> void:
	add_to_group("player")
	current_hp = max_hp
	current_energy = max_energy
	_find_world_environment()
	_load_game_manager_data()

	if camera != null:
		_default_cam_pos = camera.position
	if weapon_holder != null:
		_default_weapon_pos = weapon_holder.position
		_default_weapon_rot = weapon_holder.rotation

	if map_panel != null:
		map_panel.visible = false
	if map_message_label != null:
		map_message_label.visible = false
	if inventory_panel != null:
		inventory_panel.visible = false
	if damage_overlay != null:
		damage_overlay.visible = false

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_connect_hud_signals()
	_setup_autosave_indicator()
	_setup_pause_panel()
	_update_hud()
	_update_weapon()
	_update_inventory()
	_update_fragment_hud()
	_update_mouse_hint()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _find_world_environment() -> void:
	if not is_inside_tree():
		return
	var root_node: Node = get_tree().current_scene if get_tree() != null else null
	if root_node != null:
		_world_environment = root_node.find_child("WorldEnvironment", true, false) as WorldEnvironment
		if _world_environment != null and _world_environment.environment != null:
			_base_fog_density = _world_environment.environment.fog_density

func _get_game_manager() -> Node:
	if get_parent() != null:
		var gm2: Node = get_parent().get_node_or_null("GameManager")
		if gm2 != null:
			return gm2
	if is_inside_tree():
		if get_tree() != null and get_tree().root != null:
			var gm: Node = get_tree().root.get_node_or_null("GameManager")
			if gm != null:
				return gm
		return get_node_or_null("/root/GameManager")
	return null

var player_skin: String = "girl"
var equipped_sword_id: String = "diamond"
var equipped_sword_data: Dictionary = {}
var _last_coins_amount: int = -1
var unbanked_coins: int = 0

func _load_game_manager_data() -> void:
	var manager: Node = _get_game_manager()
	if manager != null:
		player_skin = str(manager.get("selected_skin"))
		if player_skin == "":
			player_skin = "girl"
		food_count = int(manager.get("food_count"))
		_coins_count = int(manager.get("coins"))
		_last_coins_amount = _coins_count
		equipped_sword_id = str(manager.get("equipped_sword"))
		if equipped_sword_id == "":
			equipped_sword_id = "diamond"
		if manager.has_method("get_equipped_sword_data"):
			equipped_sword_data = manager.call("get_equipped_sword_data")
		var bonus: float = float(equipped_sword_data.get("bonus_dmg", 0.0))
		melee_damage = 35.0 + bonus
		if manager.has_signal("coins_changed"):
			if not manager.coins_changed.is_connected(_on_coins_changed):
				manager.coins_changed.connect(_on_coins_changed)
	_apply_character_perks()
	_apply_sword_visuals()
	_apply_rank_aura()
	if manager != null and manager.has_signal("trophies_changed"):
		if not manager.trophies_changed.is_connected(_on_trophies_changed):
			manager.trophies_changed.connect(_on_trophies_changed)

func _on_trophies_changed(_new_amount: int, _delta: int) -> void:
	_apply_rank_aura()

func _apply_rank_aura() -> void:
	var manager: Node = _get_game_manager()
	if manager == null or not manager.has_method("get_current_rank"):
		return
	var rank_data: Dictionary = manager.call("get_current_rank")
	var aura_color: Color = rank_data.get("color", Color(0.92, 0.78, 0.48))
	if _rank_aura_mesh == null:
		_rank_aura_mesh = MeshInstance3D.new()
		_rank_aura_mesh.name = "RankAuraRing"
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.52
		torus.outer_radius = 0.68
		torus.rings = 24
		torus.ring_segments = 16
		_rank_aura_mesh.mesh = torus
		_rank_aura_mesh.position = Vector3(0.0, 0.05, 0.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(aura_color.r, aura_color.g, aura_color.b, 0.45)
		_rank_aura_mesh.material_override = mat
		add_child(_rank_aura_mesh)
	else:
		var mat: StandardMaterial3D = _rank_aura_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(aura_color.r, aura_color.g, aura_color.b, 0.45)

func _on_coins_changed(new_coins: int) -> void:
	if _last_coins_amount >= 0 and new_coins > _last_coins_amount:
		unbanked_coins += (new_coins - _last_coins_amount)
	_last_coins_amount = new_coins
	_coins_count = new_coins
	_update_hud()

func bank_coins() -> void:
	var manager: Node = _get_game_manager()
	var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
	if unbanked_coins > 0:
		var secured: int = unbanked_coins
		unbanked_coins = 0
		if is_ru:
			show_map_message("⚜ Золото запечатано у алтаря (+%d 🪙)! Спасено от гибели!" % secured)
		else:
			show_map_message("⚜ Gold Secured at Altar (+%d 🪙)! Safe from death loss!" % secured)
	else:
		if is_ru:
			show_map_message("⚜ Всё золото уже находится в безопасности у алтаря.")
		else:
			show_map_message("⚜ All gold is already safely secured.")
	restore_energy(25.0)
	if manager != null and manager.has_method("save_game"):
		manager.call("save_game")
	_update_hud()

func _apply_sword_visuals() -> void:
	if melee_model == null:
		return
	var sword_color: Color = equipped_sword_data.get("color", Color(0.35, 0.88, 1.0))
	var glow_light: OmniLight3D = melee_model.get_node_or_null("SwordGlowLight") as OmniLight3D
	if glow_light != null:
		glow_light.light_color = sword_color
		glow_light.light_energy = 3.5

	var blade_node: MeshInstance3D = melee_model.get_node_or_null("Blade") as MeshInstance3D
	if blade_node != null:
		var mat: Material = blade_node.get_active_material(0)
		if mat is StandardMaterial3D:
			var new_mat: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			new_mat.emission = sword_color
			new_mat.albedo_color = sword_color.lerp(Color.WHITE, 0.25)
			blade_node.set_surface_override_material(0, new_mat)

func _apply_character_perks() -> void:
	if lantern == null:
		lantern = get_node_or_null("Head/Camera3D/PlayerLantern") as OmniLight3D
	if player_skin == "girl":
		# Lily: The Lightbearer - Vintage Lantern warmth & sustenance
		base_light_range = 14.0
		base_light_energy = 2.4
		if lantern != null:
			lantern.light_color = Color(1.0, 0.86, 0.62, 1.0)
			lantern.light_energy = base_light_energy
			lantern.omni_range = base_light_range
		if food_count < 2:
			food_count = 2
	else:
		# Lui: The Shadow Runner - Urban agility & stamina conservation
		sprint_speed = 7.2
		jump_velocity = 5.1
		base_light_range = 12.0
		base_light_energy = 2.1
		energy_drain_sprint = 2.2 # Lui is more stamina efficient
		if lantern != null:
			lantern.light_color = Color(0.85, 0.95, 1.0, 1.0)
			lantern.light_energy = base_light_energy
			lantern.omni_range = base_light_range

	# Passive benefits from equipped sword
	match equipped_sword_id:
		"diamond":
			base_light_range += 2.0 # Diamond radiates broad crystal brilliance (up to 16m)
		"water":
			energy_regen_rate = 0.6 # Constant passive energy restoration
		"earth":
			energy_drain_sprint *= 0.75 # Enduring stone endurance
		"wind":
			sprint_speed += 0.8 # Gale stride


const SFX_CLICK: AudioStream = preload("res://assets/sounds/ui_click.wav")

func play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if stream == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"SFX"
	p.pitch_scale = pitch_scale
	p.volume_db = volume_db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _play_ui_click() -> void:
	play_sfx(SFX_CLICK, randf_range(0.96, 1.04), -5.0)

func perform_dash() -> void:
	if is_dead or is_dashing or _dash_cooldown > 0.0 or current_energy < dash_energy_cost:
		return

	consume_energy(dash_energy_cost)
	_dash_cooldown = dash_cooldown_max
	is_dashing = true
	is_invulnerable = true
	_dash_timer = dash_duration

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_vec.length_squared() > 0.05:
		_dash_direction = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	else:
		_dash_direction = -global_transform.basis.z.normalized()

	play_sfx(SFX_DASH, randf_range(0.97, 1.04), 1.5)

	# Dynamic FOV flare
	if camera != null:
		var orig_fov: float = camera.fov
		var fov_tween: Tween = create_tween()
		fov_tween.tween_property(camera, "fov", orig_fov + 4.5, 0.08)
		fov_tween.tween_property(camera, "fov", orig_fov, 0.14)

	# Initial ghost silhouette
	_spawn_ghost_trail()

func _spawn_ghost_trail() -> void:
	if not is_inside_tree():
		return
	var trail := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = 1.7
	trail.mesh = cap

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.48, 0.62, 0.69, 0.42) # Dusty-blue ghost #7A9EB1
	mat.emission_enabled = true
	mat.emission = Color(0.66, 0.88, 0.82)
	mat.emission_energy_multiplier = 1.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail.material_override = mat

	get_parent().add_child(trail)
	trail.global_position = global_position + Vector3(0.0, 0.85, 0.0)
	trail.global_rotation = global_rotation

	var tr_tween: Tween = create_tween()
	tr_tween.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tr_tween.parallel().tween_property(trail, "scale", Vector3(1.15, 1.05, 1.15), 0.28)
	tr_tween.tween_callback(trail.queue_free)

func trigger_hitstop(duration: float = 0.04) -> void:
	if not is_inside_tree():
		return
	var orig_scale: float = Engine.time_scale
	Engine.time_scale = 0.05
	var timer: SceneTreeTimer = get_tree().create_timer(duration * 0.05, true, false, true)
	timer.timeout.connect(func() -> void:
		Engine.time_scale = orig_scale
	)

func apply_screen_shake(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)

func _process_screen_shake(delta: float) -> void:
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 4.2)
		var intensity: float = _shake_trauma * _shake_trauma
		var offset_x: float = randf_range(-1.0, 1.0) * 0.04 * intensity
		var offset_y: float = randf_range(-1.0, 1.0) * 0.04 * intensity
		if camera != null:
			camera.position = _default_cam_pos + Vector3(offset_x, offset_y, 0.0)
			camera.rotation.z = randf_range(-1.0, 1.0) * 0.02 * intensity
	elif camera != null and camera.position != _default_cam_pos:
		camera.position = _default_cam_pos
		camera.rotation.z = 0.0

func _spawn_impact_sparks(pos: Vector3, color: Color) -> void:
	if not is_inside_tree():
		return
	var sparks := CPUParticles3D.new()
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.amount = 14
	sparks.lifetime = 0.35
	sparks.direction = Vector3(0.0, 1.0, 0.0)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 5.5
	sparks.color = color
	var sph := SphereMesh.new()
	sph.radius = 0.04
	sph.height = 0.08
	sparks.mesh = sph
	get_parent().add_child(sparks)
	sparks.global_position = pos
	var timer: SceneTreeTimer = get_tree().create_timer(0.4, true, false, true)
	timer.timeout.connect(sparks.queue_free)

func _spawn_slash_arc() -> void:
	if camera == null or not is_inside_tree():
		return

	# Color matched with equipped legendary blade
	var slash_color: Color = Color(0.66, 0.95, 0.88, 0.9) # Diamond cyan default
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null and manager.has_method("get_sword_data"):
		var sword_id: String = manager.get("equipped_sword_id") if "equipped_sword_id" in manager else "diamond"
		var s_data: Dictionary = manager.call("get_sword_data", sword_id)
		slash_color = s_data.get("color", slash_color)

	var arc_root := Node3D.new()
	arc_root.name = "SwordSlashArc"
	camera.add_child(arc_root)
	arc_root.position = Vector3(0.08, -0.05, -0.75)
	arc_root.rotation_degrees = Vector3(15.0, -10.0, -35.0)

	var arc_mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.58
	torus.rings = 16
	torus.ring_segments = 8
	arc_mesh.mesh = torus

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(slash_color.r, slash_color.g, slash_color.b, 0.85)
	arc_mesh.material_override = mat
	arc_root.add_child(arc_mesh)

	arc_root.scale = Vector3(0.4, 0.4, 0.4)
	var slash_tw: Tween = create_tween()
	slash_tw.set_parallel(true)
	slash_tw.tween_property(arc_root, "scale", Vector3(1.15, 1.15, 1.15), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slash_tw.tween_property(arc_root, "rotation_degrees:z", 55.0, 0.16)
	slash_tw.tween_property(mat, "albedo_color:a", 0.0, 0.16)
	slash_tw.chain().tween_callback(arc_root.queue_free)

var _hud_signals_connected: bool = false

func _connect_hud_signals() -> void:
	if _hud_signals_connected:
		return
	_hud_signals_connected = true

	if restart_button != null:
		restart_button.pressed.connect(func() -> void:
			_play_ui_click()
			_on_restart_pressed()
		)
	if mouse_toggle_button != null:
		mouse_toggle_button.pressed.connect(func() -> void:
			_play_ui_click()
			toggle_mouse_mode()
		)
	if menu_button != null:
		menu_button.pressed.connect(func() -> void:
			_play_ui_click()
			_on_menu_button_pressed()
		)
	if inventory_button != null:
		inventory_button.pressed.connect(func() -> void:
			_play_ui_click()
			_on_inventory_button_pressed()
		)
	if jump_button != null:
		jump_button.button_down.connect(func() -> void: jump_requested = true)
		jump_button.button_up.connect(func() -> void: jump_requested = false)
	if eat_button != null:
		eat_button.pressed.connect(func() -> void:
			_play_ui_click()
			eat_food()
		)
	if attack_button != null:
		attack_button.pressed.connect(_attack)
	if interact_button != null:
		interact_button.pressed.connect(_try_interact)
	if map_close_button != null:
		map_close_button.pressed.connect(func() -> void:
			_play_ui_click()
			_on_map_close_pressed()
		)

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or is_dead:
		return

	if pause_panel != null and pause_panel.visible and event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if map_panel != null and map_panel.visible and event.is_action_pressed("ui_cancel"):
		_on_map_close_pressed()
		get_viewport().set_input_as_handled()
		return

	if inventory_panel != null and inventory_panel.visible and event.is_action_pressed("ui_cancel"):
		_on_inventory_button_pressed()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("mapping_toggle"):
		_toggle_map()
		get_viewport().set_input_as_handled()
		return

	# Eat Food shortcut (F key or eat_food action)
	if event.is_action_pressed("eat_food") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_F):
		eat_food()
		get_viewport().set_input_as_handled()
		return

	# Terminal / Object Interaction (E key or terminal_interact action)
	if event.is_action_pressed("terminal_interact") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_E):
		_try_interact()
		get_viewport().set_input_as_handled()
		return

	# Dash shortcut (Right mouse button, C key, Space when moving, or dash action)
	if event.is_action_pressed("dash") or (event is InputEventKey and event.pressed and (event.physical_keycode == KEY_C or (event.physical_keycode == KEY_SPACE and is_sprinting))):
		perform_dash()
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		perform_dash()
		get_viewport().set_input_as_handled()
		return

	# Mouse mode toggle (TAB, ALT, Tilde)
	if event is InputEventKey and event.pressed and (event.physical_keycode == KEY_TAB or event.physical_keycode == KEY_ALT or event.physical_keycode == KEY_QUOTELEFT):
		toggle_mouse_mode()
		get_viewport().set_input_as_handled()
		return

	# Mouse look & Weapon sway
	if event is InputEventMouseMotion:
		if _is_mouse_captured or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			rotate_y(-event.relative.x * mouse_sensitivity)
			head.rotate_x(-event.relative.y * mouse_sensitivity)
			head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
			_weapon_sway_target = Vector2(-event.relative.x * 0.0006, event.relative.y * 0.0006)
	elif event.is_action_pressed("weapon_toggle"):
		_set_weapon(1 - weapon_mode)
	elif event.is_action_pressed("attack"):
		_attack()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_weapon(1 - weapon_mode)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not _is_mouse_captured:
				# Click on 3D game screen recaptures mouse and swings weapon
				_is_mouse_captured = true
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				_update_mouse_hint()
			_attack()

func _physics_process(delta: float) -> void:
	if is_dead or (inventory_panel != null and inventory_panel.visible) or (map_panel != null and map_panel.visible) or (pause_panel != null and pause_panel.visible):
		return

	level_elapsed_time += delta
	if _rank_aura_mesh != null:
		_rank_aura_mesh.rotate_y(delta * 0.75)

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)

	# Handle active dash physics
	if is_dashing:
		_dash_timer -= delta
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
		_ghost_timer += delta
		if _ghost_timer >= 0.05:
			_ghost_timer = 0.0
			_spawn_ghost_trail()
		move_and_slide()
		if _dash_timer <= 0.0:
			is_dashing = false
			is_invulnerable = false
		_process_screen_shake(delta)
		return

	# Check sprint state - cannot sprint when stamina is exhausted
	var sprint_intent: bool = Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)
	is_sprinting = sprint_intent and current_energy > 1.0

	# Gravity and jumping
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0.0:
			velocity.y = 0.0
		if jump_requested or Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
			current_energy = maxf(0.0, current_energy - energy_drain_jump)
		jump_requested = false

	# Movement calculation
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var is_moving: bool = direction.length_squared() > 0.05
	var current_target_speed: float = sprint_speed if (is_sprinting and is_moving) else walk_speed
	var target_x: float = direction.x * current_target_speed
	var target_z: float = direction.z * current_target_speed
	var acceleration: float = ground_acceleration if is_moving else ground_friction
	if not is_on_floor():
		acceleration = ground_acceleration * 0.35

	velocity.x = move_toward(velocity.x, target_x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_z, acceleration * delta)
	move_and_slide()

	# Footstep audio on moss and stone
	if is_on_floor() and is_moving and not is_dashing:
		_step_timer += delta * (sprint_speed if is_sprinting else walk_speed)
		if _step_timer >= 2.2:
			_step_timer = 0.0
			_step_toggle = not _step_toggle
			var step_sfx: AudioStream = SFX_STEP_1 if _step_toggle else SFX_STEP_2
			play_sfx(step_sfx, randf_range(0.92, 1.08), -6.0)
	else:
		_step_timer = 0.0

	# Drain/Regen energy continuously
	var drain: float = energy_drain_idle * delta
	if is_sprinting and is_moving:
		drain = energy_drain_sprint * delta
	current_energy = clampf(current_energy - drain + energy_regen_rate * delta, 0.0, max_energy)

	_process_procedural_animations(delta, direction)
	_process_screen_shake(delta)
	_update_light_and_atmosphere(delta)

func _update_light_and_atmosphere(delta: float) -> void:
	var energy_ratio: float = clampf(current_energy / max_energy, 0.0, 1.0)

	# Dynamic light radius: non-linear falloff so energy provides strong coverage above 50%
	var target_range: float = lerp(min_light_range, base_light_range, pow(energy_ratio, 0.82))
	var target_energy: float = lerp(min_light_energy, base_light_energy, pow(energy_ratio, 0.9))

	# Low-energy flicker & hesitation (< 22%)
	if energy_ratio < 0.22:
		_flicker_phase += delta * 14.0
		var flicker: float = 1.0 - (0.28 * (1.0 - energy_ratio / 0.22)) * (0.6 + 0.4 * sin(_flicker_phase))
		target_energy *= flicker
		target_range *= (0.93 + 0.07 * sin(_flicker_phase * 1.3))

	if lantern == null:
		lantern = get_node_or_null("Head/Camera3D/PlayerLantern") as OmniLight3D
	if lantern != null:
		var w_light: float = clampf(4.5 * delta, 0.0, 1.0)
		lantern.omni_range = lerp(lantern.omni_range, target_range, w_light)
		lantern.light_energy = lerp(lantern.light_energy, target_energy, w_light)

	# Dynamic WorldEnvironment fog adjustment (fog thickens as energy depletes)
	if _world_environment != null and _world_environment.environment != null:
		var env: Environment = _world_environment.environment
		if env.fog_enabled:
			var target_fog: float = lerp(_base_fog_density * 2.2, _base_fog_density, energy_ratio)
			env.fog_density = lerp(env.fog_density, target_fog, clampf(2.0 * delta, 0.0, 1.0))

	# Low energy twilight vignette overlay
	if low_energy_overlay != null:
		if energy_ratio < 0.25:
			_low_energy_pulse += delta * 3.0
			var pulse: float = 0.75 + 0.25 * sin(_low_energy_pulse)
			var target_alpha: float = (1.0 - energy_ratio / 0.25) * 0.45 * pulse
			low_energy_overlay.color = Color(0.08, 0.12, 0.20, target_alpha)
			low_energy_overlay.visible = true
		else:
			if low_energy_overlay.visible:
				low_energy_overlay.color.a = move_toward(low_energy_overlay.color.a, 0.0, delta * 1.5)
				if low_energy_overlay.color.a <= 0.01:
					low_energy_overlay.visible = false

	var display_range: float = lantern.omni_range if lantern != null else target_range
	_update_energy_hud(display_range, energy_ratio)

func _update_energy_hud(display_range: float, energy_ratio: float) -> void:
	if energy_bar != null:
		energy_bar.value = current_energy
		var fill_sb: StyleBox = energy_bar.get_theme_stylebox("fill")
		if fill_sb is StyleBoxFlat:
			var target_fill_color: Color
			if energy_ratio > 0.5:
				target_fill_color = Color(0.55, 0.76, 0.68) # Mint/sage
			elif energy_ratio > 0.25:
				target_fill_color = Color(0.91, 0.82, 0.65) # Warm sand/peach
			else:
				target_fill_color = Color(0.85, 0.45, 0.52) # Smoky rose warning
			(fill_sb as StyleBoxFlat).bg_color = target_fill_color

	if energy_label != null:
		var manager: Node = _get_game_manager()
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		if is_ru:
			energy_label.text = "⚡ ЭНЕРГИЯ: %d%%   ☀ СВЕТ: %.1fм" % [int(round(energy_ratio * 100.0)), display_range]
		else:
			energy_label.text = "⚡ ENERGY: %d%%   ☀ LIGHT: %.1fm" % [int(round(energy_ratio * 100.0)), display_range]

		if energy_ratio > 0.5:
			energy_label.modulate = Color(0.72, 0.90, 0.80)
		elif energy_ratio > 0.25:
			energy_label.modulate = Color(0.95, 0.84, 0.68)
		else:
			energy_label.modulate = Color(0.95, 0.48, 0.55)

func _process_procedural_animations(delta: float, direction: Vector3) -> void:
	# Head bobbing & Idle breathing
	var speed_2d: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and speed_2d > 0.2:
		var freq: float = 14.0 if is_sprinting else 9.0
		var amp_y: float = 0.05 if is_sprinting else 0.028
		var amp_x: float = 0.035 if is_sprinting else 0.018
		_bob_timer += delta * freq
		if camera != null:
			camera.position.y = _default_cam_pos.y + sin(_bob_timer) * amp_y
			camera.position.x = _default_cam_pos.x + cos(_bob_timer * 0.5) * amp_x
	else:
		_bob_timer = 0.0
		_idle_breath_timer += delta * 2.2
		if camera != null:
			var breath_offset: float = sin(_idle_breath_timer) * 0.012
			camera.position = camera.position.lerp(_default_cam_pos + Vector3(0.0, breath_offset, 0.0), 8.0 * delta)

	# Weapon sway & Idle breathing
	if weapon_holder != null and (_attack_tween == null or not _attack_tween.is_running()):
		_weapon_sway_target = _weapon_sway_target.lerp(Vector2.ZERO, 6.0 * delta)
		var breath_w_offset: float = sin(_idle_breath_timer * 1.1) * 0.008
		var target_pos: Vector3 = _default_weapon_pos + Vector3(_weapon_sway_target.x, _weapon_sway_target.y + breath_w_offset, 0.0)
		weapon_holder.position = weapon_holder.position.lerp(target_pos, 8.0 * delta)
		weapon_holder.rotation = weapon_holder.rotation.lerp(_default_weapon_rot, 8.0 * delta)

func _attack() -> void:
	if attack_cooldown > 0.0 or is_dead:
		return

	if weapon_mode == 0:
		_attack_melee()
	else:
		_attack_pistol()

func _attack_melee() -> void:
	attack_cooldown = 0.42
	current_energy = maxf(0.0, current_energy - energy_drain_attack)
	play_sfx(SFX_SWING, randf_range(0.96, 1.05), 1.0)
	_spawn_slash_arc()

	# Melee slash animation on weapon_holder
	if weapon_holder != null:
		if _attack_tween != null and _attack_tween.is_running():
			_attack_tween.kill()
		_attack_tween = create_tween()
		# Wind back slightly
		_attack_tween.tween_property(weapon_holder, "rotation", _default_weapon_rot + Vector3(0.2, -0.3, 0.4), 0.08)
		# Powerful slash across screen
		_attack_tween.tween_property(weapon_holder, "rotation", _default_weapon_rot + Vector3(-0.6, 0.5, -0.6), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# Return to rest
		_attack_tween.tween_property(weapon_holder, "rotation", _default_weapon_rot, 0.22)

	# Hit detection: Raycast + Proximity check on enemies & destructibles
	var hit: bool = false
	var hit_pos: Vector3 = global_position - global_transform.basis.z * 1.8
	attack_ray.target_position = Vector3(0.0, 0.0, -melee_range)
	attack_ray.force_raycast_update()
	if attack_ray.is_colliding():
		var target: Object = attack_ray.get_collider()
		hit_pos = attack_ray.get_collision_point()
		if target != null and target.has_method("take_damage"):
			target.call("take_damage", melee_damage)
			hit = true

	# Proximity check if raycast missed slightly
	if not hit:
		var potential_targets: Array[Node] = get_tree().get_nodes_in_group("enemies")
		potential_targets.append_array(get_tree().get_nodes_in_group("destructibles"))
		for t: Node in potential_targets:
			if t is Node3D:
				var to_t: Vector3 = (t as Node3D).global_position - global_position
				if to_t.length() <= melee_range * 1.25:
					var forward: Vector3 = -global_transform.basis.z
					if forward.dot(to_t.normalized()) > 0.35:
						if t.has_method("take_damage"):
							hit_pos = (t as Node3D).global_position
							t.call("take_damage", melee_damage)
							hit = true
							break

	if hit:
		play_sfx(SFX_HIT, randf_range(0.96, 1.06), 2.0)
		trigger_hitstop(0.04)
		apply_screen_shake(0.35)
		_spawn_impact_sparks(hit_pos, Color(1.0, 0.95, 0.65)) # Brilliant white-gold impact sparks
		_flash_crosshair(Color(1.0, 0.9, 0.4))

func _attack_pistol() -> void:
	attack_cooldown = 0.24
	var damage: float = pistol_damage + pistol_bonus_damage
	# Pistol Recoil animation
	if weapon_holder != null:
		if _attack_tween != null and _attack_tween.is_running():
			_attack_tween.kill()
		_attack_tween = create_tween()
		_attack_tween.tween_property(weapon_holder, "position", _default_weapon_pos + Vector3(0.0, 0.04, 0.09), 0.05)
		_attack_tween.tween_property(weapon_holder, "rotation", _default_weapon_rot + Vector3(0.2, 0.0, 0.0), 0.05)
		_attack_tween.tween_property(weapon_holder, "position", _default_weapon_pos, 0.14)
		_attack_tween.tween_property(weapon_holder, "rotation", _default_weapon_rot, 0.14)

	# Raycast hit
	attack_ray.target_position = Vector3(0.0, 0.0, -50.0)
	attack_ray.force_raycast_update()
	if attack_ray.is_colliding():
		var target: Object = attack_ray.get_collider()
		if target != null and target.has_method("take_damage"):
			target.call("take_damage", damage)
			play_sfx(SFX_HIT, randf_range(1.05, 1.15), 1.0)
			trigger_hitstop(0.03)
			apply_screen_shake(0.25)
			_flash_crosshair(Color(1.0, 0.3, 0.3))

func _flash_crosshair(flash_color: Color) -> void:
	if crosshair != null:
		crosshair.color = flash_color
		crosshair.scale = Vector2(1.5, 1.5)
		var cross_tween: Tween = create_tween()
		cross_tween.tween_interval(0.12)
		cross_tween.tween_property(crosshair, "color", Color.WHITE, 0.08)
		cross_tween.parallel().tween_property(crosshair, "scale", Vector2.ONE, 0.08)

func _try_interact() -> void:
	attack_ray.target_position = Vector3(0.0, 0.0, -3.2)
	attack_ray.force_raycast_update()
	if attack_ray.is_colliding():
		var target: Object = attack_ray.get_collider()
		if target != null and target.has_method("interact"):
			target.call("interact", self)
			return

	# Proximity fallback check for nearby interactable nodes
	var interactables: Array[Node] = get_tree().get_nodes_in_group("interactable")
	var closest_node: Node = null
	var closest_dist: float = 3.0
	for item: Node in interactables:
		if item is Node3D and is_instance_valid(item):
			var dist: float = global_position.distance_to((item as Node3D).global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest_node = item
	if closest_node != null and closest_node.has_method("interact"):
		closest_node.call("interact", self)

func add_food(amount: int = 1) -> void:
	food_count += amount
	var manager: Node = _get_game_manager()
	if manager != null:
		manager.set("food_count", food_count)
		manager.call("save_game")
	show_map_message("+%d Ration Collected! [F] to Eat" % amount)
	_update_hud()

func eat_food() -> void:
	if is_dead:
		return

	if food_count <= 0:
		show_map_message("No food! Find rations [F] in the maze.")
		return

	if current_hp >= max_hp and current_energy >= max_energy - 1.0:
		show_map_message("Health & Energy already full!")
		return

	food_count -= 1
	var manager: Node = _get_game_manager()
	if manager != null:
		manager.set("food_count", food_count)
		manager.call("save_game")

	play_sfx(SFX_FOOD, 1.0, 2.0)
	heal(35.0)
	restore_energy(50.0)
	var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
	if is_ru:
		show_map_message("Пайок съеден! +35 ОЗ и +50 Энергии! (Осталось: %d)" % food_count)
	else:
		show_map_message("Ate Ration! +35 HP & +50 Energy! (%d left)" % food_count)
	_flash_overlay(Color(0.2, 1.0, 0.35, 0.35))
	_update_hud()

func restore_energy(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var old_energy: float = current_energy
	current_energy = minf(max_energy, current_energy + amount)
	if current_energy - old_energy >= 8.0:
		play_sfx(SFX_ENERGY, randf_range(0.97, 1.03), 1.0)
		_flash_overlay(Color(0.3, 0.85, 1.0, 0.22))
	_update_hud()

func consume_energy(amount: float) -> bool:
	if current_energy >= amount:
		current_energy -= amount
		_update_hud()
		return true
	return false

func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	if is_invulnerable:
		var manager: Node = _get_game_manager()
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		show_map_message("✨ Уклонение рывком!" if is_ru else "✨ Dash Dodge!")
		return

	var damage_points: int = int(ceil(amount))
	current_hp = maxi(0, current_hp - damage_points)
	apply_screen_shake(0.55)
	_update_hud()
	_flash_overlay(Color(1.0, 0.1, 0.1, 0.45))

	if current_hp <= 0:
		_die()

func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var healing_points: int = int(ceil(amount))
	current_hp = mini(max_hp, current_hp + healing_points)
	_update_hud()

func _flash_overlay(flash_color: Color) -> void:
	if damage_overlay != null:
		damage_overlay.color = flash_color
		damage_overlay.visible = true
		if _overlay_tween != null and _overlay_tween.is_running():
			_overlay_tween.kill()
		_overlay_tween = create_tween()
		_overlay_tween.tween_property(damage_overlay, "color:a", 0.0, 0.3)
		_overlay_tween.tween_callback(func() -> void: damage_overlay.visible = false)

func _update_hud() -> void:
	var manager: Node = _get_game_manager()
	var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")

	if hp_label != null:
		var hero_tag: String = "[ LILY ]" if player_skin == "girl" else "[ LUI ]"
		hp_label.text = "%s  HP: %d/%d" % [hero_tag, current_hp, max_hp]
	if hearts_label != null:
		var total_hearts: int = ceili(float(max_hp) / 10.0)
		var remaining_hearts: int = ceili(float(current_hp) / 10.0)
		var hearts_text: String = ""
		for heart_index: int in range(total_hearts):
			hearts_text += "♥ " if heart_index < remaining_hearts else "♡ "
		hearts_label.text = hearts_text.strip_edges()
	if food_label != null:
		food_label.text = ("🍞 Пайки: x%d [F - Съесть]" % food_count) if is_ru else ("🍞 [F] Rations: x%d (Eat)" % food_count)
	if coins_label != null:
		var c: int = int(manager.get("coins")) if manager != null else _coins_count
		if unbanked_coins > 0:
			coins_label.text = ("🪙 Монеты: %d (+%d*)" % [c, unbanked_coins]) if is_ru else ("🪙 Gold: %d (+%d*)" % [c, unbanked_coins])
		else:
			coins_label.text = ("🪙 Монеты: %d" % c) if is_ru else ("🪙 Gold: %d" % c)
	if fragments_label != null:
		fragments_label.text = ("🧩 Фрагменты: %d / 5" % map_fragments) if is_ru else ("🧩 Map Fragments: %d / 5" % map_fragments)
	if energy_bar != null:
		energy_bar.value = current_energy
	if menu_button != null:
		menu_button.text = "Меню [Esc]" if is_ru else "Menu [Esc]"

func _set_weapon(mode: int) -> void:
	weapon_mode = clampi(mode, 0, 1)
	_update_weapon()

func _update_weapon() -> void:
	if melee_model != null:
		melee_model.visible = (weapon_mode == 0)
	if pistol_model != null:
		pistol_model.visible = (weapon_mode == 1)
	if weapon_label != null:
		var s_name: String = str(equipped_sword_data.get("name_en", "Melee"))
		var manager: Node = _get_game_manager()
		if manager != null and str(manager.get("language")) == "RU":
			s_name = str(equipped_sword_data.get("name_ru", "Меч"))
		weapon_label.text = ("Weapon: %s [Q]" % s_name) if weapon_mode == 0 else "Weapon: Pistol [Q]"

func collect_map_fragment(fragment_id: int) -> void:
	if fragment_id < 1 or fragment_id > 5 or _unlocked_fragment_ids.has(fragment_id):
		return
	_unlocked_fragment_ids.append(fragment_id)
	map_fragments = _unlocked_fragment_ids.size()
	_unlocked_fragment_ids.sort()
	_update_fragment_hud()
	map_fragment_changed.emit(map_fragments)

func _update_fragment_hud() -> void:
	if fragments_label != null:
		fragments_label.text = "Map Fragments: %d / 5" % map_fragments

func show_map_message(message: String) -> void:
	if map_message_label == null or not is_inside_tree():
		return
	map_message_label.text = message
	map_message_label.visible = true
	var message_tween: Tween = create_tween()
	message_tween.tween_interval(2.5)
	message_tween.tween_property(map_message_label, "modulate:a", 0.0, 0.4)
	message_tween.tween_callback(func() -> void:
		map_message_label.visible = false
		map_message_label.modulate.a = 1.0
	)

func _update_inventory() -> void:
	if inventory_label != null:
		if inventory_items.is_empty():
			inventory_label.text = "Rations: %d\nFound items will appear here." % food_count
		else:
			inventory_label.text = "Rations: %d\nYour items:\n• %s" % [food_count, "\n• ".join(inventory_items)]

var _is_mouse_captured: bool = true

func toggle_mouse_mode() -> void:
	if is_dead:
		_is_mouse_captured = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_update_mouse_hint()
		return
	_is_mouse_captured = not _is_mouse_captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _is_mouse_captured else Input.MOUSE_MODE_VISIBLE
	_update_mouse_hint()

func _update_mouse_hint() -> void:
	if mouse_toggle_button == null:
		return
	var gm: Node = _get_game_manager()
	var is_ru: bool = (gm == null or str(gm.get("language")) == "RU")
	if _is_mouse_captured:
		mouse_toggle_button.text = "[TAB] Мышь: Обзор" if is_ru else "[TAB] Mouse: Look"
	else:
		mouse_toggle_button.text = "[TAB] Мышь: Курсор" if is_ru else "[TAB] Mouse: Cursor"

func _on_menu_button_pressed() -> void:
	_toggle_pause_menu()

func _on_map_close_pressed() -> void:
	if map_panel != null:
		map_panel.visible = false
	_is_mouse_captured = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_mouse_hint()

func _toggle_map() -> void:
	if is_dead or (inventory_panel != null and inventory_panel.visible) or (pause_panel != null and pause_panel.visible):
		return
	if map_panel != null:
		map_panel.visible = not map_panel.visible
		if map_panel.visible:
			velocity = Vector3.ZERO
			_is_mouse_captured = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			_is_mouse_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_update_mouse_hint()

func _toggle_inventory() -> void:
	if is_dead or (pause_panel != null and pause_panel.visible):
		return
	if inventory_panel != null:
		inventory_panel.visible = not inventory_panel.visible
		if inventory_panel.visible:
			velocity = Vector3.ZERO
			_is_mouse_captured = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			_is_mouse_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_update_mouse_hint()

func _on_inventory_button_pressed() -> void:
	if inventory_panel != null:
		inventory_panel.visible = false
	_is_mouse_captured = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_mouse_hint()

func _setup_autosave_indicator() -> void:
	if not has_node("HUD"):
		return
	_autosave_indicator = PanelContainer.new()
	_autosave_indicator.name = "AutosaveIndicator"
	_autosave_indicator.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_autosave_indicator.offset_left = -170.0
	_autosave_indicator.offset_top = -40.0
	_autosave_indicator.offset_right = -16.0
	_autosave_indicator.offset_bottom = -12.0
	_autosave_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autosave_indicator.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.16, 0.15, 0.90) # Conifer-teal translucent
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.95, 0.82, 0.55, 0.7) # Pastel gold
	_autosave_indicator.add_theme_stylebox_override("panel", style)

	_autosave_label = Label.new()
	_autosave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_autosave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_autosave_label.add_theme_font_size_override("font_size", 12)
	_autosave_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.65, 0.95))
	_autosave_label.text = "✦ Сохранено"
	_autosave_indicator.add_child(_autosave_label)

	$HUD.add_child(_autosave_indicator)

	var gm: Node = _get_game_manager()
	if gm != null and gm.has_signal("autosave_triggered"):
		gm.connect("autosave_triggered", _on_autosave_triggered)

func _on_autosave_triggered() -> void:
	if _autosave_indicator == null or not is_inside_tree():
		return
	var gm: Node = _get_game_manager()
	var is_ru: bool = (gm == null or str(gm.get("language")) == "RU")
	if _autosave_label != null:
		_autosave_label.text = "✦ Автосохранение..." if is_ru else "✦ Autosaving..."
	if _autosave_tween != null and _autosave_tween.is_valid():
		_autosave_tween.kill()
	_autosave_tween = create_tween()
	_autosave_tween.tween_property(_autosave_indicator, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_autosave_tween.tween_interval(0.8)
	_autosave_tween.tween_callback(func() -> void:
		if _autosave_label != null:
			_autosave_label.text = "✦ Сохранено" if is_ru else "✦ Saved"
	)
	_autosave_tween.tween_interval(0.5)
	_autosave_tween.tween_property(_autosave_indicator, "modulate:a", 0.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _setup_pause_panel() -> void:
	if not has_node("HUD"):
		return
	pause_panel = PanelContainer.new()
	pause_panel.name = "PauseSettingsPanel"
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -210.0
	pause_panel.offset_top = -230.0
	pause_panel.offset_right = 210.0
	pause_panel.offset_bottom = 230.0
	pause_panel.visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.14, 0.95)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.48, 0.68, 0.60, 0.8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	style.shadow_size = 12
	pause_panel.add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	pause_panel.add_child(vbox)

	pause_title_label = Label.new()
	pause_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title_label.add_theme_font_size_override("font_size", 16)
	pause_title_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.65, 1.0))
	pause_title_label.text = "ПАУЗА И НАСТРОЙКИ"
	vbox.add_child(pause_title_label)

	pause_inventory_summary = Label.new()
	pause_inventory_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_inventory_summary.add_theme_font_size_override("font_size", 11)
	pause_inventory_summary.add_theme_color_override("font_color", Color(0.72, 0.85, 0.80, 0.9))
	vbox.add_child(pause_inventory_summary)

	# Music row
	var music_box: VBoxContainer = VBoxContainer.new()
	music_box.add_theme_constant_override("separation", 2)
	var m_lbl: Label = Label.new()
	m_lbl.name = "MusicLbl"
	m_lbl.add_theme_font_size_override("font_size", 11)
	m_lbl.text = "МУЗЫКА"
	music_box.add_child(m_lbl)
	var m_row: HBoxContainer = HBoxContainer.new()
	pause_music_slider = HSlider.new()
	pause_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_music_slider.max_value = 1.0
	pause_music_slider.step = 0.01
	m_row.add_child(pause_music_slider)
	pause_music_label = Label.new()
	pause_music_label.custom_minimum_size = Vector2(45, 0)
	pause_music_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pause_music_label.add_theme_font_size_override("font_size", 11)
	pause_music_label.text = "80%"
	m_row.add_child(pause_music_label)
	music_box.add_child(m_row)
	vbox.add_child(music_box)

	# SFX row
	var sfx_box: VBoxContainer = VBoxContainer.new()
	sfx_box.add_theme_constant_override("separation", 2)
	var s_lbl: Label = Label.new()
	s_lbl.name = "SfxLbl"
	s_lbl.add_theme_font_size_override("font_size", 11)
	s_lbl.text = "ЗВУКИ (SFX)"
	sfx_box.add_child(s_lbl)
	var s_row: HBoxContainer = HBoxContainer.new()
	pause_sfx_slider = HSlider.new()
	pause_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_sfx_slider.max_value = 1.0
	pause_sfx_slider.step = 0.01
	s_row.add_child(pause_sfx_slider)
	pause_sfx_label = Label.new()
	pause_sfx_label.custom_minimum_size = Vector2(45, 0)
	pause_sfx_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pause_sfx_label.add_theme_font_size_override("font_size", 11)
	pause_sfx_label.text = "100%"
	s_row.add_child(pause_sfx_label)
	sfx_box.add_child(s_row)
	vbox.add_child(sfx_box)

	# Buttons
	pause_fullscreen_btn = Button.new()
	pause_fullscreen_btn.add_theme_font_size_override("font_size", 11)
	pause_fullscreen_btn.custom_minimum_size = Vector2(0, 32)
	vbox.add_child(pause_fullscreen_btn)

	pause_vsync_btn = Button.new()
	pause_vsync_btn.add_theme_font_size_override("font_size", 11)
	pause_vsync_btn.custom_minimum_size = Vector2(0, 32)
	vbox.add_child(pause_vsync_btn)

	pause_lang_btn = Button.new()
	pause_lang_btn.add_theme_font_size_override("font_size", 11)
	pause_lang_btn.custom_minimum_size = Vector2(0, 32)
	vbox.add_child(pause_lang_btn)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	pause_resume_btn = Button.new()
	pause_resume_btn.add_theme_font_size_override("font_size", 12)
	pause_resume_btn.custom_minimum_size = Vector2(0, 36)
	vbox.add_child(pause_resume_btn)

	pause_quit_btn = Button.new()
	pause_quit_btn.add_theme_font_size_override("font_size", 12)
	pause_quit_btn.custom_minimum_size = Vector2(0, 36)
	vbox.add_child(pause_quit_btn)

	$HUD.add_child(pause_panel)

	# Signal connections
	pause_music_slider.value_changed.connect(func(val: float) -> void:
		var gm: Node = _get_game_manager()
		if gm != null:
			gm.call("set_music_volume", val)
		if pause_music_label != null:
			pause_music_label.text = "%d%%" % int(round(val * 100.0))
	)

	pause_sfx_slider.value_changed.connect(func(val: float) -> void:
		var gm: Node = _get_game_manager()
		if gm != null:
			gm.call("set_sfx_volume", val)
		if pause_sfx_label != null:
			pause_sfx_label.text = "%d%%" % int(round(val * 100.0))
		_play_ui_click()
	)

	pause_fullscreen_btn.pressed.connect(func() -> void:
		_play_ui_click()
		var gm: Node = _get_game_manager()
		if gm != null:
			var cur: bool = bool(gm.get("fullscreen"))
			gm.call("set_fullscreen", not cur)
		_refresh_pause_panel_ui()
	)

	pause_vsync_btn.pressed.connect(func() -> void:
		_play_ui_click()
		var gm: Node = _get_game_manager()
		if gm != null:
			var cur: bool = bool(gm.get("vsync"))
			gm.call("set_vsync", not cur)
		_refresh_pause_panel_ui()
	)

	pause_lang_btn.pressed.connect(func() -> void:
		_play_ui_click()
		var gm: Node = _get_game_manager()
		if gm != null:
			var cur: String = str(gm.get("language"))
			gm.set("language", "RU" if cur == "EN" else "EN")
			gm.call("save_game")
			if gm.has_signal("language_changed"):
				gm.emit_signal("language_changed", gm.get("language"))
		_refresh_pause_panel_ui()
		_update_hud()
	)

	pause_resume_btn.pressed.connect(func() -> void:
		_play_ui_click()
		_toggle_pause_menu()
	)

	pause_quit_btn.pressed.connect(func() -> void:
		_play_ui_click()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var gm: Node = _get_game_manager()
		if gm != null:
			gm.call("save_game")
		get_tree().change_scene_to_file("res://MainMenu.tscn")
	)

func _refresh_pause_panel_ui() -> void:
	if pause_panel == null:
		return
	var gm: Node = _get_game_manager()
	var is_ru: bool = (gm == null or str(gm.get("language")) == "RU")
	var m_vol: float = float(gm.get("music_volume")) if gm != null else 0.8
	var s_vol: float = float(gm.get("sfx_volume")) if gm != null else 1.0
	var fs: bool = bool(gm.get("fullscreen")) if gm != null else false
	var vs: bool = bool(gm.get("vsync")) if gm != null else true

	if pause_title_label != null:
		pause_title_label.text = "ПАУЗА И НАСТРОЙКИ" if is_ru else "PAUSE & SETTINGS"
	if pause_inventory_summary != null:
		var hero: String = "Лилия" if player_skin == "girl" else "Луи"
		var cur_c: int = int(gm.get("coins")) if gm != null else _coins_count
		pause_inventory_summary.text = ("Персонаж: %s • Пайки: x%d • Монеты: %d" % [hero, food_count, cur_c]) if is_ru else ("Hero: %s • Rations: x%d • Gold: %d" % [hero, food_count, cur_c])

	if pause_music_slider != null:
		pause_music_slider.value = m_vol
	if pause_music_label != null:
		pause_music_label.text = "%d%%" % int(round(m_vol * 100.0))
	if pause_sfx_slider != null:
		pause_sfx_slider.value = s_vol
	if pause_sfx_label != null:
		pause_sfx_label.text = "%d%%" % int(round(s_vol * 100.0))

	if pause_fullscreen_btn != null:
		pause_fullscreen_btn.text = ("ПОЛНОЭКРАННЫЙ: %s" % ("ВКЛ" if fs else "ВЫКЛ")) if is_ru else ("FULLSCREEN: %s" % ("ON" if fs else "OFF"))
	if pause_vsync_btn != null:
		pause_vsync_btn.text = ("V-SYNC: %s" % ("ВКЛ" if vs else "ВЫКЛ")) if is_ru else ("V-SYNC: %s" % ("ON" if vs else "OFF"))
	if pause_lang_btn != null:
		pause_lang_btn.text = ("ЯЗЫК: РУССКИЙ" if is_ru else "LANGUAGE: ENGLISH")
	if pause_resume_btn != null:
		pause_resume_btn.text = "ПРОДОЛЖИТЬ" if is_ru else "RESUME"
	if pause_quit_btn != null:
		pause_quit_btn.text = "СОХРАНИТЬ И ВЫЙТИ В МЕНЮ" if is_ru else "SAVE & QUIT TO MENU"

func _toggle_pause_menu() -> void:
	if is_dead:
		return
	if map_panel != null and map_panel.visible:
		map_panel.visible = false
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.visible = false

	if pause_panel != null:
		pause_panel.visible = not pause_panel.visible
		if pause_panel.visible:
			velocity = Vector3.ZERO
			_is_mouse_captured = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_refresh_pause_panel_ui()
		else:
			_is_mouse_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_update_mouse_hint()

func _die() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	_is_mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_mouse_hint()
	var manager: Node = _get_game_manager()
	var lost_coins: int = 0
	if unbanked_coins > 0 and manager != null:
		lost_coins = int(float(unbanked_coins) * 0.5)
		var cur: int = int(manager.get("coins"))
		var remaining: int = maxi(0, cur - lost_coins)
		manager.set("coins", remaining)
		_coins_count = remaining
		_last_coins_amount = remaining
		unbanked_coins = 0

	# Risk penalty at 300+ trophies: death subtracts -6 trophies
	var lost_trophies: int = 0
	if manager != null and manager.has_method("add_trophies"):
		var cur_trophies: int = int(manager.get("trophies"))
		if cur_trophies >= 300:
			lost_trophies = 6
			manager.call("add_trophies", -lost_trophies)

	if manager != null and manager.has_method("save_game"):
		manager.call("save_game")

	if game_over_panel != null:
		var label: Label = game_over_panel.get_node_or_null("GameOverLabel") as Label
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		if label != null:
			var death_text: String = ""
			if lost_coins > 0:
				death_text = ("ВЫ ПОГИБЛИ\nПотеряно несохраненное золото: -%d 🪙" % lost_coins) if is_ru else ("YOU DIED\nLost Unsaved Gold: -%d 🪙" % lost_coins)
			else:
				death_text = "ВЫ ПОГИБЛИ\n(Золото спасено у алтаря)" if is_ru else "YOU DIED\n(Gold Secured at Altar)"
			if lost_trophies > 0:
				death_text += ("\nШтраф риска (ранг 300+): -%d 🏆" % lost_trophies) if is_ru else ("\nRisk Penalty (Rank 300+): -%d 🏆" % lost_trophies)
			label.text = death_text
		game_over_panel.visible = true

func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()

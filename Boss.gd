extends CharacterBody3D
class_name Boss

## Boss encounter at the end of the maze. Features heavy melee slam, charge attack, and phase transition.

enum BossState { SLEEP, PATROL, CHASE, SLAM, CHARGE, HURT, DEAD }

@export var max_hp: float = 450.0
@export var speed: float = 1.8
@export var charge_speed: float = 4.8
@export var slam_damage: float = 45.0
@export var slam_range: float = 3.8
@export var detection_range: float = 14.0
@export var gravity: float = 9.8

var current_hp: float = 450.0
var current_state: BossState = BossState.SLEEP
var _action_timer: float = 0.0
var _charge_timer: float = 0.0
var _walk_cycle: float = 0.0
var _prev_swing: float = 0.0
var _enraged: bool = false
var _player: Node3D = null

const SFX_GIANT_STEP: AudioStream = preload("res://assets/sounds/sfx_giant_step.wav")
var _stomp_player: AudioStreamPlayer3D

# Node references
@onready var visual_root: Node3D = $VisualRoot
@onready var body_mesh: MeshInstance3D = $VisualRoot/Body
@onready var head_mesh: MeshInstance3D = $VisualRoot/Head
@onready var arm_left: Node3D = $VisualRoot/ArmLeft
@onready var arm_right: Node3D = $VisualRoot/ArmRight
@onready var leg_left: Node3D = $VisualRoot/LegLeft
@onready var leg_right: Node3D = $VisualRoot/LegRight
@onready var weapon_mesh: MeshInstance3D = $VisualRoot/ArmRight/Weapon
@onready var hp_label: Label3D = $BossTitleLabel
@onready var alert_label: Label3D = $AlertLabel

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	current_hp = max_hp
	_update_hp_display()
	_find_player()

	_stomp_player = AudioStreamPlayer3D.new()
	_stomp_player.name = "GiantStepAudio"
	_stomp_player.stream = SFX_GIANT_STEP
	_stomp_player.bus = &"SFX"
	_stomp_player.max_distance = 26.0
	_stomp_player.unit_size = 4.0
	_stomp_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_stomp_player.volume_db = 1.5
	add_child(_stomp_player)

	# Golem scale: Imposing ancient giant golem
	if visual_root != null:
		visual_root.scale = Vector3(1.65, 1.65, 1.65)
	var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col_shape != null and col_shape.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = col_shape.shape as CapsuleShape3D
		cap.radius = 1.35

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _physics_process(delta: float) -> void:
	if current_state == BossState.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if _player == null or not is_instance_valid(_player):
		_find_player()

	_action_timer = maxf(0.0, _action_timer - delta)

	match current_state:
		BossState.SLEEP:
			if _player != null and global_position.distance_to(_player.global_position) <= detection_range:
				_wake_up()
		BossState.CHASE:
			_process_chase(delta)
		BossState.SLAM:
			_process_slam(delta)
		BossState.CHARGE:
			_process_charge(delta)
		BossState.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if _action_timer <= 0.0:
				current_state = BossState.CHASE

	move_and_slide()
	_animate_limbs(delta)

func _wake_up() -> void:
	current_state = BossState.CHASE
	alert_label.text = "ROAARR!"
	alert_label.visible = true
	var alert_tween: Tween = create_tween()
	alert_tween.tween_property(alert_label, "scale", Vector3(1.6, 1.6, 1.6), 0.3)
	alert_tween.tween_property(alert_label, "scale", Vector3.ONE, 0.2)
	alert_tween.tween_interval(1.5)
	alert_tween.tween_callback(func() -> void: alert_label.visible = false)

func _process_chase(delta: float) -> void:
	if _player == null:
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	# Face player smoothly
	var target_angle: float = atan2(-to_player.x, -to_player.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 6.0 * delta)

	if dist <= slam_range and _action_timer <= 0.0:
		_execute_slam()
		return

	# Randomly charge if player is far away in enraged phase
	if _enraged and dist > 5.0 and _action_timer <= 0.0 and randf() < 0.4:
		_execute_charge(to_player.normalized())
		return

	var move_dir: Vector3 = to_player.normalized()
	velocity.x = move_dir.x * (speed * 1.3 if _enraged else speed)
	velocity.z = move_dir.z * (speed * 1.3 if _enraged else speed)

func _execute_slam() -> void:
	current_state = BossState.SLAM
	velocity.x = 0.0
	velocity.z = 0.0
	_action_timer = 2.0

	# AOE ground telegraph indicator mesh: 1-second pink warning circle
	var aoe_indicator := MeshInstance3D.new()
	aoe_indicator.name = "SlamTelegraph"
	var disk := CylinderMesh.new()
	disk.top_radius = slam_range * 1.35
	disk.bottom_radius = slam_range * 1.35
	disk.height = 0.03
	aoe_indicator.mesh = disk
	var disk_mat := StandardMaterial3D.new()
	disk_mat.albedo_color = Color(0.851, 0.541, 0.612, 0.55) # Pastel pink #D98A9C
	disk_mat.emission_enabled = true
	disk_mat.emission = Color(0.95, 0.45, 0.65) # Luminous pink warning
	disk_mat.emission_energy_multiplier = 3.2
	disk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aoe_indicator.material_override = disk_mat
	aoe_indicator.position = Vector3(0.0, 0.04, 0.0)
	aoe_indicator.scale = Vector3(0.05, 1.0, 0.05)
	add_child(aoe_indicator)

	# Heavy Slam Animation with exactly 1.0-second pink warning circle
	var slam_tween: Tween = create_tween()
	# Raise both arms high & expand 1.0s pink warning circle
	slam_tween.set_parallel(true)
	slam_tween.tween_property(arm_left, "rotation:x", -PI * 0.85, 1.0)
	slam_tween.tween_property(arm_right, "rotation:x", -PI * 0.85, 1.0)
	slam_tween.tween_property(aoe_indicator, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Slam down hard after exactly 1.0s warning
	slam_tween.chain().set_parallel(true)
	slam_tween.tween_property(arm_left, "rotation:x", PI * 0.38, 0.16).set_trans(Tween.TRANS_QUAD)
	slam_tween.tween_property(arm_right, "rotation:x", PI * 0.38, 0.16).set_trans(Tween.TRANS_QUAD)
	slam_tween.chain().tween_callback(func() -> void:
		_on_slam_hit()
		disk_mat.albedo_color = Color(1.0, 0.95, 0.6, 0.9) # Bright gold/white impact shockwave
	)
	# Dissolve telegraph
	slam_tween.chain().tween_property(aoe_indicator, "scale", Vector3(1.25, 1.0, 1.25), 0.14)
	slam_tween.chain().tween_property(disk_mat, "albedo_color:a", 0.0, 0.15)
	slam_tween.chain().tween_callback(aoe_indicator.queue_free)
	# Return to idle
	slam_tween.chain().set_parallel(true)
	slam_tween.tween_property(arm_left, "rotation:x", 0.0, 0.35)
	slam_tween.tween_property(arm_right, "rotation:x", 0.0, 0.35)
	slam_tween.chain().tween_callback(func() -> void: current_state = BossState.CHASE)

func _on_slam_hit() -> void:
	if _player != null and global_position.distance_to(_player.global_position) <= slam_range * 1.25:
		if _player.has_method("take_damage"):
			_player.call("take_damage", slam_damage)

func _execute_charge(dir: Vector3) -> void:
	current_state = BossState.CHARGE
	_charge_timer = 1.0
	_action_timer = 3.5
	velocity.x = dir.x * charge_speed
	velocity.z = dir.z * charge_speed

func _process_charge(delta: float) -> void:
	_charge_timer -= delta
	if _player != null and global_position.distance_to(_player.global_position) <= 2.2:
		if _player.has_method("take_damage"):
			_player.call("take_damage", slam_damage * 0.75)
		_charge_timer = 0.0

	if _charge_timer <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		current_state = BossState.CHASE

func _process_slam(_delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

func _animate_limbs(delta: float) -> void:
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.1 and current_state != BossState.SLAM:
		_walk_cycle += delta * (12.0 if current_state == BossState.CHARGE else 6.0)
		var swing: float = sin(_walk_cycle) * 0.45

		# Heavy seismic stomp sound on footstep contact
		if (_prev_swing <= 0.0 and swing > 0.0) or (_prev_swing >= 0.0 and swing < 0.0):
			if _stomp_player != null and not _stomp_player.playing:
				_stomp_player.pitch_scale = randf_range(0.92, 1.06)
				_stomp_player.play()
		_prev_swing = swing

		if leg_left != null:
			leg_left.rotation.x = swing
		if leg_right != null:
			leg_right.rotation.x = -swing
		if arm_left != null:
			arm_left.rotation.x = -swing * 0.6
		if arm_right != null:
			arm_right.rotation.x = swing * 0.6
	else:
		_prev_swing = 0.0
		if leg_left != null:
			leg_left.rotation.x = move_toward(leg_left.rotation.x, 0.0, delta * 3.0)
		if leg_right != null:
			leg_right.rotation.x = move_toward(leg_right.rotation.x, 0.0, delta * 3.0)
		if arm_left != null and current_state != BossState.SLAM:
			arm_left.rotation.x = move_toward(arm_left.rotation.x, 0.0, delta * 3.0)
		if arm_right != null and current_state != BossState.SLAM:
			arm_right.rotation.x = move_toward(arm_right.rotation.x, 0.0, delta * 3.0)

func take_damage(amount: float) -> void:
	if current_state == BossState.DEAD or amount <= 0.0:
		return

	if current_state == BossState.SLEEP:
		_wake_up()

	current_hp = maxf(0.0, current_hp - amount)
	_update_hp_display()
	_flash_red()

	if not _enraged and current_hp <= max_hp * 0.5:
		_enter_enrage()

	if current_hp <= 0.0:
		_die()

func _enter_enrage() -> void:
	_enraged = true
	alert_label.text = "ENRAGED!"
	alert_label.visible = true
	alert_label.modulate = Color(1.0, 0.1, 0.1)
	if weapon_mesh != null:
		var mat: StandardMaterial3D = weapon_mesh.get_active_material(0) as StandardMaterial3D
		if mat != null:
			mat.emission = Color(1.0, 0.1, 0.1)
			mat.emission_energy_multiplier = 4.0

func _flash_red() -> void:
	if body_mesh != null:
		var mat: StandardMaterial3D = body_mesh.get_active_material(0) as StandardMaterial3D
		if mat != null:
			var orig: Color = mat.albedo_color
			mat.albedo_color = Color(1.0, 0.98, 0.85) # Brilliant white-gold damage flash
			var flash: Tween = create_tween()
			flash.tween_property(mat, "albedo_color", orig, 0.16)

func _update_hp_display() -> void:
	if hp_label != null:
		hp_label.text = "BOSS: SHADOW GUARDIAN [%d / %d HP]" % [int(ceil(current_hp)), int(max_hp)]
		var ratio: float = current_hp / max_hp
		if ratio > 0.5:
			hp_label.modulate = Color(0.9, 0.3, 0.9)
		elif ratio > 0.2:
			hp_label.modulate = Color(1.0, 0.5, 0.1)
		else:
			hp_label.modulate = Color(1.0, 0.1, 0.1)

func _die() -> void:
	current_state = BossState.DEAD
	velocity = Vector3.ZERO
	hp_label.text = "BOSS SLAIN!"
	hp_label.modulate = Color(1.0, 0.9, 0.2)
	alert_label.visible = false

	# Calculate Trophy Road Rewards: Boss (+18), Speedrun under 3 min (+10), All 5 fragments (+8)
	var speed_bonus: int = 0
	var secrets_bonus: int = 0
	if _player != null:
		if _player.get("level_elapsed_time") != null and float(_player.get("level_elapsed_time")) <= 180.0:
			speed_bonus = 10
		if int(_player.get("map_fragments")) >= 5:
			secrets_bonus = 8
	var trophies_earned: int = 18 + speed_bonus + secrets_bonus

	# Record progress in GameManager
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		manager.call("record_boss_defeat")
		manager.call("unlock_achievement", "maze_conqueror")
		var cur_coins: int = int(manager.get("coins"))
		manager.set("coins", cur_coins + 150)
		if manager.has_method("add_trophies"):
			manager.call("add_trophies", trophies_earned)
		manager.call("save_game")

	if _player != null:
		if _player.has_method("restore_energy"):
			_player.call("restore_energy", 100.0)
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		var victory_msg: String = ""
		if is_ru:
			victory_msg = "ПОБЕДА НАД СТРАЖЕМ!\n+18 🏆 Страж"
			if speed_bonus > 0:
				victory_msg += " • +10 ⚡ Скорость"
			if secrets_bonus > 0:
				victory_msg += " • +8 🧩 Все секреты"
			victory_msg += "\nИТОГО: +%d 🏆 КУБКОВ (+150 🪙)" % trophies_earned
		else:
			victory_msg = "VICTORY! SHADOW GUARDIAN SLAIN!\n+18 🏆 Boss"
			if speed_bonus > 0:
				victory_msg += " • +10 ⚡ Speed"
			if secrets_bonus > 0:
				victory_msg += " • +8 🧩 All Secrets"
			victory_msg += "\nTOTAL: +%d 🏆 TROPHIES (+150 🪙)" % trophies_earned
		if _player.has_method("show_map_message"):
			_player.call("show_map_message", victory_msg)

	# Death animation
	var death_tween: Tween = create_tween()
	death_tween.set_parallel(true)
	death_tween.tween_property(visual_root, "rotation:x", PI * 0.5, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	death_tween.tween_property(visual_root, "position:y", -1.0, 0.6)
	death_tween.chain().tween_property(visual_root, "scale", Vector3.ZERO, 0.5)
	death_tween.chain().tween_callback(queue_free)

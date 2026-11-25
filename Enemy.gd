extends CharacterBody3D
class_name Enemy

## Patrols the maze, detects and chases the player, attacks, and takes damage.

enum State { PATROL, CHASE, ATTACK, HURT, DEAD }

@export var max_hp: float = 90.0
@export var patrol_speed: float = 1.5
@export var chase_speed: float = 3.2
@export var attack_damage: float = 22.0
@export var attack_range: float = 2.2
@export var detection_range: float = 12.0
@export var attack_interval: float = 1.3
@export var gravity: float = 9.8

var current_hp: float = 90.0
var current_state: State = State.PATROL
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _patrol_timer: float = 0.0
var _patrol_dir: float = 1.0
var _walk_cycle: float = 0.0
var _player: Node3D = null

# Node references
@onready var visual_root: Node3D = $VisualRoot
@onready var body_mesh: MeshInstance3D = $VisualRoot/Body
@onready var head_mesh: MeshInstance3D = $VisualRoot/Head
@onready var arm_left: Node3D = $VisualRoot/ArmLeft
@onready var arm_right: Node3D = $VisualRoot/ArmRight
@onready var leg_left: Node3D = $VisualRoot/LegLeft
@onready var leg_right: Node3D = $VisualRoot/LegRight
@onready var weapon_mesh: MeshInstance3D = $VisualRoot/ArmRight/Weapon
@onready var hp_label: Label3D = $HealthLabel
@onready var alert_label: Label3D = $AlertLabel
@onready var ray_front: RayCast3D = $RayFront

func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	_update_hp_display()
	alert_label.visible = false
	_find_player()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	if _player == null or not is_instance_valid(_player):
		_find_player()

	_attack_timer = maxf(0.0, _attack_timer - delta)

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HURT:
			_process_hurt(delta)

	move_and_slide()
	_animate_limbs(delta)

func _process_patrol(delta: float) -> void:
	alert_label.visible = false
	# Check for player proximity
	if _player != null:
		var dist_to_player: float = global_position.distance_to(_player.global_position)
		if dist_to_player <= detection_range:
			_alert_player()
			return

	# Patrol movement
	_patrol_timer += delta
	if _patrol_timer >= 3.5 or (ray_front != null and ray_front.is_colliding()):
		_patrol_timer = 0.0
		rotate_y(PI * 0.5 * (1.0 if randf() > 0.5 else -1.0))

	var forward_dir: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward_dir.x * patrol_speed
	velocity.z = forward_dir.z * patrol_speed

func _alert_player() -> void:
	current_state = State.CHASE
	alert_label.text = "!"
	alert_label.visible = true
	var alert_tween: Tween = create_tween()
	alert_tween.tween_property(alert_label, "scale", Vector3(1.4, 1.4, 1.4), 0.15)
	alert_tween.tween_property(alert_label, "scale", Vector3.ONE, 0.15)

func _process_chase(delta: float) -> void:
	if _player == null:
		current_state = State.PATROL
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	if dist > detection_range * 1.4:
		# Lost player
		current_state = State.PATROL
		alert_label.visible = false
		return

	if dist <= attack_range:
		current_state = State.ATTACK
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# Face player smoothly
	var target_angle: float = atan2(-to_player.x, -to_player.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 8.0 * delta)

	var move_dir: Vector3 = to_player.normalized()
	velocity.x = move_dir.x * chase_speed
	velocity.z = move_dir.z * chase_speed

func _process_attack(delta: float) -> void:
	if _player == null:
		current_state = State.PATROL
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	# Keep facing player
	var target_angle: float = atan2(-to_player.x, -to_player.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)

	velocity.x = 0.0
	velocity.z = 0.0

	if dist > attack_range * 1.3:
		current_state = State.CHASE
		return

	if _attack_timer <= 0.0:
		_execute_attack()

func _execute_attack() -> void:
	_attack_timer = attack_interval
	# Attack windup and swing animation
	if arm_right != null:
		var swing_tween: Tween = create_tween()
		swing_tween.tween_property(arm_right, "rotation:x", -PI * 0.6, 0.2)
		swing_tween.tween_property(arm_right, "rotation:x", PI * 0.4, 0.1)
		swing_tween.tween_callback(func() -> void:
			if _player != null and global_position.distance_to(_player.global_position) <= attack_range * 1.3:
				if _player.has_method("take_damage"):
					_player.call("take_damage", attack_damage)
		)
		swing_tween.tween_property(arm_right, "rotation:x", 0.0, 0.3)

func _process_hurt(delta: float) -> void:
	_hurt_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	if _hurt_timer <= 0.0:
		current_state = State.CHASE

func _animate_limbs(delta: float) -> void:
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	if horizontal_speed > 0.1:
		_walk_cycle += delta * (10.0 if current_state == State.CHASE else 6.0)
		var swing: float = sin(_walk_cycle) * 0.4
		if leg_left != null:
			leg_left.rotation.x = swing
		if leg_right != null:
			leg_right.rotation.x = -swing
		if arm_left != null and current_state != State.ATTACK:
			arm_left.rotation.x = -swing * 0.7
		if arm_right != null and current_state != State.ATTACK:
			arm_right.rotation.x = swing * 0.7
	else:
		if leg_left != null:
			leg_left.rotation.x = move_toward(leg_left.rotation.x, 0.0, delta * 3.0)
		if leg_right != null:
			leg_right.rotation.x = move_toward(leg_right.rotation.x, 0.0, delta * 3.0)
		if arm_left != null:
			arm_left.rotation.x = move_toward(arm_left.rotation.x, 0.0, delta * 3.0)
		if arm_right != null and current_state != State.ATTACK:
			arm_right.rotation.x = move_toward(arm_right.rotation.x, 0.0, delta * 3.0)

func take_damage(amount: float) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return

	current_hp = maxf(0.0, current_hp - amount)
	_update_hp_display()

	# Hurt flash effect
	_flash_red()

	# Knockback
	if _player != null:
		var knock_dir: Vector3 = (global_position - _player.global_position).normalized()
		knock_dir.y = 0.0
		velocity.x = knock_dir.x * 4.0
		velocity.z = knock_dir.z * 4.0

	_hurt_timer = 0.25
	current_state = State.HURT
	_alert_player()

	if current_hp <= 0.0:
		_die()

func _flash_red() -> void:
	if body_mesh != null:
		var mat: StandardMaterial3D = body_mesh.get_active_material(0) as StandardMaterial3D
		if mat != null:
			var orig_color: Color = mat.albedo_color
			mat.albedo_color = Color(1.0, 0.98, 0.85) # Brilliant white-gold flash
			var flash_tween: Tween = create_tween()
			flash_tween.tween_property(mat, "albedo_color", orig_color, 0.16)

func _update_hp_display() -> void:
	if hp_label != null:
		hp_label.text = "Guard: %d/%d HP" % [int(ceil(current_hp)), int(max_hp)]
		var ratio: float = current_hp / max_hp
		if ratio > 0.5:
			hp_label.modulate = Color(0.3, 1.0, 0.4)
		elif ratio > 0.2:
			hp_label.modulate = Color(1.0, 0.8, 0.2)
		else:
			hp_label.modulate = Color(1.0, 0.2, 0.2)

func _die() -> void:
	current_state = State.DEAD
	velocity = Vector3.ZERO
	hp_label.visible = false
	alert_label.text = "DEFEATED"
	alert_label.visible = true
	alert_label.modulate = Color(1.0, 0.2, 0.2)

	# Award progress to GameManager
	var manager: Node = get_node_or_null("/root/GameManager")
	if manager != null:
		if manager.has_method("unlock_achievement"):
			manager.call("unlock_achievement", "first_blood")
		var cur_coins: int = int(manager.get("coins"))
		manager.set("coins", cur_coins + 25)

	# Award energy to player on defeat
	if _player != null and _player.has_method("restore_energy"):
		var bonus_energy: float = 20.0
		var player_sword: String = str(_player.get("equipped_sword_id"))
		if player_sword == "flame":
			bonus_energy = 32.0
		elif player_sword == "dark":
			bonus_energy = 40.0
		_player.call("restore_energy", bonus_energy)

	# Drop food ration chance (50%)
	if randf() > 0.4:
		_spawn_loot()

	# Death collapse animation
	var death_tween: Tween = create_tween()
	death_tween.set_parallel(true)
	death_tween.tween_property(visual_root, "rotation:x", PI * 0.5, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	death_tween.tween_property(visual_root, "position:y", -0.7, 0.4)
	death_tween.chain().tween_property(visual_root, "scale", Vector3.ZERO, 0.3)
	death_tween.chain().tween_callback(queue_free)

func _spawn_loot() -> void:
	var food_scene_res: PackedScene = load("res://Food.tscn") as PackedScene
	if food_scene_res != null:
		var food_inst: Node = food_scene_res.instantiate()
		get_parent().add_child(food_inst)
		if food_inst is Node3D:
			(food_inst as Node3D).global_position = global_position + Vector3(0.0, 0.4, 0.0)

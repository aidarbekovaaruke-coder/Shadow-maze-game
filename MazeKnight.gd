extends CharacterBody3D
class_name MazeKnight

## Strong shielded enemy: Maze Knight (Рыцарь лабиринта).
## Frontal shield blocks attacks; requires flanking from behind or striking during recovery pause.

enum State { PATROL, CHASE, ATTACK, RECOVERY, HURT, DEAD }

@export var max_hp: float = 160.0
@export var patrol_speed: float = 1.6
@export var chase_speed: float = 3.0
@export var attack_damage: float = 34.0
@export var attack_range: float = 2.4
@export var detection_range: float = 12.0
@export var attack_interval: float = 2.2
@export var gravity: float = 9.8

var current_hp: float = 160.0
var current_state: State = State.PATROL
var _attack_timer: float = 0.0
var _recovery_timer: float = 0.0
var _hurt_timer: float = 0.0
var _patrol_timer: float = 0.0
var _is_vulnerable: bool = false
var _player: Node3D = null

var _visual_root: Node3D
var _shield_mesh: MeshInstance3D
var _sword_mesh: MeshInstance3D
var _body_mesh: MeshInstance3D
var _hp_label: Label3D
var _alert_label: Label3D

func _init() -> void:
	add_to_group("enemies")
	add_to_group("knights")

func _ready() -> void:
	current_hp = max_hp
	_build_visuals()
	_build_collision()
	_find_player()

func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	# Heavy Armored Body (Evening Blue / Smoky-Rose Steel)
	_body_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.65, 0.95, 0.45)
	_body_mesh.mesh = box
	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.18, 0.22, 0.28, 1.0) # Evening Blue #2B3A4A
	armor_mat.metallic = 0.85
	armor_mat.roughness = 0.35
	_body_mesh.material_override = armor_mat
	_body_mesh.position.y = 1.0
	_visual_root.add_child(_body_mesh)

	# Helmet with glowing eye slit
	var helm := MeshInstance3D.new()
	var h_box := BoxMesh.new()
	h_box.size = Vector3(0.42, 0.45, 0.42)
	helm.mesh = h_box
	helm.material_override = armor_mat
	helm.position = Vector3(0.0, 1.65, 0.0)
	_visual_root.add_child(helm)

	# Glowing Smoky-Rose Visor
	var visor := MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.28, 0.06, 0.04)
	visor.mesh = v_box
	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.85, 0.35, 0.45) # Smoky-rose #C87D87
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.95, 0.35, 0.45)
	visor_mat.emission_energy_multiplier = 3.2
	visor.material_override = visor_mat
	visor.position = Vector3(0.0, 1.66, -0.22)
	_visual_root.add_child(visor)

	# Heavy Frontal Tower Shield
	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.name = "TowerShield"
	var sh_box := BoxMesh.new()
	sh_box.size = Vector3(0.68, 1.25, 0.12)
	_shield_mesh.mesh = sh_box
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.28, 0.35, 0.42, 1.0)
	shield_mat.metallic = 0.95
	shield_mat.roughness = 0.2
	_shield_mesh.material_override = shield_mat
	_shield_mesh.position = Vector3(-0.25, 1.0, -0.32)
	_visual_root.add_child(_shield_mesh)

	# Heavy Broadsword
	_sword_mesh = MeshInstance3D.new()
	var sw_box := BoxMesh.new()
	sw_box.size = Vector3(0.08, 1.2, 0.1)
	_sword_mesh.mesh = sw_box
	var sw_mat := StandardMaterial3D.new()
	sw_mat.albedo_color = Color(0.75, 0.80, 0.85)
	sw_mat.metallic = 0.9
	_sword_mesh.material_override = sw_mat
	_sword_mesh.position = Vector3(0.35, 0.9, -0.15)
	_sword_mesh.rotation.x = PI * 0.15
	_visual_root.add_child(_sword_mesh)

	# Labels
	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, 2.15, 0.0)
	_hp_label.text = "Knight: 85/85 [SHIELDED]"
	_hp_label.font_size = 26
	_hp_label.pixel_size = 0.008
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.modulate = Color(0.85, 0.55, 0.65)
	add_child(_hp_label)

	_alert_label = Label3D.new()
	_alert_label.position = Vector3(0.0, 2.45, 0.0)
	_alert_label.text = "!"
	_alert_label.font_size = 40
	_alert_label.pixel_size = 0.01
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.modulate = Color(0.95, 0.25, 0.35)
	_alert_label.visible = false
	add_child(_alert_label)

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.85, 1.8, 0.85)
	col.shape = box_shape
	col.position.y = 0.9
	add_child(col)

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
	_recovery_timer = maxf(0.0, _recovery_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			velocity.x = 0.0
			velocity.z = 0.0
		State.RECOVERY:
			velocity.x = 0.0
			velocity.z = 0.0
			if _recovery_timer <= 0.0:
				_is_vulnerable = false
				_hp_label.text = "Knight: %d/%d [SHIELDED]" % [int(ceil(current_hp)), int(max_hp)]
				_hp_label.modulate = Color(0.85, 0.55, 0.65)
				current_state = State.CHASE
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if _hurt_timer <= 0.0:
				current_state = State.CHASE

	move_and_slide()

func _process_patrol(delta: float) -> void:
	if _player != null:
		var dist: float = global_position.distance_to(_player.global_position)
		if dist <= detection_range:
			current_state = State.CHASE
			_alert_label.visible = true
			return

	_patrol_timer += delta
	if _patrol_timer >= 3.2:
		_patrol_timer = 0.0
		rotate_y(PI * 0.5 * (1.0 if randf() > 0.5 else -1.0))
	var forward: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward.x * patrol_speed
	velocity.z = forward.z * patrol_speed

func _process_chase(_delta: float) -> void:
	if _player == null:
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	# Face player smoothly
	var target_angle: float = atan2(-to_player.x, -to_player.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 0.12)

	if dist <= attack_range and _attack_timer <= 0.0:
		_execute_attack()
		return

	var forward: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward.x * chase_speed
	velocity.z = forward.z * chase_speed

func _execute_attack() -> void:
	current_state = State.ATTACK
	_attack_timer = attack_interval
	velocity = Vector3.ZERO

	# Telegraph windup -> Heavy Cleave -> Exhaustion Recovery
	var atk_tween: Tween = create_tween()
	# Raise broadsword high
	atk_tween.tween_property(_sword_mesh, "rotation:x", -PI * 0.7, 0.45)
	# Cleave down
	atk_tween.chain().tween_property(_sword_mesh, "rotation:x", PI * 0.4, 0.15).set_trans(Tween.TRANS_QUAD)
	atk_tween.chain().tween_callback(func() -> void:
		if _player != null and global_position.distance_to(_player.global_position) <= attack_range * 1.3:
			if _player.has_method("take_damage"):
				_player.call("take_damage", attack_damage)
	)
	# Enter exhaustion recovery: Knight lowers guard and pauses, opening back/sides for 1.2s!
	atk_tween.chain().tween_callback(func() -> void:
		current_state = State.RECOVERY
		_recovery_timer = 1.2
		_is_vulnerable = true
		_hp_label.text = "Knight: %d/%d [EXPOSED!]" % [int(ceil(current_hp)), int(max_hp)]
		_hp_label.modulate = Color(1.0, 0.85, 0.2)
	)
	atk_tween.chain().tween_property(_sword_mesh, "rotation:x", PI * 0.15, 0.4)

func take_damage(amount: float) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return

	# Check frontal shield block:
	# Vector from Knight to Player
	var is_frontal: bool = false
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree() and is_inside_tree():
		var to_player: Vector3 = (_player.global_position - global_position).normalized()
		var forward: Vector3 = -global_transform.basis.z.normalized()
		# If dot > 0.15, player is in front of the knight
		if forward.dot(to_player) > 0.15:
			is_frontal = true

	# Frontal block if knight is on guard (not in vulnerable recovery pause)
	if is_frontal and not _is_vulnerable:
		_block_damage()
		return

	# Unprotected hit (from behind or during recovery pause)
	var final_dmg: float = amount * (1.25 if _is_vulnerable else 1.0)
	current_hp = maxf(0.0, current_hp - final_dmg)
	_hp_label.text = "Knight: %d/%d" % [int(ceil(current_hp)), int(max_hp)]

	# Hurt flash (Brilliant White-Gold on clean hit)
	if _body_mesh != null:
		var mat: StandardMaterial3D = _body_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 0.98, 0.85)
			var fl: Tween = create_tween()
			fl.tween_property(mat, "albedo_color", Color(0.18, 0.22, 0.28), 0.16)

	if _player != null:
		var knock: Vector3 = (global_position - _player.global_position).normalized()
		knock.y = 0.0
		velocity.x = knock.x * 4.2
		velocity.z = knock.z * 4.2

	_hurt_timer = 0.22
	current_state = State.HURT

	if current_hp <= 0.0:
		_die()

const SFX_SHIELD: AudioStream = preload("res://assets/sounds/sfx_shield_deflect.wav")

func _block_damage() -> void:
	# Shield deflection spark flash
	if _shield_mesh != null:
		var orig_scale: Vector3 = _shield_mesh.scale
		var sh_tween: Tween = create_tween()
		sh_tween.tween_property(_shield_mesh, "scale", orig_scale * 1.25, 0.08)
		sh_tween.tween_property(_shield_mesh, "scale", orig_scale, 0.1)

	# Play ringing metallic clang
	var audio := AudioStreamPlayer.new()
	audio.stream = SFX_SHIELD
	audio.bus = &"SFX"
	audio.pitch_scale = randf_range(0.95, 1.05)
	add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)

	if _player != null:
		if _player.has_method("trigger_hitstop"):
			_player.call("trigger_hitstop", 0.06)
		if _player.has_method("apply_screen_shake"):
			_player.call("apply_screen_shake", 0.45)
		if _player.has_method("_spawn_impact_sparks"):
			_player.call("_spawn_impact_sparks", global_position + Vector3(0.0, 1.0, -0.3), Color(0.95, 0.72, 0.55))
		if _player.has_method("show_map_message"):
			var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
			var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
			var msg: String = "🛡 ЩИТ ЗАБЛОКИРОВАЛ УДАР! Обойди со спины!" if is_ru else "🛡 SHIELD BLOCKED! Flank from behind!"
			_player.call("show_map_message", msg)

func _die() -> void:
	current_state = State.DEAD
	velocity = Vector3.ZERO
	_hp_label.visible = false
	_alert_label.visible = false

	# Rewards: +50 coins, +40 energy, guaranteed food ration
	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", 50)

	if _player != null:
		if _player.has_method("restore_energy"):
			_player.call("restore_energy", 40.0)
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		if _player.has_method("show_map_message"):
			var msg: String = "⚔ Рыцарь повержен! +50 Монет & +40 Энергии!" if is_ru else "⚔ Knight Defeated! +50 Gold & +40 Energy!"
			_player.call("show_map_message", msg)

	# Guaranteed food drop
	var food_res: PackedScene = load("res://Food.tscn") as PackedScene
	if food_res != null:
		var food_inst: Node = food_res.instantiate()
		get_parent().add_child(food_inst)
		if food_inst is Node3D:
			(food_inst as Node3D).global_position = global_position + Vector3(0.0, 0.3, 0.0)

	# Heavy armor collapse
	var d_tween: Tween = create_tween()
	d_tween.set_parallel(true)
	d_tween.tween_property(_visual_root, "rotation:x", -PI * 0.5, 0.4)
	d_tween.tween_property(_visual_root, "position:y", -0.7, 0.4)
	d_tween.chain().tween_property(_visual_root, "scale", Vector3.ZERO, 0.25)
	d_tween.chain().tween_callback(queue_free)

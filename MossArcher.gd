extends CharacterBody3D
class_name MossArcher

## Medium ranged enemy: Moss Guard / Archer (Страж мха / Лучник).
## Keeps distance, shoots slow glowing energy spheres, and drops slowing moss traps.

enum State { PATROL, KITE, ATTACK, HURT, DEAD }

@export var max_hp: float = 85.0
@export var move_speed: float = 3.2
@export var keep_distance_min: float = 5.0
@export var keep_distance_max: float = 9.0
@export var shoot_interval: float = 2.2
@export var trap_interval: float = 6.5
@export var detection_range: float = 13.0
@export var gravity: float = 9.8

var current_hp: float = 85.0
var current_state: State = State.PATROL
var _shoot_timer: float = 1.0
var _trap_timer: float = 3.0
var _hurt_timer: float = 0.0
var _patrol_timer: float = 0.0
var _player: Node3D = null

var _visual_root: Node3D
var _staff_mesh: MeshInstance3D
var _staff_light: OmniLight3D
var _hp_label: Label3D
var _alert_label: Label3D
var _body_mesh: MeshInstance3D

func _init() -> void:
	add_to_group("enemies")
	add_to_group("archers")

func _ready() -> void:
	current_hp = max_hp
	_build_visuals()
	_build_collision()
	_find_player()

func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	# Body (Muted sage & conifer moss cloak)
	_body_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.3
	_body_mesh.mesh = cap
	var cloak_mat := StandardMaterial3D.new()
	cloak_mat.albedo_color = Color(0.23, 0.32, 0.28, 1.0) # Conifer-teal #3B5249
	cloak_mat.roughness = 0.8
	_body_mesh.material_override = cloak_mat
	_body_mesh.position.y = 0.95
	_visual_root.add_child(_body_mesh)

	# Mossy Head / Hood
	var hood := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	hood.mesh = sphere
	var hood_mat := StandardMaterial3D.new()
	hood_mat.albedo_color = Color(0.35, 0.45, 0.38, 1.0)
	hood.material_override = hood_mat
	hood.position = Vector3(0.0, 1.6, 0.0)
	_visual_root.add_child(hood)

	# Eyes (Glowing pale mint)
	var eye_l := MeshInstance3D.new()
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.04
	eye_mesh.height = 0.08
	eye_l.mesh = eye_mesh
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.66, 0.88, 0.78)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.66, 0.88, 0.78)
	eye_mat.emission_energy_multiplier = 3.0
	eye_l.material_override = eye_mat
	eye_l.position = Vector3(-0.08, 1.62, -0.22)
	_visual_root.add_child(eye_l)

	var eye_r := eye_l.duplicate() as MeshInstance3D
	eye_r.position.x = 0.08
	_visual_root.add_child(eye_r)

	# Moss Staff / Bow
	_staff_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.03
	cyl.height = 1.5
	_staff_mesh.mesh = cyl
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.38, 0.26, 0.16)
	_staff_mesh.material_override = wood_mat
	_staff_mesh.position = Vector3(0.38, 1.0, -0.2)
	_staff_mesh.rotation.z = -0.15
	_visual_root.add_child(_staff_mesh)

	# Glowing Staff Crystal
	var crystal := MeshInstance3D.new()
	var cry_mesh := SphereMesh.new()
	cry_mesh.radius = 0.1
	cry_mesh.height = 0.2
	crystal.mesh = cry_mesh
	var cry_mat := StandardMaterial3D.new()
	cry_mat.albedo_color = Color(0.55, 0.85, 0.75)
	cry_mat.emission_enabled = true
	cry_mat.emission = Color(0.55, 0.85, 0.75)
	cry_mat.emission_energy_multiplier = 3.5
	crystal.material_override = cry_mat
	crystal.position = Vector3(0.42, 1.75, -0.2)
	_visual_root.add_child(crystal)

	# Staff OmniLight
	_staff_light = OmniLight3D.new()
	_staff_light.name = "StaffLight"
	_staff_light.light_color = Color(0.60, 0.88, 0.76)
	_staff_light.light_energy = 1.8
	_staff_light.omni_range = 3.5
	_staff_light.position = Vector3(0.42, 1.75, -0.2)
	_visual_root.add_child(_staff_light)

	# Labels
	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, 2.1, 0.0)
	_hp_label.text = "Archer: 45/45"
	_hp_label.font_size = 26
	_hp_label.pixel_size = 0.008
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.modulate = Color(0.66, 0.88, 0.78)
	add_child(_hp_label)

	_alert_label = Label3D.new()
	_alert_label.position = Vector3(0.0, 2.4, 0.0)
	_alert_label.text = "!"
	_alert_label.font_size = 38
	_alert_label.pixel_size = 0.01
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.modulate = Color(0.95, 0.45, 0.52)
	_alert_label.visible = false
	add_child(_alert_label)

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.35
	cap_shape.height = 1.7
	col.shape = cap_shape
	col.position.y = 0.85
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

	_shoot_timer = maxf(0.0, _shoot_timer - delta)
	_trap_timer = maxf(0.0, _trap_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.KITE:
			_process_kite(delta)
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			if _hurt_timer <= 0.0:
				current_state = State.KITE

	move_and_slide()

func _process_patrol(delta: float) -> void:
	if _player != null:
		var dist: float = global_position.distance_to(_player.global_position)
		if dist <= detection_range:
			current_state = State.KITE
			_alert_label.visible = true
			return

	_patrol_timer += delta
	if _patrol_timer >= 3.0:
		_patrol_timer = 0.0
		rotate_y(PI * 0.5 * (1.0 if randf() > 0.5 else -1.0))
	var forward: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward.x * (move_speed * 0.5)
	velocity.z = forward.z * (move_speed * 0.5)

func _process_kite(_delta: float) -> void:
	if _player == null:
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	# Face player
	var target_angle: float = atan2(-to_player.x, -to_player.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 0.15)

	# Place slowing trap occasionally
	if _trap_timer <= 0.0 and dist <= 10.0:
		_drop_moss_trap()
		_trap_timer = trap_interval

	# Keep distance
	if dist < keep_distance_min:
		# Retreat away from player
		var retreat_dir: Vector3 = -to_player.normalized()
		velocity.x = retreat_dir.x * move_speed
		velocity.z = retreat_dir.z * move_speed
	elif dist > keep_distance_max:
		# Advance towards player
		var adv_dir: Vector3 = to_player.normalized()
		velocity.x = adv_dir.x * move_speed
		velocity.z = adv_dir.z * move_speed
	else:
		# In sweet spot: strafe or stop
		velocity.x = 0.0
		velocity.z = 0.0

	# Shoot glowing projectile
	if _shoot_timer <= 0.0 and dist <= detection_range:
		_shoot_projectile()

func _shoot_projectile() -> void:
	current_state = State.ATTACK
	_shoot_timer = shoot_interval

	# Raise staff flash
	var shoot_tween: Tween = create_tween()
	shoot_tween.tween_property(_staff_light, "light_energy", 4.5, 0.25)
	shoot_tween.tween_callback(func() -> void:
		_spawn_energy_sphere()
	)
	shoot_tween.tween_property(_staff_light, "light_energy", 1.8, 0.3)
	shoot_tween.tween_callback(func() -> void:
		if current_state != State.DEAD:
			current_state = State.KITE
	)

func _spawn_energy_sphere() -> void:
	if _player == null:
		return
	var sphere := Area3D.new()
	sphere.name = "GlowingSphere"
	var mesh_inst := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.18
	sp.height = 0.36
	mesh_inst.mesh = sp
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.60, 0.88, 0.78)
	mat.emission_enabled = true
	mat.emission = Color(0.60, 0.88, 0.78)
	mat.emission_energy_multiplier = 3.0
	mesh_inst.material_override = mat
	sphere.add_child(mesh_inst)

	var light := OmniLight3D.new()
	light.light_color = Color(0.60, 0.88, 0.78)
	light.light_energy = 2.0
	light.omni_range = 3.0
	sphere.add_child(light)

	var col := CollisionShape3D.new()
	var col_shape := SphereShape3D.new()
	col_shape.radius = 0.25
	col.shape = col_shape
	sphere.add_child(col)

	var shoot_origin: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
	var shoot_dir: Vector3 = (_player.global_position + Vector3(0.0, 0.9, 0.0) - shoot_origin).normalized()
	sphere.global_position = shoot_origin

	get_parent().add_child(sphere)

	# Animate projectile motion
	var sphere_tween: Tween = sphere.create_tween()
	var target_pos: Vector3 = shoot_origin + shoot_dir * 16.0
	sphere_tween.tween_property(sphere, "global_position", target_pos, 4.0)

	sphere.body_entered.connect(func(body: Node) -> void:
		if body is Player or body.is_in_group("player"):
			if body.has_method("take_damage"):
				body.call("take_damage", 22.0)
			sphere_tween.kill()
			sphere.queue_free()
		elif body is StaticBody3D or body is CSGBox3D:
			sphere_tween.kill()
			sphere.queue_free()
	)
	sphere_tween.tween_callback(sphere.queue_free)

func _drop_moss_trap() -> void:
	var trap := Area3D.new()
	trap.name = "MossTrap"
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.02
	disc.mesh = cyl
	var trap_mat := StandardMaterial3D.new()
	trap_mat.albedo_color = Color(0.35, 0.55, 0.40, 0.5)
	trap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trap_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = trap_mat
	disc.position.y = 0.02
	trap.add_child(disc)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.6, 2.0)
	col.shape = box
	col.position.y = 0.3
	trap.add_child(col)

	trap.global_position = global_position
	get_parent().add_child(trap)

	trap.body_entered.connect(func(body: Node) -> void:
		if body is Player or body.is_in_group("player"):
			if body.has_method("show_map_message"):
				body.call("show_map_message", "🌿 Вы наступили в замедляющий мох!")
			# Slow player
			var orig_speed: float = float(body.get("walk_speed") if body.get("walk_speed") != null else 3.6)
			body.set("walk_speed", orig_speed * 0.5)
			var slow_timer: SceneTreeTimer = get_tree().create_timer(2.5)
			slow_timer.timeout.connect(func() -> void:
				if is_instance_valid(body):
					body.set("walk_speed", orig_speed)
			)
			trap.queue_free()
	)

func take_damage(amount: float) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return

	current_hp = maxf(0.0, current_hp - amount)
	_hp_label.text = "Archer: %d/%d" % [int(ceil(current_hp)), int(max_hp)]

	# Brilliant White-Gold Flash
	if _body_mesh != null:
		var mat: StandardMaterial3D = _body_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 0.96, 0.82)
			var fl: Tween = create_tween()
			fl.tween_property(mat, "albedo_color", Color(0.23, 0.32, 0.28), 0.16)

	if _player != null:
		var knock: Vector3 = (global_position - _player.global_position).normalized()
		knock.y = 0.0
		velocity.x = knock.x * 5.8
		velocity.z = knock.z * 5.8

	_hurt_timer = 0.25
	current_state = State.HURT

	if current_hp <= 0.0:
		_die()

func _die() -> void:
	current_state = State.DEAD
	velocity = Vector3.ZERO
	_hp_label.visible = false
	_alert_label.visible = false

	# Loot & Rewards
	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", 30)

	if _player != null:
		if _player.has_method("restore_energy"):
			_player.call("restore_energy", 25.0)
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		if _player.has_method("show_map_message"):
			var msg: String = "🌿 Страж мха побежден! +30 Монет & +25 Энергии!" if is_ru else "🌿 Moss Guard Defeated! +30 Gold & +25 Energy!"
			_player.call("show_map_message", msg)

	if randf() < 0.6:
		var food_res: PackedScene = load("res://Food.tscn") as PackedScene
		if food_res != null:
			var food_inst: Node = food_res.instantiate()
			get_parent().add_child(food_inst)
			if food_inst is Node3D:
				(food_inst as Node3D).global_position = global_position + Vector3(0.0, 0.3, 0.0)

	# Collapse animation
	var d_tween: Tween = create_tween()
	d_tween.set_parallel(true)
	d_tween.tween_property(_visual_root, "rotation:x", PI * 0.5, 0.35)
	d_tween.tween_property(_visual_root, "position:y", -0.5, 0.35)
	d_tween.chain().tween_property(_visual_root, "scale", Vector3.ZERO, 0.25)
	d_tween.chain().tween_callback(queue_free)

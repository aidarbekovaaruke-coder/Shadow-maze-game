extends CharacterBody3D
class_name ThornSprout

## Tier 2 hybrid. Closes in, telegraphs, then fires a thorn. Lunges if the player steps inside 2 meters.
## Wall avoidance matches DandelionSlime: raycasts plus sliding, with NavigationAgent3D when a region exists.

signal health_changed(current_hp: int, maximum_hp: int)
signal damaged(amount: int)
signal died

enum State { PATROL, CHASE, HOLD, TELEGRAPH, LUNGE, HURT, DEAD }

@export var max_hp: int = 120
@export var move_speed: float = 2.5
@export var damage: int = 16
@export var detection_range: float = 13.0
@export var shoot_range: float = 6.5
@export var melee_range: float = 2.0
@export var shoot_interval: float = 2.0
@export var telegraph_time: float = 0.4
@export var projectile_damage: int = 14
@export var gravity: float = 9.8
@export var coin_count: int = 2
@export var projectile_scene: PackedScene = preload("res://characters/ThornProjectile.tscn")

var current_hp: int = 120
var current_state: State = State.PATROL

var _player: Node3D = null
var _hurt_timer: float = 0.0
var _state_timer: float = 0.0
var _shoot_timer: float = 0.6
var _patrol_timer: float = 0.0
var _sight_memory: float = 0.0
var _lunge_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
var _lunge_hit: bool = false
var _nav_ready: bool = false
var _patrol_heading: Vector3 = Vector3(0.0, 0.0, -1.0)
var _flash_tween: Tween = null
var _head_tween: Tween = null
var _blossom_rest: Color = Color(0.78, 0.9, 0.28)
var _blossom_mat: StandardMaterial3D = null

var _body_mats: Array[StandardMaterial3D] = []
var _saved_albedo: Array[Color] = []
var _saved_emit_on: Array[bool] = []
var _saved_emit: Array[Color] = []
var _saved_emit_energy: Array[float] = []

const COIN_SCENE: PackedScene = preload("res://CoinPickup.tscn")
const PATROL_SPEED_RATIO: float = 0.5

@onready var visual_root: Node3D = $VisualRoot
@onready var head: Node3D = $VisualRoot/Head
@onready var leaf_left: Node3D = $VisualRoot/LeafLeft
@onready var leaf_right: Node3D = $VisualRoot/LeafRight
@onready var head_light: OmniLight3D = $VisualRoot/Head/HeadLight
@onready var ray_front: RayCast3D = $RayFront
@onready var ray_left: RayCast3D = $RayLeft
@onready var ray_right: RayCast3D = $RayRight
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var hp_label: Label3D = $HealthLabel
@onready var alert_label: Label3D = $AlertLabel
@onready var death_burst: GPUParticles3D = $DeathBurst

func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	_patrol_timer = randf_range(0.4, 1.8)
	_patrol_heading = Vector3(sin(randf() * TAU), 0.0, cos(randf() * TAU))
	_own_materials(visual_root)
	for mesh_path: String in ["StemA", "StemB", "StemC", "LeafLeft", "LeafRight"]:
		_remember_mesh("VisualRoot/" + mesh_path)
	var blossom: MeshInstance3D = get_node_or_null("VisualRoot/Head/Core") as MeshInstance3D
	if blossom != null:
		_blossom_mat = blossom.material_override as StandardMaterial3D
		if _blossom_mat != null:
			_blossom_rest = _blossom_mat.albedo_color
	_find_player()
	_update_hp_label()
	alert_label.visible = false
	death_burst.emitting = false
	call_deferred("_arm_navigation")

func _arm_navigation() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_nav_ready = _scene_has_nav_region(get_tree().current_scene)

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return
	_shoot_timer = maxf(0.0, _shoot_timer - delta)
	if _player == null or not is_instance_valid(_player):
		_find_player()
	_update_sight(delta)

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.HOLD:
			_process_hold(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.LUNGE:
			_process_lunge(delta)
		State.HURT:
			_process_hurt(delta)

	_apply_gravity(delta)
	if current_state != State.LUNGE and current_state != State.TELEGRAPH and current_state != State.HOLD:
		_face_velocity(delta)
	move_and_slide()
	_update_accents()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _update_sight(delta: float) -> void:
	if _has_line_of_sight():
		_sight_memory = 1.3
	else:
		_sight_memory = maxf(0.0, _sight_memory - delta)

func _player_noticed() -> bool:
	return _sight_memory > 0.0 and _flat_distance_to_player() <= detection_range * 1.35

func _process_patrol(delta: float) -> void:
	alert_label.visible = false
	if _player_noticed():
		_enter_chase()
		return
	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_patrol_timer = randf_range(2.0, 3.4)
		var yaw: float = rotation.y + randf_range(-1.3, 1.3)
		_patrol_heading = Vector3(sin(yaw), 0.0, cos(yaw))
	var steered: Vector3 = _steer(_patrol_heading, 1.25)
	if steered.length_squared() > 0.01:
		_patrol_heading = steered
	_set_planar_velocity(steered, move_speed * PATROL_SPEED_RATIO)

func _enter_chase() -> void:
	current_state = State.CHASE
	alert_label.text = "!"
	alert_label.visible = true
	var pop: Tween = create_tween()
	pop.tween_property(alert_label, "scale", Vector3(1.3, 1.3, 1.3), 0.1)
	pop.tween_property(alert_label, "scale", Vector3.ONE, 0.12)

func _process_chase(delta: float) -> void:
	if not _player_noticed():
		current_state = State.PATROL
		alert_label.visible = false
		return
	var to_player: Vector3 = _flat_to_player()
	var dist: float = to_player.length()
	if dist <= melee_range:
		_begin_lunge()
		return
	if dist <= shoot_range:
		_enter_hold()
		return
	var destination: Vector3 = _chase_destination()
	var to_target: Vector3 = destination - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.04:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var steered: Vector3 = _steer(to_target.normalized(), 1.3)
	_set_planar_velocity(steered, move_speed)

func _enter_hold() -> void:
	if current_state != State.HOLD:
		current_state = State.HOLD
		if _shoot_timer <= 0.0:
			_shoot_timer = 0.35

func _process_hold(delta: float) -> void:
	var to_player: Vector3 = _flat_to_player()
	var dist: float = to_player.length()
	if not _player_noticed() or dist > shoot_range + 1.2:
		current_state = State.CHASE if _player_noticed() else State.PATROL
		return
	if dist <= melee_range:
		_begin_lunge()
		return
	_face_direction(to_player, delta, 10.0)
	velocity.x = 0.0
	velocity.z = 0.0
	if _shoot_timer <= 0.0:
		_begin_telegraph()

func _begin_telegraph() -> void:
	current_state = State.TELEGRAPH
	_state_timer = telegraph_time
	_pulse_head(Vector3(1.35, 1.35, 1.35), telegraph_time)
	var to_player: Vector3 = _flat_to_player()
	if to_player.length_squared() > 0.001:
		_face_direction(to_player, 1.0, 1.0)

func _process_telegraph(delta: float) -> void:
	var to_player: Vector3 = _flat_to_player()
	if to_player.length() <= melee_range:
		_begin_lunge()
		return
	if to_player.length_squared() > 0.001:
		_face_direction(to_player, delta, 8.0)
	velocity.x = 0.0
	velocity.z = 0.0
	_state_timer -= delta
	if _state_timer <= 0.0:
		_fire_thorn()

func _fire_thorn() -> void:
	_shoot_timer = shoot_interval
	_reset_head_visual()
	current_state = State.HOLD
	if projectile_scene == null or get_parent() == null:
		return
	var origin: Vector3 = global_position + Vector3(0.0, 1.25, 0.0)
	var aim: Vector3 = origin - global_transform.basis.z
	if _player != null and is_instance_valid(_player):
		aim = _player.global_position + Vector3(0.0, 0.9, 0.0)
	var dir: Vector3 = aim - origin
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var shot: ThornProjectile = projectile_scene.instantiate() as ThornProjectile
	if shot == null:
		return
	get_parent().add_child(shot)
	shot.global_position = origin + dir * 0.7
	shot.damage = projectile_damage
	shot.launch(dir, self)

func _begin_lunge() -> void:
	current_state = State.LUNGE
	_state_timer = 0.26
	_lunge_hit = false
	_reset_head_visual()
	_lunge_dir = _flat_to_player()
	if _lunge_dir.length_squared() < 0.001:
		_lunge_dir = -global_transform.basis.z
	else:
		_lunge_dir = _lunge_dir.normalized()
	_swing_leaves()

func _process_lunge(delta: float) -> void:
	_state_timer -= delta
	_set_planar_velocity(_lunge_dir, move_speed * 3.4)
	_face_direction(_lunge_dir, delta, 14.0)
	if not _lunge_hit and _flat_distance_to_player() <= 1.35:
		_lunge_hit = true
		if _player != null and _player.has_method("take_damage"):
			_player.call("take_damage", float(damage))
		_shove_player(9.0)
	if _state_timer <= 0.0:
		_shoot_timer = maxf(_shoot_timer, 0.85)
		current_state = State.HOLD
		velocity.x = -_lunge_dir.x * 2.4
		velocity.z = -_lunge_dir.z * 2.4

func _process_hurt(delta: float) -> void:
	_hurt_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
	if _hurt_timer <= 0.0:
		_reset_head_visual()
		current_state = State.CHASE if _player_noticed() else State.PATROL

func _swing_leaves() -> void:
	for leaf: Node3D in [leaf_left, leaf_right]:
		if leaf == null:
			continue
		var swing: Tween = create_tween()
		swing.tween_property(leaf, "rotation:x", -1.15, 0.08)
		swing.tween_property(leaf, "rotation:x", 0.0, 0.18)

func _pulse_head(target_scale: Vector3, duration: float) -> void:
	if head == null:
		return
	if _head_tween != null and _head_tween.is_running():
		_head_tween.kill()
	_head_tween = create_tween()
	_head_tween.tween_property(head, "scale", target_scale, duration)

func _reset_head_visual() -> void:
	_pulse_head(Vector3.ONE, 0.16)

func _update_accents() -> void:
	if _blossom_mat == null:
		return
	if current_state == State.TELEGRAPH:
		_blossom_mat.albedo_color = Color(1.0, 0.92, 0.32)
		_blossom_mat.emission_enabled = true
		_blossom_mat.emission = Color(1.0, 0.88, 0.22)
		_blossom_mat.emission_energy_multiplier = 4.8
		if head_light != null:
			head_light.light_energy = 5.6
			head_light.light_color = Color(1.0, 0.9, 0.32)
	else:
		_blossom_mat.albedo_color = _blossom_rest
		_blossom_mat.emission_enabled = true
		_blossom_mat.emission = _blossom_rest
		_blossom_mat.emission_energy_multiplier = 0.85
		if head_light != null:
			head_light.light_energy = 0.9
			head_light.light_color = Color(0.8, 0.95, 0.35)

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

func _shove_player(force: float) -> void:
	if _player == null or not (_player is CharacterBody3D):
		return
	var away: Vector3 = _player.global_position - global_position
	away.y = 0.0
	if away.length_squared() < 0.001:
		away = -global_transform.basis.z
	else:
		away = away.normalized()
	var body: CharacterBody3D = _player as CharacterBody3D
	body.velocity.x = away.x * force
	body.velocity.z = away.z * force
	body.velocity.y = maxf(body.velocity.y, 2.2)

func take_damage(amount: float, knockback_dir: Vector3 = Vector3.ZERO) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return
	var dealt: int = int(ceil(amount))
	if dealt <= 0:
		return
	current_hp = maxi(0, current_hp - dealt)
	health_changed.emit(current_hp, max_hp)
	damaged.emit(dealt)
	_flash_body()
	_update_hp_label()
	_apply_knockback(knockback_dir, 4.2)
	if current_hp <= 0:
		_die()
		return
	current_state = State.HURT
	_hurt_timer = 0.22
	_reset_head_visual()
	if not alert_label.visible:
		_enter_chase()

func _apply_knockback(knockback_dir: Vector3, force: float) -> void:
	var knock: Vector3 = knockback_dir
	if knock.length_squared() < 0.0001:
		knock = -_flat_to_player()
	knock.y = 0.0
	if knock.length_squared() < 0.0001:
		return
	knock = knock.normalized()
	velocity.x = knock.x * force
	velocity.z = knock.z * force
	velocity.y = maxf(velocity.y, 1.1)

func _die() -> void:
	if current_state == State.DEAD:
		return
	current_state = State.DEAD
	died.emit()
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	hp_label.visible = false
	alert_label.visible = false
	set_physics_process(false)
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_spawn_death_burst()
	_drop_coins()
	_reward_player("🌿 Thorn sprout cut down!", "🌿 Колючий росток срублен!", 18.0)
	var collapse: Tween = create_tween()
	collapse.set_parallel(true)
	collapse.tween_property(visual_root, "rotation:x", 1.1, 0.28)
	collapse.tween_property(visual_root, "position:y", -0.35, 0.28)
	collapse.chain().tween_property(visual_root, "scale", Vector3.ZERO, 0.2)
	collapse.chain().tween_interval(0.2)
	collapse.chain().tween_callback(queue_free)

func _spawn_death_burst() -> void:
	death_burst.emitting = false
	death_burst.restart()
	death_burst.emitting = true

func _drop_coins() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	for _index: int in coin_count:
		var coin: Node3D = COIN_SCENE.instantiate() as Node3D
		parent.add_child(coin)
		coin.global_position = global_position + Vector3(randf_range(-0.4, 0.4), 0.55, randf_range(-0.4, 0.4))

func _reward_player(english: String, russian: String, energy: float) -> void:
	var manager: Node = get_node_or_null("/root/GameManager")
	var is_ru: bool = manager != null and str(manager.get("language")) == "RU"
	if _player == null or not is_instance_valid(_player):
		return
	if energy > 0.0 and _player.has_method("restore_energy"):
		_player.call("restore_energy", energy)
	if _player.has_method("show_map_message"):
		_player.call("show_map_message", russian if is_ru else english)

func _flash_body() -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	for mat: StandardMaterial3D in _body_mats:
		mat.albedo_color = Color(1.0, 0.97, 0.92)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.96, 0.9)
		mat.emission_energy_multiplier = 1.6
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.05)
	_flash_tween.tween_callback(func() -> void:
		for mat: StandardMaterial3D in _body_mats:
			mat.albedo_color = Color(1.0, 0.32, 0.24)
			mat.emission = Color(1.0, 0.2, 0.16)
	)
	_flash_tween.tween_interval(0.09)
	_flash_tween.tween_callback(_restore_body_mats)

func _restore_body_mats() -> void:
	for index: int in _body_mats.size():
		var mat: StandardMaterial3D = _body_mats[index]
		mat.albedo_color = _saved_albedo[index]
		mat.emission_enabled = _saved_emit_on[index]
		mat.emission = _saved_emit[index]
		mat.emission_energy_multiplier = _saved_emit_energy[index]

func _update_hp_label() -> void:
	hp_label.text = "Sprout: %d/%d" % [current_hp, max_hp]
	var ratio: float = float(current_hp) / float(maxi(1, max_hp))
	if ratio > 0.5:
		hp_label.modulate = Color(0.55, 1.0, 0.45)
	elif ratio > 0.25:
		hp_label.modulate = Color(1.0, 0.86, 0.3)
	else:
		hp_label.modulate = Color(1.0, 0.32, 0.24)

func _chase_destination() -> Vector3:
	if _player == null:
		return global_position
	var destination: Vector3 = _player.global_position
	if _nav_ready and nav_agent != null:
		nav_agent.target_position = destination
		if not nav_agent.is_navigation_finished():
			var next_point: Vector3 = nav_agent.get_next_path_position()
			if next_point.distance_squared_to(global_position) > 0.2:
				return next_point
	return destination

func _steer(desired: Vector3, reach: float) -> Vector3:
	if desired.length_squared() < 0.0001:
		return Vector3.ZERO
	var forward: Vector3 = desired.normalized()
	if not _path_blocked(forward, reach):
		return forward
	var left: Vector3 = forward.rotated(Vector3.UP, 0.95)
	var right: Vector3 = forward.rotated(Vector3.UP, -0.95)
	var left_blocked: bool = _path_blocked(left, reach * 0.8)
	var right_blocked: bool = _path_blocked(right, reach * 0.8)
	if left_blocked and not right_blocked:
		return right
	if right_blocked and not left_blocked:
		return left
	var slide_normal: Vector3 = _wall_normal(forward, reach)
	if slide_normal.length_squared() > 0.001:
		var slid: Vector3 = forward.slide(slide_normal)
		slid.y = 0.0
		if slid.length_squared() > 0.04:
			return slid.normalized()
	return left if not _feeler_blocked(ray_left) else right

func _path_blocked(dir: Vector3, reach: float) -> bool:
	var hit: Dictionary = _raycast(dir, reach)
	if hit.is_empty():
		return false
	return not _is_player_body(hit.get("collider"))

func _wall_normal(dir: Vector3, reach: float) -> Vector3:
	var hit: Dictionary = _raycast(dir, reach)
	if hit.is_empty():
		return Vector3.ZERO
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	normal.y = 0.0
	if normal.length_squared() < 0.001:
		return Vector3.ZERO
	return normal.normalized()

func _raycast(dir: Vector3, reach: float) -> Dictionary:
	var world: World3D = get_world_3d()
	if world == null or dir.length_squared() < 0.0001:
		return {}
	var origin: Vector3 = global_position + Vector3(0.0, 0.7, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir.normalized() * reach, 1)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return world.direct_space_state.intersect_ray(query)

func _feeler_blocked(ray: RayCast3D) -> bool:
	if ray == null:
		return false
	ray.force_raycast_update()
	return ray.is_colliding() and not _is_player_body(ray.get_collider())

func _has_line_of_sight() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if _flat_distance_to_player() > detection_range:
		return false
	var world: World3D = get_world_3d()
	if world == null:
		return false
	var origin: Vector3 = global_position + Vector3(0.0, 1.2, 0.0)
	var target: Vector3 = _player.global_position + Vector3(0.0, 0.9, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, target, 1)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return _is_player_body(hit.get("collider"))

func _flat_to_player() -> Vector3:
	if _player == null or not is_instance_valid(_player):
		return Vector3.ZERO
	var offset: Vector3 = _player.global_position - global_position
	offset.y = 0.0
	return offset

func _flat_distance_to_player() -> float:
	return _flat_to_player().length()

func _set_planar_velocity(dir: Vector3, speed: float) -> void:
	if dir.length_squared() < 0.0001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var heading: Vector3 = dir.normalized()
	velocity.x = heading.x * speed
	velocity.z = heading.z * speed

func _face_velocity(delta: float) -> void:
	var planar: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if planar.length_squared() < 0.04:
		return
	_face_direction(planar, delta, 7.0)

func _face_direction(dir: Vector3, delta: float, weight: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target_angle: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_angle, weight * delta)

func _is_player_body(collider: Object) -> bool:
	return collider is Node and (collider as Node).is_in_group("player")

func _scene_has_nav_region(node: Node) -> bool:
	if node == null:
		return false
	if node is NavigationRegion3D:
		return true
	for child: Node in node.get_children():
		if _scene_has_nav_region(child):
			return true
	return false

func _own_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		var source: Material = mesh_inst.material_override
		if source == null:
			source = mesh_inst.get_active_material(0)
		if source is StandardMaterial3D:
			mesh_inst.material_override = (source as StandardMaterial3D).duplicate()
	for child: Node in node.get_children():
		_own_materials(child)

func _remember_mesh(node_path: String) -> void:
	var mesh_inst: MeshInstance3D = get_node_or_null(node_path) as MeshInstance3D
	if mesh_inst == null:
		return
	var mat: StandardMaterial3D = mesh_inst.material_override as StandardMaterial3D
	if mat == null:
		return
	_body_mats.append(mat)
	_saved_albedo.append(mat.albedo_color)
	_saved_emit_on.append(mat.emission_enabled)
	_saved_emit.append(mat.emission)
	_saved_emit_energy.append(mat.emission_energy_multiplier)

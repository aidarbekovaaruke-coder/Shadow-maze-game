extends CharacterBody3D
class_name DandelionSlime

## Tier 1 swarm enemy. Hops toward the player, squashes on landing, and pops on contact.
## MainLevel has no NavigationRegion3D, so chase movement raycasts and slides along maze walls.
## If a navigation region is added later, the NavigationAgent3D node takes over pathing.

signal health_changed(current_hp: int, maximum_hp: int)
signal damaged(amount: int)
signal died

enum State { PATROL, CHASE, HURT, DEAD }

@export var max_hp: int = 40
@export var move_speed: float = 3.8
@export var damage: int = 8
@export var detection_range: float = 10.0
@export var gravity: float = 22.0
@export var hop_interval: float = 0.8
@export var hop_impulse: float = 4.8
@export var contact_radius: float = 0.95
@export var coin_count: int = 1

var current_hp: int = 40
var current_state: State = State.PATROL

var _player: Node3D = null
var _hop_timer: float = 0.0
var _hurt_timer: float = 0.0
var _recoil_timer: float = 0.0
var _contact_timer: float = 0.0
var _patrol_timer: float = 0.0
var _sight_memory: float = 0.0
var _time: float = 0.0
var _airborne: bool = false
var _nav_ready: bool = false
var _patrol_heading: Vector3 = Vector3(0.0, 0.0, -1.0)
var _scale_tween: Tween = null
var _flash_tween: Tween = null

var _body_mats: Array[StandardMaterial3D] = []
var _saved_albedo: Array[Color] = []
var _saved_emit_on: Array[bool] = []
var _saved_emit: Array[Color] = []
var _saved_emit_energy: Array[float] = []

const COIN_SCENE: PackedScene = preload("res://CoinPickup.tscn")
const PATROL_SPEED_RATIO: float = 0.42
const LOSE_SIGHT_RANGE: float = 1.4

@onready var visual_root: Node3D = $VisualRoot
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
	_hop_timer = randf() * hop_interval
	_patrol_timer = randf_range(0.4, 1.6)
	_patrol_heading = Vector3(sin(randf() * TAU), 0.0, cos(randf() * TAU))
	_own_materials(visual_root)
	for mesh_path: String in ["Body", "Crown/Core", "Crown/PetalFront", "Crown/PetalBack", "Crown/PetalLeft", "Crown/PetalRight", "Crown/PetalTop"]:
		_remember_mesh("VisualRoot/" + mesh_path)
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

	_time += delta
	_hop_timer = maxf(0.0, _hop_timer - delta)
	_recoil_timer = maxf(0.0, _recoil_timer - delta)
	_contact_timer = maxf(0.0, _contact_timer - delta)

	if _player == null or not is_instance_valid(_player):
		_find_player()
	_update_sight(delta)

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.HURT:
			_process_hurt(delta)

	_apply_gravity_and_hop(delta)
	_face_velocity(delta)
	move_and_slide()
	_update_landing_squash()
	if current_state != State.DEAD:
		_try_contact_damage()
		_update_idle_bob()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _update_sight(delta: float) -> void:
	if _has_line_of_sight():
		_sight_memory = 1.25
	else:
		_sight_memory = maxf(0.0, _sight_memory - delta)

func _player_noticed() -> bool:
	return _sight_memory > 0.0 and _flat_distance_to_player() <= detection_range * LOSE_SIGHT_RANGE

func _process_patrol(delta: float) -> void:
	alert_label.visible = false
	if _player_noticed():
		_enter_chase()
		return

	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_patrol_timer = randf_range(1.8, 3.2)
		var yaw: float = rotation.y + randf_range(-1.4, 1.4)
		_patrol_heading = Vector3(sin(yaw), 0.0, cos(yaw))
	var steered: Vector3 = _steer(_patrol_heading, 1.05)
	if steered.length_squared() > 0.01:
		_patrol_heading = steered
	_set_planar_velocity(steered, move_speed * PATROL_SPEED_RATIO)

func _enter_chase() -> void:
	current_state = State.CHASE
	alert_label.text = "!"
	alert_label.visible = true
	var pop: Tween = create_tween()
	pop.tween_property(alert_label, "scale", Vector3(1.35, 1.35, 1.35), 0.1)
	pop.tween_property(alert_label, "scale", Vector3.ONE, 0.12)

func _process_chase(delta: float) -> void:
	if not _player_noticed():
		current_state = State.PATROL
		alert_label.visible = false
		return
	if _recoil_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 6.0 * delta)
		return

	var destination: Vector3 = _chase_destination()
	var to_target: Vector3 = destination - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.04:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var steered: Vector3 = _steer(to_target.normalized(), 1.15)
	_set_planar_velocity(steered, move_speed)

func _process_hurt(delta: float) -> void:
	_hurt_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	if _hurt_timer <= 0.0:
		current_state = State.CHASE if _player_noticed() else State.PATROL

func _apply_gravity_and_hop(delta: float) -> void:
	if is_on_floor():
		var can_hop: bool = current_state == State.CHASE and _recoil_timer <= 0.0 and _hop_timer <= 0.0
		if can_hop:
			velocity.y = hop_impulse
			_hop_timer = hop_interval
			_play_squash(Vector3(1.22, 0.68, 1.22), Vector3(0.84, 1.28, 0.84), 0.06, 0.14)
		elif velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

func _update_landing_squash() -> void:
	if is_on_floor():
		if _airborne:
			_airborne = false
			_play_squash(Vector3(1.28, 0.6, 1.28), Vector3.ONE, 0.05, 0.16)
	else:
		_airborne = true

func _update_idle_bob() -> void:
	if current_state != State.PATROL:
		return
	if _scale_tween != null and _scale_tween.is_running():
		return
	var bob: float = 1.0 + sin(_time * 4.2) * 0.05
	visual_root.scale = Vector3(1.06 / bob, bob, 1.06 / bob)

func _try_contact_damage() -> void:
	if _contact_timer > 0.0 or _player == null or not is_instance_valid(_player):
		return
	if not _touching_player():
		return
	_contact_timer = 0.7
	_recoil_timer = 0.28
	if _player.has_method("take_damage"):
		_player.call("take_damage", float(damage))
	var away: Vector3 = global_position - _player.global_position
	away.y = 0.0
	if away.length_squared() < 0.001:
		away = global_transform.basis.z
	away = away.normalized()
	velocity.x = away.x * 3.6
	velocity.z = away.z * 3.6
	velocity.y = maxf(velocity.y, 2.2)

func _touching_player() -> bool:
	var offset: Vector3 = _player.global_position - global_position
	var horizontal: float = Vector2(offset.x, offset.z).length()
	if horizontal <= contact_radius and absf(offset.y) <= 1.35:
		return true
	for index: int in get_slide_collision_count():
		var collider: Object = get_slide_collision(index).get_collider()
		if _is_player_body(collider):
			return true
	return false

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
	_apply_knockback(knockback_dir, 4.6)
	if current_hp <= 0:
		_die()
		return
	current_state = State.HURT
	_hurt_timer = 0.2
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
	velocity.y = maxf(velocity.y, 1.3)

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
	if _scale_tween != null and _scale_tween.is_running():
		_scale_tween.kill()
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_spawn_death_burst()
	_drop_coins()
	_reward_player("🌼 Dandelion slime popped!", "🌼 Одуванчиковый слизень лопнул!", 8.0)
	var collapse: Tween = create_tween()
	collapse.tween_property(visual_root, "scale", Vector3(1.2, 0.35, 1.2), 0.08)
	collapse.tween_property(visual_root, "scale", Vector3.ZERO, 0.22)
	collapse.tween_interval(0.28)
	collapse.tween_callback(queue_free)

func _spawn_death_burst() -> void:
	if death_burst == null:
		return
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
		var scatter: Vector3 = Vector3(randf_range(-0.35, 0.35), 0.55, randf_range(-0.35, 0.35))
		coin.global_position = global_position + scatter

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
		mat.emission_energy_multiplier = 1.8
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.05)
	_flash_tween.tween_callback(func() -> void:
		for mat: StandardMaterial3D in _body_mats:
			mat.albedo_color = Color(1.0, 0.32, 0.24)
			mat.emission = Color(1.0, 0.2, 0.16)
			mat.emission_energy_multiplier = 1.4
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
	if hp_label == null:
		return
	hp_label.text = "Slime: %d/%d" % [current_hp, max_hp]
	var ratio: float = float(current_hp) / float(maxi(1, max_hp))
	if ratio > 0.5:
		hp_label.modulate = Color(0.4, 1.0, 0.55)
	elif ratio > 0.25:
		hp_label.modulate = Color(1.0, 0.84, 0.28)
	else:
		hp_label.modulate = Color(1.0, 0.34, 0.26)

func _play_squash(squashed: Vector3, stretched: Vector3, down_time: float, up_time: float) -> void:
	if visual_root == null:
		return
	if _scale_tween != null and _scale_tween.is_running():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(visual_root, "scale", squashed, down_time)
	_scale_tween.tween_property(visual_root, "scale", stretched, up_time)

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
	var left: Vector3 = forward.rotated(Vector3.UP, 0.9)
	var right: Vector3 = forward.rotated(Vector3.UP, -0.9)
	var left_blocked: bool = _path_blocked(left, reach * 0.85)
	var right_blocked: bool = _path_blocked(right, reach * 0.85)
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
	if _feeler_blocked(ray_left) and not _feeler_blocked(ray_right):
		return right
	if _feeler_blocked(ray_right) and not _feeler_blocked(ray_left):
		return left
	return left

func _path_blocked(dir: Vector3, reach: float) -> bool:
	var hit: Dictionary = _raycast(dir, reach)
	if hit.is_empty():
		return _feeler_blocked(ray_front) and dir.dot(-global_transform.basis.z) > 0.6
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
	var origin: Vector3 = global_position + Vector3(0.0, 0.4, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir.normalized() * reach, 1)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return world.direct_space_state.intersect_ray(query)

func _feeler_blocked(ray: RayCast3D) -> bool:
	if ray == null:
		return false
	ray.force_raycast_update()
	if not ray.is_colliding():
		return false
	return not _is_player_body(ray.get_collider())

func _has_line_of_sight() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if _flat_distance_to_player() > detection_range:
		return false
	var world: World3D = get_world_3d()
	if world == null:
		return false
	var origin: Vector3 = global_position + Vector3(0.0, 0.45, 0.0)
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
	var target_angle: float = atan2(-planar.x, -planar.z)
	rotation.y = lerp_angle(rotation.y, target_angle, 8.0 * delta)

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

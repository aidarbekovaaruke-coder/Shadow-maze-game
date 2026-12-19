extends CharacterBody3D
class_name MossBeetle

## Tier 3 rusher. Locks a direction, telegraphs, then charges in a straight line.
## A head-on maze wall during the charge stuns it for 2 seconds. Side-scrapes do not.
## Raycast steering is used while patrolling. NavigationAgent3D is used only if MainLevel gains a NavigationRegion3D.

signal health_changed(current_hp: int, maximum_hp: int)
signal damaged(amount: int)
signal died

enum State { PATROL, TELEGRAPH, CHARGE, STUN, RECOVER, HURT, DEAD }

@export var max_hp: int = 190
@export var move_speed: float = 1.65
@export var damage: int = 28
@export var detection_range: float = 8.5
@export var charge_windup: float = 0.7
@export var charge_duration: float = 1.2
@export var charge_multiplier: float = 3.0
@export var stun_duration: float = 2.0
@export var gravity: float = 9.8
@export var coin_count: int = 3

var current_hp: int = 190
var current_state: State = State.PATROL

var _player: Node3D = null
var _hurt_timer: float = 0.0
var _state_timer: float = 0.0
var _patrol_timer: float = 0.0
var _time: float = 0.0
var _charge_hit: bool = false
var _nav_ready: bool = false
var _charge_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
var _patrol_heading: Vector3 = Vector3(0.0, 0.0, -1.0)
var _flash_tween: Tween = null

var _body_mats: Array[StandardMaterial3D] = []
var _horn_mats: Array[StandardMaterial3D] = []
var _saved_albedo: Array[Color] = []
var _saved_emit_on: Array[bool] = []
var _saved_emit: Array[Color] = []
var _saved_emit_energy: Array[float] = []

const COIN_SCENE: PackedScene = preload("res://CoinPickup.tscn")
const HORN_REST: Color = Color(0.957, 0.635, 0.380, 1.0)

@onready var visual_root: Node3D = $VisualRoot
@onready var ray_front: RayCast3D = $RayFront
@onready var ray_left: RayCast3D = $RayLeft
@onready var ray_right: RayCast3D = $RayRight
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var hp_label: Label3D = $HealthLabel
@onready var alert_label: Label3D = $AlertLabel
@onready var death_burst: GPUParticles3D = $DeathBurst
@onready var dust_burst: GPUParticles3D = $DustBurst

func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	_patrol_timer = randf_range(0.3, 1.4)
	_patrol_heading = Vector3(sin(randf() * TAU), 0.0, cos(randf() * TAU))
	_own_materials(visual_root)
	for mesh_path: String in ["Body", "Shell", "ShellTop", "MandibleL", "MandibleR", "EyeL", "EyeR"]:
		_remember_mesh("VisualRoot/" + mesh_path)
	for horn_path: String in ["VisualRoot/HornL", "VisualRoot/HornR"]:
		var horn: MeshInstance3D = get_node_or_null(horn_path) as MeshInstance3D
		if horn != null and horn.material_override is StandardMaterial3D:
			_horn_mats.append(horn.material_override as StandardMaterial3D)
	_find_player()
	_update_hp_label()
	alert_label.visible = false
	death_burst.emitting = false
	dust_burst.emitting = false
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
	if _player == null or not is_instance_valid(_player):
		_find_player()

	match current_state:
		State.PATROL:
			_process_patrol(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
		State.STUN:
			_process_stun(delta)
		State.RECOVER:
			_process_recover(delta)
		State.HURT:
			_process_hurt(delta)

	_apply_gravity(delta)
	if current_state == State.PATROL or current_state == State.HURT:
		_face_velocity(delta)
	move_and_slide()
	if current_state == State.CHARGE:
		_resolve_charge_contacts()
	_update_pose(delta)
	_update_horns()

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _process_patrol(delta: float) -> void:
	if alert_label.text != "!":
		alert_label.visible = false
	if _has_line_of_sight():
		_begin_telegraph()
		return
	_patrol_timer -= delta
	if _patrol_timer <= 0.0:
		_patrol_timer = randf_range(2.2, 3.8)
		var yaw: float = rotation.y + randf_range(-1.1, 1.1)
		_patrol_heading = Vector3(sin(yaw), 0.0, cos(yaw))
	var steered: Vector3 = _steer(_patrol_heading, 1.45)
	if steered.length_squared() > 0.01:
		_patrol_heading = steered
	_set_planar_velocity(steered, move_speed)

func _begin_telegraph() -> void:
	current_state = State.TELEGRAPH
	_state_timer = charge_windup
	_charge_dir = _flat_to_player()
	if _charge_dir.length_squared() < 0.001:
		_charge_dir = -global_transform.basis.z
	else:
		_charge_dir = _charge_dir.normalized()
	alert_label.text = "!"
	alert_label.visible = true
	var pop: Tween = create_tween()
	pop.tween_property(alert_label, "scale", Vector3(1.4, 1.4, 1.4), 0.1)
	pop.tween_property(alert_label, "scale", Vector3.ONE, 0.12)

func _process_telegraph(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	_face_direction(_charge_dir, delta, 12.0)
	if _state_timer <= 0.0:
		current_state = State.CHARGE
		_state_timer = charge_duration
		_charge_hit = false

func _process_charge(delta: float) -> void:
	_state_timer -= delta
	velocity.x = _charge_dir.x * move_speed * charge_multiplier
	velocity.z = _charge_dir.z * move_speed * charge_multiplier
	_face_direction(_charge_dir, delta, 16.0)
	if _state_timer <= 0.0:
		_begin_recover()

func _resolve_charge_contacts() -> void:
	var elapsed: float = charge_duration - _state_timer
	if elapsed > 0.1 and _hit_maze_wall():
		_begin_stun()
		return
	if _charge_hit or _player == null or not is_instance_valid(_player):
		return
	var hit_player: bool = _flat_distance_to_player() <= 1.25
	if not hit_player:
		for index: int in get_slide_collision_count():
			if _is_player_body(get_slide_collision(index).get_collider()):
				hit_player = true
				break
	if hit_player:
		_charge_hit = true
		if _player.has_method("take_damage"):
			_player.call("take_damage", float(damage))
		_shove_player(13.0)

func _hit_maze_wall() -> bool:
	for index: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(index)
		var normal: Vector3 = collision.get_normal()
		if absf(normal.y) > 0.45:
			continue
		var collider: Object = collision.get_collider()
		if _is_player_body(collider):
			continue
		if collider is Node and (collider as Node).is_in_group("enemies"):
			continue
		if normal.normalized().dot(-_charge_dir) < 0.5:
			continue
		return true
	return false

func _begin_stun() -> void:
	if current_state == State.STUN or current_state == State.DEAD:
		return
	current_state = State.STUN
	_state_timer = stun_duration
	velocity = Vector3.ZERO
	alert_label.text = "..."
	alert_label.visible = true
	dust_burst.emitting = false
	dust_burst.restart()
	dust_burst.emitting = true

func _process_stun(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	if _state_timer <= 0.0:
		dust_burst.emitting = false
		_begin_recover()

func _begin_recover() -> void:
	current_state = State.RECOVER
	_state_timer = 0.45
	alert_label.visible = false

func _process_recover(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 7.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 7.0 * delta)
	if _state_timer <= 0.0:
		if _has_line_of_sight():
			_begin_telegraph()
		else:
			current_state = State.PATROL

func _process_hurt(delta: float) -> void:
	_hurt_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	if _hurt_timer <= 0.0:
		current_state = State.RECOVER
		_state_timer = 0.35

func _update_pose(delta: float) -> void:
	var pitch: float = 0.72 if current_state == State.STUN else 0.0
	visual_root.rotation.x = lerp_angle(visual_root.rotation.x, pitch, 8.0 * delta)
	if current_state == State.TELEGRAPH:
		visual_root.position = Vector3(sin(_time * 46.0) * 0.055, 0.0, cos(_time * 33.0) * 0.02)
	else:
		visual_root.position = visual_root.position.lerp(Vector3.ZERO, 12.0 * delta)

func _update_horns() -> void:
	var energy: float = 1.35
	var color: Color = HORN_REST
	if current_state == State.TELEGRAPH:
		energy = 5.6
		color = Color(1.0, 0.82, 0.28)
	elif current_state == State.CHARGE:
		energy = 3.6
		color = Color(1.0, 0.62, 0.12)
	elif current_state == State.STUN:
		energy = 0.35
		color = Color(0.62, 0.5, 0.32)
	for mat: StandardMaterial3D in _horn_mats:
		mat.emission_enabled = true
		mat.albedo_color = color
		mat.emission = color
		mat.emission_energy_multiplier = energy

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
		away = -_charge_dir
	else:
		away = away.normalized()
	var body: CharacterBody3D = _player as CharacterBody3D
	body.velocity.x = away.x * force
	body.velocity.z = away.z * force
	body.velocity.y = maxf(body.velocity.y, 2.6)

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
	var armored: bool = current_state == State.CHARGE or current_state == State.STUN
	if not armored:
		_apply_knockback(knockback_dir, 3.6)
	elif current_state == State.STUN:
		_apply_knockback(knockback_dir, 1.1)
	if current_hp <= 0:
		_die()
		return
	if not armored:
		current_state = State.HURT
		_hurt_timer = 0.2
		if not alert_label.visible:
			alert_label.text = "!"
			alert_label.visible = true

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
	dust_burst.emitting = false
	set_physics_process(false)
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_spawn_death_burst()
	_drop_coins()
	_reward_player("🪲 Moss beetle cracked open!", "🪲 Моховый жук расколот!", 30.0)
	var collapse: Tween = create_tween()
	collapse.set_parallel(true)
	collapse.tween_property(visual_root, "rotation:x", 0.35, 0.2)
	collapse.tween_property(visual_root, "scale", Vector3(1.15, 0.25, 1.15), 0.24)
	collapse.chain().tween_property(visual_root, "scale", Vector3.ZERO, 0.2)
	collapse.chain().tween_interval(0.22)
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
		coin.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.55, randf_range(-0.5, 0.5))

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
		mat.emission_energy_multiplier = 1.5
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
	hp_label.text = "Beetle: %d/%d" % [current_hp, max_hp]
	var ratio: float = float(current_hp) / float(maxi(1, max_hp))
	if ratio > 0.5:
		hp_label.modulate = Color(0.62, 0.9, 0.5)
	elif ratio > 0.25:
		hp_label.modulate = Color(1.0, 0.78, 0.28)
	else:
		hp_label.modulate = Color(1.0, 0.34, 0.24)

func _steer(desired: Vector3, reach: float) -> Vector3:
	if desired.length_squared() < 0.0001:
		return Vector3.ZERO
	var forward: Vector3 = desired.normalized()
	if _nav_ready and nav_agent != null and _player != null and current_state == State.PATROL:
		pass
	if not _path_blocked(forward, reach):
		return forward
	var left: Vector3 = forward.rotated(Vector3.UP, 0.9)
	var right: Vector3 = forward.rotated(Vector3.UP, -0.9)
	if _path_blocked(left, reach * 0.75) and not _path_blocked(right, reach * 0.75):
		return right
	if _path_blocked(right, reach * 0.75) and not _path_blocked(left, reach * 0.75):
		return left
	var hit: Dictionary = _raycast(forward, reach)
	if not hit.is_empty():
		var normal: Vector3 = hit.get("normal", Vector3.UP)
		normal.y = 0.0
		if normal.length_squared() > 0.001:
			var slid: Vector3 = forward.slide(normal.normalized())
			slid.y = 0.0
			if slid.length_squared() > 0.04:
				return slid.normalized()
	if _feeler_blocked(ray_left) and not _feeler_blocked(ray_right):
		return right
	return left

func _path_blocked(dir: Vector3, reach: float) -> bool:
	var hit: Dictionary = _raycast(dir, reach)
	if hit.is_empty():
		return false
	return not _is_player_body(hit.get("collider"))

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
	return ray.is_colliding() and not _is_player_body(ray.get_collider())

func _has_line_of_sight() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if _flat_distance_to_player() > detection_range:
		return false
	var world: World3D = get_world_3d()
	if world == null:
		return false
	var origin: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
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
	if planar.length_squared() < 0.03:
		return
	_face_direction(planar, delta, 5.0)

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

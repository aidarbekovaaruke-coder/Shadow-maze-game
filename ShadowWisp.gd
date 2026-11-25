extends CharacterBody3D
class_name ShadowWisp

## Weak enemy scout: Shadow Wisp (Теневой светляк / Разведчик).
## Fast, low HP, melee shock attack. On defeat drops energy orbs restoring energy.

enum WispState { PATROL, CHASE, ATTACK, HURT, DEAD }

@export var max_hp: float = 48.0
@export var speed: float = 5.6
@export var dive_speed: float = 9.2
@export var attack_damage: float = 14.0
@export var attack_range: float = 1.8
@export var detection_range: float = 13.0
@export var attack_cooldown: float = 1.4

var current_hp: float = 48.0
var current_state: WispState = WispState.PATROL
var _time: float = 0.0
var _attack_timer: float = 0.0
var _orbit_dir: float = 1.0
var _player: Node3D = null

var _orb_mesh: MeshInstance3D
var _wisp_light: OmniLight3D
var _particles: CPUParticles3D
var _hp_label: Label3D

func _init() -> void:
	add_to_group("enemies")
	add_to_group("wisps")

func _ready() -> void:
	current_hp = max_hp
	_build_wisp_visuals()
	_build_collision()
	_find_player()

func _build_wisp_visuals() -> void:
	# Central glowing shadow-lavender orb
	_orb_mesh = MeshInstance3D.new()
	_orb_mesh.name = "WispCore"
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	_orb_mesh.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.48, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.75, 0.55, 1.0, 1.0)
	mat.emission_energy_multiplier = 3.2
	mat.roughness = 0.3
	_orb_mesh.material_override = mat
	_orb_mesh.position.y = 1.2
	add_child(_orb_mesh)

	# Soft omni light
	_wisp_light = OmniLight3D.new()
	_wisp_light.name = "WispLight"
	_wisp_light.light_color = Color(0.78, 0.60, 1.0, 1.0)
	_wisp_light.light_energy = 2.0
	_wisp_light.omni_range = 3.5
	_wisp_light.position.y = 1.2
	add_child(_wisp_light)

	# Shadow / sparkling particles
	_particles = CPUParticles3D.new()
	_particles.name = "WispMotes"
	_particles.amount = 14
	_particles.lifetime = 1.2
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 0.35
	_particles.gravity = Vector3(0.0, 0.4, 0.0)
	_particles.initial_velocity_min = 0.1
	_particles.initial_velocity_max = 0.3
	_particles.color = Color(0.85, 0.70, 1.0, 0.8)
	_particles.position.y = 1.2
	add_child(_particles)

	# Floating HP label
	_hp_label = Label3D.new()
	_hp_label.name = "WispHPLabel"
	_hp_label.position = Vector3(0.0, 1.7, 0.0)
	_hp_label.text = "Wisp: 25/25"
	_hp_label.font_size = 28
	_hp_label.pixel_size = 0.008
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.modulate = Color(0.85, 0.70, 1.0)
	add_child(_hp_label)

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.35
	col.shape = sphere_shape
	col.position.y = 1.2
	add_child(col)

func _find_player() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_player = players[0] as Node3D

func _physics_process(delta: float) -> void:
	if current_state == WispState.DEAD:
		return

	_time += delta
	_attack_timer = maxf(0.0, _attack_timer - delta)

	# Floating hover effect
	if _orb_mesh != null:
		_orb_mesh.position.y = 1.2 + sin(_time * 4.0) * 0.12
		if _wisp_light != null:
			_wisp_light.position.y = _orb_mesh.position.y
		if _particles != null:
			_particles.position.y = _orb_mesh.position.y

	if _player == null or not is_instance_valid(_player):
		_find_player()

	match current_state:
		WispState.PATROL:
			_process_patrol(delta)
		WispState.CHASE:
			_process_chase(delta)
		WispState.ATTACK:
			_process_attack(delta)
		WispState.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
			if _attack_timer <= 0.0:
				current_state = WispState.CHASE

	move_and_slide()

func _process_patrol(delta: float) -> void:
	if _player != null:
		var dist: float = global_position.distance_to(_player.global_position)
		if dist <= detection_range:
			current_state = WispState.CHASE
			return

	# Idle drift
	velocity.x = sin(_time * 1.5) * 0.8
	velocity.z = cos(_time * 1.5) * 0.8

func _process_chase(_delta: float) -> void:
	if _player == null:
		return

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	if dist <= attack_range and _attack_timer <= 0.0:
		_execute_attack()
		return

	# Agile Swarm Orbit: Circle player when in range (2.2m to 5.5m), then dive-bomb
	if dist > 2.0 and dist <= 5.5 and _attack_timer > 0.3:
		var tangent: Vector3 = Vector3(-to_player.z, 0.0, to_player.x).normalized() * _orbit_dir
		var spiral_dir: Vector3 = (tangent * 0.78 + to_player.normalized() * 0.32).normalized()
		velocity.x = spiral_dir.x * speed
		velocity.z = spiral_dir.z * speed
	else:
		# Sharp direct approach / dive
		var approach_speed: float = dive_speed if (_attack_timer <= 0.2 and dist <= 4.0) else speed
		var move_dir: Vector3 = to_player.normalized()
		velocity.x = move_dir.x * approach_speed
		velocity.z = move_dir.z * approach_speed

func _execute_attack() -> void:
	current_state = WispState.ATTACK
	_attack_timer = attack_cooldown
	_orbit_dir = -1.0 if randf() > 0.5 else 1.0

	# Sudden high-speed dive-bomb zap
	if _player != null:
		var dive_dir: Vector3 = (_player.global_position - global_position).normalized()
		dive_dir.y = 0.0
		velocity = dive_dir * dive_speed

	var zap_tween: Tween = create_tween()
	zap_tween.tween_property(_wisp_light, "light_energy", 6.5, 0.08)
	zap_tween.tween_callback(func() -> void:
		if _player != null and global_position.distance_to(_player.global_position) <= attack_range * 1.4:
			if _player.has_method("take_damage"):
				_player.call("take_damage", attack_damage)
	)
	zap_tween.tween_property(_wisp_light, "light_energy", 2.0, 0.22)
	zap_tween.tween_callback(func() -> void:
		current_state = WispState.CHASE
	)

func _process_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)

func take_damage(amount: float) -> void:
	if current_state == WispState.DEAD or amount <= 0.0:
		return

	current_hp = maxf(0.0, current_hp - amount)
	_update_hp()

	# Brilliant White-Gold Damage Flash
	if _orb_mesh != null:
		var mat: StandardMaterial3D = _orb_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 0.98, 0.85)
			mat.emission = Color(2.5, 2.4, 1.8)
			var flash: Tween = create_tween()
			flash.tween_property(mat, "albedo_color", Color(0.72, 0.48, 0.95), 0.14)
			flash.parallel().tween_property(mat, "emission", Color(0.75, 0.55, 1.0), 0.14)

	# Knockback
	if _player != null:
		var knock: Vector3 = (global_position - _player.global_position).normalized()
		knock.y = 0.0
		velocity.x = knock.x * 7.5
		velocity.z = knock.z * 7.5

	_attack_timer = 0.25
	current_state = WispState.HURT

	if current_hp <= 0.0:
		_die()

func _update_hp() -> void:
	if _hp_label != null:
		_hp_label.text = "Wisp: %d/%d" % [int(ceil(current_hp)), int(max_hp)]

func _die() -> void:
	current_state = WispState.DEAD
	velocity = Vector3.ZERO
	if _hp_label != null:
		_hp_label.visible = false

	# Defeat reward: Guarantees energy restore (+35 energy) & +12 coins
	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", 12)

	if _player != null:
		if _player.has_method("restore_energy"):
			_player.call("restore_energy", 35.0)
		var is_ru: bool = (manager != null and str(manager.get("language")) == "RU")
		if _player.has_method("show_map_message"):
			var msg: String = "⚡ Светляк побежден! +35 Энергии & +12 Монет!" if is_ru else "⚡ Wisp Banished! +35 Energy & +12 Gold!"
			_player.call("show_map_message", msg)

	# Burst tween
	var burst: Tween = create_tween()
	burst.set_parallel(true)
	burst.tween_property(_orb_mesh, "scale", Vector3(1.8, 1.8, 1.8), 0.15)
	burst.tween_property(_wisp_light, "light_energy", 6.0, 0.15)
	burst.chain().set_parallel(true)
	burst.tween_property(_orb_mesh, "scale", Vector3.ZERO, 0.2)
	burst.tween_property(_wisp_light, "light_energy", 0.0, 0.2)
	burst.chain().tween_callback(queue_free)

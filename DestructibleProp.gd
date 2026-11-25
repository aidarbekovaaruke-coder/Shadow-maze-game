extends StaticBody3D
class_name DestructibleProp

## Destructible props in the maze: Ancient Vases and Shimmering Crystals.
## Shatters when struck by the player's sword, emitting vibrant sparks and dropping coins.

enum PropType { VASE, CRYSTAL }

@export var prop_type: PropType = PropType.VASE
@export var min_coins: int = 1
@export var max_coins: int = 3
@export var hp: float = 1.0

var _is_destroyed: bool = false
var _mesh_inst: MeshInstance3D
var _light: OmniLight3D
var _crystal_rot_speed: float = 0.0

const COIN_SCENE: PackedScene = preload("res://CoinPickup.tscn")

func _init() -> void:
	add_to_group("destructibles")

func _ready() -> void:
	if not is_in_group("destructibles"):
		add_to_group("destructibles")
	_build_visuals()
	_build_collision()

func _build_visuals() -> void:
	if prop_type == PropType.VASE:
		_build_vase()
	else:
		_build_crystal()

func _build_vase() -> void:
	name = "DestructibleVase"
	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.name = "VaseMesh"

	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.28
	cyl.height = 0.72
	_mesh_inst.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.55, 0.42, 1.0) # Warm terracotta peach #D18C6B
	mat.roughness = 0.75
	_mesh_inst.material_override = mat
	_mesh_inst.position.y = 0.36
	add_child(_mesh_inst)

	# Vase neck rim
	var neck := MeshInstance3D.new()
	var n_cyl := CylinderMesh.new()
	n_cyl.top_radius = 0.26
	n_cyl.bottom_radius = 0.18
	n_cyl.height = 0.18
	neck.mesh = n_cyl
	neck.material_override = mat
	neck.position = Vector3(0.0, 0.72, 0.0)
	add_child(neck)

	# Subtle warm glow inside
	_light = OmniLight3D.new()
	_light.light_color = Color(0.95, 0.82, 0.55, 1.0)
	_light.light_energy = 0.6
	_light.omni_range = 1.8
	_light.position.y = 0.45
	add_child(_light)

func _build_crystal() -> void:
	name = "ShimmeringCrystal"
	_crystal_rot_speed = randf_range(0.3, 0.6)

	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.name = "CrystalMesh"

	var prism := PrismMesh.new()
	prism.size = Vector3(0.36, 0.85, 0.36)
	_mesh_inst.mesh = prism

	var is_lavender: bool = (randf() > 0.5)
	var c_color: Color = Color(0.722, 0.631, 0.851, 0.95) if is_lavender else Color(0.933, 0.824, 0.557, 0.95)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = c_color
	mat.emission_enabled = true
	mat.emission = c_color
	mat.emission_energy_multiplier = 2.4
	mat.roughness = 0.15
	mat.metallic = 0.4
	_mesh_inst.material_override = mat
	_mesh_inst.position.y = 0.42
	add_child(_mesh_inst)

	# Crystal shards surrounding the main spike
	for idx in range(3):
		var shard := MeshInstance3D.new()
		var s_prism := PrismMesh.new()
		s_prism.size = Vector3(0.18, 0.45, 0.18)
		shard.mesh = s_prism
		shard.material_override = mat
		var angle: float = (TAU / 3.0) * float(idx)
		shard.position = Vector3(cos(angle) * 0.16, 0.22, sin(angle) * 0.16)
		shard.rotation = Vector3(sin(angle) * 0.2, angle, cos(angle) * 0.2)
		add_child(shard)

	_light = OmniLight3D.new()
	_light.light_color = c_color
	_light.light_energy = 1.8
	_light.omni_range = 2.8
	_light.position.y = 0.45
	add_child(_light)

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.32
	cap.height = 0.85
	col.shape = cap
	col.position.y = 0.42
	add_child(col)

func _process(delta: float) -> void:
	if _crystal_rot_speed != 0.0 and _mesh_inst != null:
		_mesh_inst.rotate_y(_crystal_rot_speed * delta)

func take_damage(_amount: float = 1.0) -> void:
	if _is_destroyed:
		return
	_is_destroyed = true

	if is_inside_tree():
		_spawn_shatter_sparks()
		_drop_coins()

	# Remove collision immediately so sword doesn't hit twice
	var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		col.queue_free()

	queue_free()

func _spawn_shatter_sparks() -> void:
	if not is_inside_tree():
		return
	var root_node: Node = get_parent()
	if root_node == null:
		return

	var sparks := CPUParticles3D.new()
	sparks.name = "PropShatterSparks"
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.amount = 24
	sparks.lifetime = 0.75
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 75.0
	sparks.initial_velocity_min = 2.5
	sparks.initial_velocity_max = 5.2
	sparks.gravity = Vector3(0, -9.8, 0)

	var is_vase: bool = (prop_type == PropType.VASE)
	sparks.color = Color(0.95, 0.82, 0.55, 1.0) if is_vase else Color(0.78, 0.65, 0.95, 1.0)

	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.05
	p_mesh.height = 0.1
	sparks.mesh = p_mesh

	root_node.add_child(sparks)
	sparks.global_position = global_position + Vector3(0.0, 0.35, 0.0)
	sparks.emitting = true

	# Auto-free particles after lifetime
	var tree := get_tree()
	if tree != null:
		var timer := tree.create_timer(1.2)
		timer.timeout.connect(sparks.queue_free)
	else:
		sparks.queue_free()

func _drop_coins() -> void:
	if not is_inside_tree():
		return
	var root_node: Node = get_parent()
	if root_node == null or COIN_SCENE == null:
		return

	var count: int = randi_range(min_coins, max_coins)
	for i in range(count):
		var coin_node := COIN_SCENE.instantiate()
		if coin_node is Node3D:
			root_node.add_child(coin_node)
			var offset: Vector3 = Vector3(randf_range(-0.4, 0.4), 0.25, randf_range(-0.4, 0.4))
			(coin_node as Node3D).global_position = global_position + offset

extends Area3D
class_name ThornProjectile

## Fast blocky thorn fired by ThornSprout. Flies in a straight line and stops on the player or a maze wall.

signal impacted(target: Node)

@export var speed: float = 16.0
@export var damage: int = 14
@export var max_lifetime: float = 2.2

var direction: Vector3 = Vector3(0.0, 0.0, -1.0)
var _shooter: Node = null
var _exclude: Array[RID] = []
var _life: float = 0.0
var _spent: bool = false

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)

func launch(dir: Vector3, shooter: Node = null) -> void:
	_shooter = shooter
	if shooter is CollisionObject3D:
		_exclude = [(shooter as CollisionObject3D).get_rid()]
	direction = Vector3(dir.x, 0.0, dir.z)
	if direction.length_squared() < 0.0001:
		direction = Vector3(0.0, 0.0, -1.0)
	else:
		direction = direction.normalized()
	if global_position.distance_squared_to(global_position + direction) > 0.0001:
		look_at(global_position + direction, Vector3.UP)

func _physics_process(delta: float) -> void:
	if _spent:
		return
	_life += delta
	if _life >= max_lifetime:
		queue_free()
		return
	var step: Vector3 = direction * speed * delta
	var from: Vector3 = global_position + direction * 0.05
	var to: Vector3 = global_position + step
	var world: World3D = get_world_3d()
	if world != null:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1)
		query.exclude = _exclude
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit: Dictionary = world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.get("position", to)
			_impact(hit.get("collider"))
			return
	global_position = to

func _on_body_entered(body: Node) -> void:
	_impact(body)

func _impact(collider: Object) -> void:
	if _spent or collider == null or collider == self or collider == _shooter:
		return
	if collider is Node and (collider as Node).is_in_group("enemies"):
		return
	_spent = true
	var target: Node = collider as Node if collider is Node else null
	if target != null and target.is_in_group("player") and target.has_method("take_damage"):
		target.call("take_damage", float(damage))
	impacted.emit(target)
	queue_free()

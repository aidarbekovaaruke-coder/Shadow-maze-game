extends StaticBody3D
class_name BossDoor

var unlocked: bool = false
var _visual: CSGBox3D

func _ready() -> void:
	add_to_group("boss_door")
	_visual = CSGBox3D.new()
	_visual.name = "LockedDoor"
	_visual.size = Vector3(3.7, 3.4, 0.35)
	_visual.position.y = 1.7
	_visual.use_collision = false
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.22, 0.13, 1.0)
	material.roughness = 0.82
	_visual.material = material
	add_child(_visual)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "DoorCollision"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(3.7, 3.4, 0.5)
	collision.shape = shape
	collision.position.y = 1.7
	add_child(collision)

func unlock() -> void:
	if unlocked:
		return
	unlocked = true
	queue_free()
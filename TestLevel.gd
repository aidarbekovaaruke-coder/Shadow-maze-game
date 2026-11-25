extends Node3D
class_name TestLevel

## Builds a large maze from CSG blocks and adds decorative clouds.
## The open roof reveals the sky and sun.

const WALL_HEIGHT: float = 3.2
const WALL_THICKNESS: float = 0.45
const CELL_SIZE: float = 6.0
const GRID_HALF: int = 3

@onready var maze_geometry: Node3D = $MazeGeometry
@onready var cloud_group: Node3D = $Clouds

var wall_material: StandardMaterial3D
var floor_material: StandardMaterial3D
var cloud_material: StandardMaterial3D

func _ready() -> void:
	_create_materials()
	_create_maze()
	_create_clouds()
	# Generated walls and clouds are added under their scene nodes.

func _create_materials() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.16, 0.42, 0.20)
	wall_material.roughness = 0.88
	wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.27, 0.31, 0.23)
	floor_material.roughness = 1.0
	cloud_material = StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.95, 0.97, 1.0, 0.94)
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _create_maze() -> void:
	# Create a continuous grass ground beneath all corridors.
	var maze_width: float = CELL_SIZE * float(GRID_HALF * 2 + 1)
	var maze_depth: float = maze_width
	_add_box("Ground", Vector3(0.0, -0.3, 0.0), Vector3(maze_width + 2.0, 0.6, maze_depth + 2.0), floor_material, true)
	var edge: float = maze_width * 0.5
	_add_box("OuterNorth", Vector3(0.0, WALL_HEIGHT * 0.5, -edge), Vector3(maze_width, WALL_HEIGHT, WALL_THICKNESS), wall_material, true)
	_add_box("OuterSouth", Vector3(0.0, WALL_HEIGHT * 0.5, edge), Vector3(maze_width, WALL_HEIGHT, WALL_THICKNESS), wall_material, true)
	_add_box("OuterWest", Vector3(-edge, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICKNESS, WALL_HEIGHT, maze_depth), wall_material, true)
	_add_box("OuterEast", Vector3(edge, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICKNESS, WALL_HEIGHT, maze_depth), wall_material, true)

	# Vertical partitions with alternating passages.
	for grid_x: int in range(-GRID_HALF + 1, GRID_HALF + 1):
		var gap_row: int = posmod(grid_x * 2 + GRID_HALF, GRID_HALF * 2 + 1)
		for row: int in range(-GRID_HALF, GRID_HALF + 1):
			if row == -GRID_HALF + gap_row:
				continue
			var world_x: float = float(grid_x) * CELL_SIZE - CELL_SIZE * 0.5
			var world_z: float = (float(row) - 0.5) * CELL_SIZE
			_add_box("VerticalWall_%d_%d" % [grid_x, row], Vector3(world_x, WALL_HEIGHT * 0.5, world_z), Vector3(WALL_THICKNESS, WALL_HEIGHT, CELL_SIZE), wall_material, true)

	# Horizontal partitions with passages offset from adjacent rows.
	for grid_z: int in range(-GRID_HALF + 1, GRID_HALF + 1):
		var gap_column: int = posmod(grid_z * 3 + GRID_HALF * 2, GRID_HALF * 2 + 1)
		for column: int in range(-GRID_HALF, GRID_HALF + 1):
			if column == -GRID_HALF + gap_column:
				continue
			var world_x: float = (float(column) - 0.5) * CELL_SIZE
			var world_z: float = float(grid_z) * CELL_SIZE - CELL_SIZE * 0.5
			_add_box("HorizontalWall_%d_%d" % [grid_z, column], Vector3(world_x, WALL_HEIGHT * 0.5, world_z), Vector3(CELL_SIZE, WALL_HEIGHT, WALL_THICKNESS), wall_material, true)

func _add_box(box_name: String, box_position: Vector3, box_size: Vector3, material: StandardMaterial3D, collision: bool) -> void:
	var box: CSGBox3D = CSGBox3D.new()
	box.name = box_name
	box.position = box_position
	box.size = box_size
	box.use_collision = collision
	box.material = material
	maze_geometry.add_child(box)

func _create_clouds() -> void:
	# Each cloud is made from several white spheres.
	var cloud_centers: Array[Vector3] = [Vector3(-16.0, 15.0, -18.0), Vector3(4.0, 17.0, -25.0), Vector3(18.0, 14.0, -2.0), Vector3(-5.0, 16.0, 19.0), Vector3(24.0, 18.0, 22.0), Vector3(-25.0, 14.0, 4.0)]
	for cloud_index: int in range(cloud_centers.size()):
		var cloud_root: Node3D = Node3D.new()
		cloud_root.name = "Cloud_%d" % cloud_index
		cloud_root.position = cloud_centers[cloud_index]
		cloud_group.add_child(cloud_root)
		for puff_index: int in range(5):
			var puff: MeshInstance3D = MeshInstance3D.new()
			var sphere: SphereMesh = SphereMesh.new()
			sphere.radius = 2.2 if puff_index == 2 else 1.6
			sphere.height = sphere.radius * 1.5
			puff.mesh = sphere
			puff.material_override = cloud_material
			puff.position = Vector3(float(puff_index - 2) * 1.8, 0.25 if puff_index % 2 == 0 else -0.15, 0.0)
			cloud_root.add_child(puff)

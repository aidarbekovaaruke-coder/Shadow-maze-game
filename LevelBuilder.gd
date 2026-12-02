extends Node3D
class_name LevelBuilder

## Builds the enclosed level from its ASCII map when the scene starts.
## Cells are centered relative to the MainLevel root.
## The original layout is preserved; a small adjustment keeps every row the same width.

const MAP: Array[String] = [
	"#########################",
	"#P..#W......#.....#....C#",
	"#.#.#.#####.#.###.#.###.#",
	"#.#...#...#...#E..#W..#.#",
	"#.#####.#.#####.#####.#.#",
	"#.....#.#...A...#...#...#",
	"#####.#.#########.#.###.#",
	"#C..#.#.....M.....#...#.#",
	"#.#.#.#####.#########.#.#",
	"#.#.S.#F..#.....#.....#.#",
	"#.#####.#.#####.#.#####.#",
	"#W....M.#.....#.#.#...F.#",
	"#.###########.#.#.#.###.#",
	"#.....#...S.#...#W..#..C#",
	"#.###.#.###.#########.#.#",
	"#.#F..#.#K..#...S...K.#.#",
	"#.#.###.#####.#####.###.#",
	"#C..#..C......#...D..B..#",
	"#########################"
]

@export_group("Level Geometry")
@export var TILE_SIZE: float = 4.0
@export var WALL_HEIGHT: float = 4.0
@export var ceiling_thickness: float = 0.35
@export var floor_thickness: float = 0.5
@export var open_sky: bool = true

@export_group("Player")
## Leave empty to find the Player node or a node in the player group.
@export var player_path: NodePath = ^"Player"

@export_group("Prefabs")
@export var enemy_scene: PackedScene = preload("res://Enemy.tscn")
@export var puzzle_scene: PackedScene = preload("res://PuzzleTerminal.tscn")
@export var food_scene: PackedScene = preload("res://Food.tscn")
@export var door_scene: PackedScene = preload("res://BossDoor.tscn")
@export var boss_scene: PackedScene = preload("res://Boss.tscn")
@export var dummy_scene: PackedScene = preload("res://Dummy.tscn")
@export var coin_scene: PackedScene = preload("res://CoinPickup.tscn")

const SecretWallScript: GDScript = preload("res://SecretWall.gd")
const SecretChestScript: GDScript = preload("res://SecretChest.gd")
const DealAltarScript: GDScript = preload("res://DealAltar.gd")
const ShadowWispScript: GDScript = preload("res://ShadowWisp.gd")
const MossArcherScript: GDScript = preload("res://MossArcher.gd")
const MazeKnightScript: GDScript = preload("res://MazeKnight.gd")
const DestructiblePropScript: GDScript = preload("res://DestructibleProp.gd")

@export_group("Colors")
# 60% — Основной цвет (Насыщенный зелёный хаки лабиринт):
# Шалфейно-мятный пол, сочный оливково-зелёный хаки для стен с мягким градиентом
@export var wall_color: Color = Color(0.32, 0.42, 0.16, 1.0) # Rich Khaki Green (#526B29)
@export var floor_color: Color = Color(0.45, 0.57, 0.44, 1.0) # Balanced Sage
@export var ceiling_color: Color = Color(0.24, 0.32, 0.15, 1.0) # Olive Moss

var _geometry_root: Node3D
var _wall_material: StandardMaterial3D
var _floor_material: StandardMaterial3D
var _ceiling_material: StandardMaterial3D
var _flower_ground_material: StandardMaterial3D
var _marker_materials: Dictionary = {}
var _player: Node3D
var _puzzle_count: int = 0
var _boss_door: Node3D
var _map_width: int = 0
var _map_height: int = 0

func _ready() -> void:
	if not _validate_map():
		return
	_create_materials()
	_create_geometry_root()
	_find_player()
	_create_floor_and_ceiling()
	_build_map()
	if open_sky:
		_create_outdoor_garden()
	_create_fireflies_and_pollen()
	_create_maze_decor_and_coins()
	if _player is Player:
		if not (_player as Player).map_fragment_changed.is_connected(_on_map_fragment_changed):
			(_player as Player).map_fragment_changed.connect(_on_map_fragment_changed)
		if (_player as Player).map_fragments >= 5:
			_unlock_boss_door()
	if _puzzle_count != 5:
		push_warning("LevelBuilder: expected exactly five puzzle terminals, found %d." % _puzzle_count)

func _on_map_fragment_changed(fragment_count: int) -> void:
	if fragment_count >= 5:
		_unlock_boss_door()

func _unlock_boss_door() -> void:
	if _boss_door != null and is_instance_valid(_boss_door):
		if _boss_door.has_method("unlock"):
			_boss_door.call("unlock")
		else:
			_boss_door.queue_free()
		_boss_door = null
	if _player is Player:
		(_player as Player).show_map_message("FULL MAP ASSEMBLED! BOSS DOOR UNLOCKED!")

func _validate_map() -> bool:
	if MAP.is_empty():
		push_error("LevelBuilder: MAP must not be empty.")
		return false
	_map_height = MAP.size()
	_map_width = MAP[0].length()
	if _map_width == 0:
		push_error("LevelBuilder: MAP rows must not be empty.")
		return false
	for row_index: int in range(_map_height):
		if MAP[row_index].length() != _map_width:
			push_error("LevelBuilder: row %d has an inconsistent map width." % row_index)
			return false
	return true

func _create_materials() -> void:
	# Walls: Conifer-teal (#3B5249) with vertical gradient (lighter mint at top, deep conifer at base)
	_wall_material = _make_material(wall_color)
	var wall_texture: Texture2D = load("res://assets/textures/wall_gradient.png") as Texture2D
	if wall_texture != null:
		_wall_material.albedo_texture = wall_texture
	_wall_material.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_wall_material.uv1_triplanar = true
	_wall_material.uv1_world_triplanar = true
	_wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wall_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_wall_material.roughness = 0.88

	# Floor: Sage (#8FA89B)
	_floor_material = _make_material(floor_color)
	_floor_material.roughness = 0.95
	_floor_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL

	_ceiling_material = _make_material(ceiling_color)

	# Accent patches / flowers: Muted mint (#A8C6B8)
	_flower_ground_material = _make_material(Color(0.659, 0.776, 0.722, 1.0))

	# 10% Accent colors:
	# Enemies: Smoky-rose (#C87D87)
	_marker_materials["E"] = _make_material(Color(0.784, 0.490, 0.529, 1.0))
	# Puzzles / terminals: Dusty-blue (#7A9EB1)
	_marker_materials["C"] = _make_material(Color(0.478, 0.620, 0.694, 1.0))
	# Food / rations: Pastel-peach (#F2B8A2)
	_marker_materials["F"] = _make_material(Color(0.949, 0.722, 0.635, 1.0))
	# Doors: Pastel-sand (#E8D2A6)
	_marker_materials["D"] = _make_material(Color(0.910, 0.824, 0.651, 1.0))
	# Boss: Deep plum/wine
	_marker_materials["B"] = _make_material(Color(0.65, 0.22, 0.42, 1.0))
	# Wisps / Scouts: Pale Lavender (#B87DE8)
	_marker_materials["W"] = _make_material(Color(0.72, 0.48, 0.95, 1.0))
	# Moss Archer / Medium Ranged: Muted Moss Green (#406550)
	_marker_materials["M"] = _make_material(Color(0.40, 0.65, 0.50, 1.0))
	# Maze Knight / Heavy Shield: Smoky-Rose Steel (#C87D87)
	_marker_materials["K"] = _make_material(Color(0.78, 0.49, 0.53, 1.0))

func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return material

func _create_geometry_root() -> void:
	_geometry_root = Node3D.new()
	_geometry_root.name = "GeneratedLevel"
	add_child(_geometry_root)

func _find_player() -> void:
	var candidate: Node = null
	if get_parent() != null:
		candidate = get_parent().get_node_or_null(player_path)
	if candidate == null:
		candidate = get_node_or_null(player_path)
	if candidate == null:
		candidate = get_parent().find_child("Player", true, false) if get_parent() != null else find_child("Player", true, false)
	if candidate == null:
		var player_nodes: Array[Node] = get_tree().get_nodes_in_group("player")
		if not player_nodes.is_empty():
			candidate = player_nodes[0]
	if candidate is Node3D:
		_player = candidate as Node3D
	else:
		push_warning("LevelBuilder: existing Player not found. Add Player under MainLevel or assign player_path.")

func _create_floor_and_ceiling() -> void:
	var width_m: float = float(_map_width) * TILE_SIZE
	var depth_m: float = float(_map_height) * TILE_SIZE
	var center_x: float = (float(_map_width) - 1.0) * TILE_SIZE * 0.5
	var center_z: float = (float(_map_height) - 1.0) * TILE_SIZE * 0.5
	var floor_box: CSGBox3D = _make_box("GrassGround", Vector3(width_m, floor_thickness, depth_m), _floor_material, true)
	floor_box.material = _floor_material
	floor_box.position = Vector3(center_x, -floor_thickness * 0.5, center_z)
	var flower_cells: Array[Vector2i] = [Vector2i(2, 1), Vector2i(6, 3), Vector2i(10, 7), Vector2i(15, 5), Vector2i(20, 10), Vector2i(4, 14), Vector2i(18, 16), Vector2i(8, 22)]
	for flower_index: int in range(flower_cells.size()):
		var flower_cell: Vector2i = flower_cells[flower_index]
		if flower_cell.x < _map_width and flower_cell.y < _map_height and MAP[flower_cell.y].substr(flower_cell.x, 1) == ".":
			_create_flower_patch(flower_cell, flower_cell.y * _map_width + flower_cell.x)
	for row_index: int in range(_map_height):
		for column_index: int in range(_map_width):
			if MAP[row_index].substr(column_index, 1) == "F":
				_create_flower_patch(Vector2i(column_index, row_index), row_index * _map_width + column_index)
	if not open_sky:
		var ceiling_box: CSGBox3D = _make_box("MazeCeiling", Vector3(width_m, ceiling_thickness, depth_m), _ceiling_material, false)
		ceiling_box.position = Vector3(center_x, WALL_HEIGHT + ceiling_thickness * 0.5, center_z)

func _create_flower_patch(cell: Vector2i, patch_id: int) -> void:
	var flower_patch: CSGBox3D = _make_box("FlowerPatch_%d" % patch_id, Vector3(TILE_SIZE * 0.92, 0.025, TILE_SIZE * 0.92), _flower_ground_material, false)
	flower_patch.position = _cell_to_world(cell.x, cell.y) + Vector3(0.0, 0.012, 0.0)

func _create_outdoor_garden() -> void:
	var center_x: float = (float(_map_width) - 1.0) * TILE_SIZE * 0.5
	var center_z: float = (float(_map_height) - 1.0) * TILE_SIZE * 0.5
	var ground_size: Vector3 = Vector3(float(_map_width) * TILE_SIZE + 24.0, floor_thickness, float(_map_height) * TILE_SIZE + 24.0)
	var garden_floor: CSGBox3D = _make_box("OutdoorGardenGround", ground_size, _floor_material, true)
	garden_floor.position = Vector3(center_x, -floor_thickness * 0.5 - 0.03, center_z)
	var outer_material: StandardMaterial3D = _make_material(Color(0.44, 0.64, 0.38, 1.0))
	outer_material.roughness = 1.0
	var outer_grass: CSGBox3D = _make_box("LawnBeyondMaze", Vector3(ground_size.x + 32.0, 2.0, ground_size.z + 32.0), outer_material, true)
	outer_grass.position = Vector3(center_x, -1.25, center_z)


func _build_map() -> void:
	_puzzle_count = 0
	for row_index: int in range(_map_height):
		for column_index: int in range(_map_width):
			var cell: String = MAP[row_index].substr(column_index, 1)
			var cell_position: Vector3 = _cell_to_world(column_index, row_index)
			match cell:
				"#":
					_build_wall_cell(column_index, row_index, cell_position)
				"P":
					_place_player(cell_position, column_index, row_index)
				"E", "C", "F", "D", "B", "S", "A", "W", "M", "K":
					_place_encounter(cell, cell_position, column_index, row_index)
				".":
					pass
				_:
					push_warning("LevelBuilder: unknown symbol '%s' at cell (%d, %d)." % [cell, column_index, row_index])

func _build_wall_cell(column_index: int, row_index: int, cell_position: Vector3) -> void:
	# Use rectangular wall edges instead of full cubes so adjacent corridors stay open.
	var half_tile: float = TILE_SIZE * 0.5
	var half_wall: float = WALL_HEIGHT * 0.5
	var edges: Array[Dictionary] = [
		{"delta": Vector2i(0, -1), "name": "North", "size": Vector3(TILE_SIZE, WALL_HEIGHT, 0.18)},
		{"delta": Vector2i(0, 1), "name": "South", "size": Vector3(TILE_SIZE, WALL_HEIGHT, 0.18)},
		{"delta": Vector2i(-1, 0), "name": "West", "size": Vector3(0.18, WALL_HEIGHT, TILE_SIZE)},
		{"delta": Vector2i(1, 0), "name": "East", "size": Vector3(0.18, WALL_HEIGHT, TILE_SIZE)}
	]
	for edge: Dictionary in edges:
		var neighbor: Vector2i = Vector2i(column_index, row_index) + edge["delta"] as Vector2i
		if _cell_is_wall(neighbor.x, neighbor.y):
			continue
		var wall: CSGBox3D = _make_box("Wall_%d_%d_%s" % [column_index, row_index, edge["name"]], edge["size"] as Vector3, _wall_material, true)
		var offset: Vector3 = Vector3.ZERO
		match edge["name"]:
			"North":
				offset.z = -half_tile
			"South":
				offset.z = half_tile
			"West":
				offset.x = -half_tile
			"East":
				offset.x = half_tile
		wall.position = cell_position + offset + Vector3(0.0, half_wall, 0.0)

func _cell_is_wall(column_index: int, row_index: int) -> bool:
	if row_index < 0 or row_index >= _map_height or column_index < 0 or column_index >= _map_width:
		return false
	return MAP[row_index].substr(column_index, 1) == "#"

func _cell_to_world(column_index: int, row_index: int) -> Vector3:
	return Vector3((float(column_index) + 0.5) * TILE_SIZE, 0.0, (float(row_index) + 0.5) * TILE_SIZE)

func _place_player(cell_position: Vector3, column_index: int, row_index: int) -> void:
	if _player != null:
		var local_position: Vector3 = cell_position + Vector3(0.0, 1.0, 0.0)
		if _player.get_parent() == self:
			_player.position = local_position
		else:
			var player_parent: Node3D = _player.get_parent() as Node3D
			if player_parent != null:
				_player.position = player_parent.to_local(to_global(local_position))
		# The start cell's right neighbor (+X) is open, so face the camera into that corridor.
		_player.rotation.y = -PI * 0.5
	var lantern: OmniLight3D = OmniLight3D.new()
	lantern.name = "CellLantern_%d_%d" % [column_index, row_index]
	lantern.position = cell_position + Vector3(0.0, 2.8, 0.0)
	lantern.light_color = Color(1.0, 0.88, 0.65, 1.0)
	lantern.light_energy = 0.55
	lantern.omni_range = TILE_SIZE * 2.2
	lantern.shadow_enabled = false
	_geometry_root.add_child(lantern)

	# 1. Onboarding First Coin placed at (2, 1) directly in front of player
	_spawn_coin_pickup(_cell_to_world(2, 1))

	# 2. Movement Rune at player spawn
	_create_in_world_tutorial_rune(_cell_to_world(1, 1) + Vector3(0.8, 0.0, 0.0), "WASD", "Движение", "Move")

	# 3. Training Dummy at (3, 1) with Attack Rune
	if dummy_scene != null:
		var dummy: Node = dummy_scene.instantiate()
		_geometry_root.add_child(dummy)
		if dummy is Node3D:
			(dummy as Node3D).position = _cell_to_world(3, 1)
		_create_in_world_tutorial_rune(_cell_to_world(3, 1) + Vector3(-0.8, 0.0, 0.0), "ЛКМ / LMB", "Удар / Тренировка", "Attack Dummy")

	# 4. Dash Veil & Dash Rune at southern exit toward (1, 2)
	var threshold_pos: Vector3 = (_cell_to_world(1, 1) + _cell_to_world(1, 2)) * 0.5
	_create_dash_veil(threshold_pos)

func _create_in_world_tutorial_rune(pos: Vector3, key_text: String, action_ru: String, action_en: String) -> Node3D:
	var rune_root: Node3D = Node3D.new()
	rune_root.name = "TutorialRune_%s" % key_text.replace(" ", "_").replace("/", "_")
	rune_root.position = pos
	_geometry_root.add_child(rune_root)

	# Stone base disc on the floor
	var disc_instance: CSGBox3D = CSGBox3D.new()
	disc_instance.size = Vector3(1.1, 0.03, 1.1)
	var disc_mat: StandardMaterial3D = StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.24, 0.33, 0.30, 1.0) # Conifer stone
	disc_mat.emission_enabled = true
	disc_mat.emission = Color(0.48, 0.72, 0.62) # Soft mint glow
	disc_mat.emission_energy_multiplier = 0.8
	disc_mat.roughness = 0.9
	disc_instance.material = disc_mat
	disc_instance.position = Vector3(0.0, 0.015, 0.0)
	rune_root.add_child(disc_instance)

	# Floating Diegetic 3D Label
	var label: Label3D = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.font_size = 28
	label.outline_size = 6
	label.outline_modulate = Color(0.05, 0.08, 0.07, 0.95)
	label.modulate = Color(0.96, 0.92, 0.78, 0.95) # Soft pastel ivory-gold
	label.position = Vector3(0.0, 0.55, 0.0)

	var update_text := func() -> void:
		var gm: Node = get_node_or_null("/root/GameManager")
		var is_ru: bool = (gm == null or str(gm.get("language")) == "RU")
		label.text = "[ %s ]\n%s" % [key_text, action_ru if is_ru else action_en]

	update_text.call()
	rune_root.add_child(label)

	var gm_node: Node = get_node_or_null("/root/GameManager")
	if gm_node != null and gm_node.has_signal("language_changed"):
		gm_node.connect("language_changed", func(_lang: String) -> void:
			if is_instance_valid(label):
				update_text.call()
		)

	# Gentle bobbing & pulsing animation
	var t: Tween = rune_root.create_tween().set_loops()
	t.tween_property(label, "position:y", 0.65, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(disc_mat, "emission_energy_multiplier", 1.4, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(label, "position:y", 0.52, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(disc_mat, "emission_energy_multiplier", 0.7, 1.4).set_trans(Tween.TRANS_SINE)

	return rune_root

func _create_dash_veil(pos: Vector3) -> Node3D:
	var veil_root: Node3D = Node3D.new()
	veil_root.name = "DashVeil"
	veil_root.position = pos
	_geometry_root.add_child(veil_root)

	# Low carved stone threshold
	var sill: CSGBox3D = CSGBox3D.new()
	sill.name = "StoneSill"
	sill.size = Vector3(TILE_SIZE * 0.95, 0.08, 0.6)
	var sill_mat: StandardMaterial3D = StandardMaterial3D.new()
	sill_mat.albedo_color = Color(0.24, 0.33, 0.30, 1.0)
	sill_mat.roughness = 0.92
	sill.material = sill_mat
	sill.position = Vector3(0.0, 0.04, 0.0)
	veil_root.add_child(sill)

	# Translucent Ethereal Mist Curtain
	var curtain: CSGBox3D = CSGBox3D.new()
	curtain.name = "VeilCurtain"
	curtain.size = Vector3(TILE_SIZE * 0.88, 2.8, 0.12)
	curtain.position = Vector3(0.0, 1.4, 0.0)
	var c_mat: StandardMaterial3D = StandardMaterial3D.new()
	c_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c_mat.albedo_color = Color(0.72, 0.52, 0.95, 0.38) # Lavender mist
	c_mat.emission_enabled = true
	c_mat.emission = Color(0.68, 0.45, 0.90)
	c_mat.emission_energy_multiplier = 0.85
	c_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	curtain.material = c_mat
	curtain.use_collision = false
	veil_root.add_child(curtain)

	# Ambient rising particles
	var mist_particles: CPUParticles3D = CPUParticles3D.new()
	mist_particles.name = "VeilMist"
	mist_particles.amount = 16
	mist_particles.lifetime = 2.0
	mist_particles.mesh = SphereMesh.new()
	(mist_particles.mesh as SphereMesh).radius = 0.12
	(mist_particles.mesh as SphereMesh).height = 0.24
	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.albedo_color = Color(0.78, 0.60, 0.98, 0.45)
	p_mat.emission_enabled = true
	p_mat.emission = Color(0.85, 0.70, 1.0)
	mist_particles.mesh.material = p_mat
	mist_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist_particles.emission_box_extents = Vector3(TILE_SIZE * 0.4, 0.05, 0.15)
	mist_particles.direction = Vector3(0.0, 1.0, 0.0)
	mist_particles.spread = 12.0
	mist_particles.initial_velocity_min = 0.4
	mist_particles.initial_velocity_max = 0.8
	mist_particles.gravity = Vector3(0.0, 0.08, 0.0)
	mist_particles.position = Vector3(0.0, 0.1, 0.0)
	veil_root.add_child(mist_particles)

	# In-World Rune above the veil
	var rune_label: Label3D = Label3D.new()
	rune_label.name = "DashRuneLabel"
	rune_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rune_label.font_size = 26
	rune_label.outline_size = 6
	rune_label.outline_modulate = Color(0.05, 0.08, 0.07, 0.95)
	rune_label.modulate = Color(0.96, 0.92, 0.78, 0.95)
	rune_label.position = Vector3(0.0, 2.1, -0.2)

	var update_dash_text := func() -> void:
		var gm: Node = get_node_or_null("/root/GameManager")
		var is_ru: bool = (gm == null or str(gm.get("language")) == "RU")
		rune_label.text = "[ ПРОБЕЛ / SPACE / ПКМ ]\nРывок рассеивает дымку" if is_ru else "[ SPACE / RMB / C ]\nDash through the Veil"

	update_dash_text.call()
	veil_root.add_child(rune_label)

	var gm_node: Node = get_node_or_null("/root/GameManager")
	if gm_node != null and gm_node.has_signal("language_changed"):
		gm_node.connect("language_changed", func(_lang: String) -> void:
			if is_instance_valid(rune_label):
				update_dash_text.call()
		)

	# Reactive Area3D
	var area: Area3D = Area3D.new()
	area.name = "VeilArea"
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(TILE_SIZE * 0.9, 2.5, 0.8)
	col.shape = box
	col.position = Vector3(0.0, 1.25, 0.0)
	area.add_child(col)
	veil_root.add_child(area)

	var is_cleared: Array[bool] = [false]

	area.body_entered.connect(func(body: Node3D) -> void:
		if is_cleared[0]:
			return
		if body == _player or body.is_in_group("player"):
			var dashing: bool = bool(body.get("is_dashing"))
			if dashing:
				# Player dashed through! Dissolve the veil with a flourish
				is_cleared[0] = true
				if body.has_method("play_sfx"):
					var sfx_energy: AudioStream = load("res://assets/sounds/sfx_energy_orb.wav") as AudioStream
					body.call("play_sfx", sfx_energy, 1.25, 1.0)
				var dt: Tween = veil_root.create_tween()
				dt.tween_property(c_mat, "albedo_color:a", 0.0, 0.35)
				dt.parallel().tween_property(rune_label, "modulate:a", 0.0, 0.35)
				dt.tween_callback(func() -> void:
					if is_instance_valid(curtain):
						curtain.queue_free()
					if is_instance_valid(rune_label):
						rune_label.queue_free()
					if is_instance_valid(area):
						area.queue_free()
				)
			else:
				# Gentle repel when walking normally
				if "velocity" in body:
					body.velocity.z = -3.2
				# Shimmer warning pulse
				var pt: Tween = veil_root.create_tween()
				pt.tween_property(c_mat, "emission_energy_multiplier", 2.2, 0.1)
				pt.tween_property(c_mat, "emission_energy_multiplier", 0.85, 0.25)
	)

	return veil_root


func _place_encounter(symbol: String, cell_position: Vector3, column_index: int, row_index: int) -> void:
	if symbol == "S":
		_create_secret_alcove(cell_position, column_index, row_index)
		return
	if symbol == "A":
		_create_deal_altar(cell_position)
		return
	if symbol == "W":
		_create_shadow_wisp(cell_position, column_index, row_index)
		return
	if symbol == "M":
		_create_moss_archer(cell_position, column_index, row_index)
		return
	if symbol == "K":
		_create_maze_knight(cell_position, column_index, row_index)
		return

	var prefab: PackedScene = _get_prefab(symbol)
	if prefab != null:
		var instance: Node = prefab.instantiate()
		if instance is Node3D:
			if symbol == "C":
				_puzzle_count += 1
			if symbol == "D":
				_boss_door = instance as Node3D
			_geometry_root.add_child(instance)
			(instance as Node3D).position = cell_position
			instance.name = "%s_%d_%d" % [_symbol_name(symbol), column_index, row_index]
			if symbol == "C" and instance.has_method("configure"):
				instance.call("configure", _puzzle_count)
		else:
			push_warning("LevelBuilder: prefab for '%s' must have a Node3D root; a marker was created instead.")
			instance.free()
			_create_marker(symbol, cell_position, column_index, row_index)
	else:
		if symbol == "C":
			_puzzle_count += 1
			_create_builtin_terminal(cell_position, _puzzle_count)
			return
		if symbol == "F":
			_create_marker(symbol, cell_position, column_index, row_index)
			return
		if symbol == "D":
			_create_builtin_door(cell_position)
			return
		_create_marker(symbol, cell_position, column_index, row_index)

func _create_secret_alcove(cell_position: Vector3, column_index: int, row_index: int) -> void:
	var wall: Node3D = SecretWallScript.new() as Node3D
	wall.name = "SecretWall_%d_%d" % [column_index, row_index]
	wall.position = cell_position
	_geometry_root.add_child(wall)

	var chest: Node3D = SecretChestScript.new() as Node3D
	chest.name = "SecretChest_%d_%d" % [column_index, row_index]
	chest.position = cell_position
	_geometry_root.add_child(chest)

func _create_deal_altar(cell_position: Vector3) -> void:
	var altar: Node3D = DealAltarScript.new() as Node3D
	altar.name = "DealAltar"
	altar.position = cell_position
	_geometry_root.add_child(altar)

func _create_shadow_wisp(cell_position: Vector3, column_index: int, row_index: int) -> void:
	var wisp: Node3D = ShadowWispScript.new() as Node3D
	wisp.name = "ShadowWisp_%d_%d" % [column_index, row_index]
	wisp.position = cell_position
	_geometry_root.add_child(wisp)

func _create_moss_archer(cell_position: Vector3, column_index: int, row_index: int) -> void:
	var archer: Node3D = MossArcherScript.new() as Node3D
	archer.name = "MossArcher_%d_%d" % [column_index, row_index]
	archer.position = cell_position
	_geometry_root.add_child(archer)

func _create_maze_knight(cell_position: Vector3, column_index: int, row_index: int) -> void:
	var knight: Node3D = MazeKnightScript.new() as Node3D
	knight.name = "MazeKnight_%d_%d" % [column_index, row_index]
	knight.position = cell_position
	_geometry_root.add_child(knight)

func _create_builtin_terminal(cell_position: Vector3, id: int) -> void:
	var terminal_scene: PackedScene = load("res://PuzzleTerminal.tscn") as PackedScene
	var terminal: Node = terminal_scene.instantiate()
	terminal.call("configure", id)
	_geometry_root.add_child(terminal)
	(terminal as Node3D).position = cell_position
	terminal.name = "PuzzleTerminal_%d" % id

func _create_builtin_door(cell_position: Vector3) -> void:
	var door_scene_resource: PackedScene = load("res://BossDoor.tscn") as PackedScene
	var door: Node = door_scene_resource.instantiate()
	_geometry_root.add_child(door)
	(door as Node3D).position = cell_position
	door.name = "BossDoor"
	_boss_door = door as Node3D

func _get_prefab(symbol: String) -> PackedScene:
	match symbol:
		"E":
			return enemy_scene
		"C":
			return puzzle_scene
		"F":
			return food_scene
		"D":
			return door_scene if door_scene != null else load("res://BossDoor.tscn") as PackedScene
		"B":
			return boss_scene
	return null

func _symbol_name(symbol: String) -> String:
	match symbol:
		"E":
			return "Enemy"
		"C":
			return "Puzzle"
		"F":
			return "Food"
		"D":
			return "Door"
		"B":
			return "Boss"
		"S":
			return "SecretWall"
		"A":
			return "DealAltar"
		"W":
			return "ShadowWisp"
		"M":
			return "MossArcher"
		"K":
			return "MazeKnight"
	return "Object"

func _create_marker(symbol: String, cell_position: Vector3, column_index: int, row_index: int) -> void:
	var marker_root: Node3D = Node3D.new()
	marker_root.name = "Marker_%s_%d_%d" % [symbol, column_index, row_index]
	marker_root.position = cell_position
	_geometry_root.add_child(marker_root)
	var marker_size: Vector3 = Vector3(TILE_SIZE * 0.5, WALL_HEIGHT * 0.45, TILE_SIZE * 0.5)
	var marker: CSGBox3D = CSGBox3D.new()
	marker.name = "MarkerMesh"
	marker.size = marker_size
	marker.material = _marker_materials[symbol] as StandardMaterial3D
	marker.use_collision = false
	marker.position.y = marker_size.y * 0.5
	var label: Label3D = Label3D.new()
	label.name = "MarkerLabel"
	label.text = _symbol_name(symbol) + " [" + symbol + "]"
	label.position = Vector3(0.0, WALL_HEIGHT * 0.55, 0.0)
	label.font_size = 48
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color.WHITE
	marker_root.add_child(marker)
	marker_root.add_child(label)

func _make_box(box_name: String, box_size: Vector3, box_material: StandardMaterial3D, collision: bool) -> CSGBox3D:
	var box: CSGBox3D = CSGBox3D.new()
	box.name = box_name
	box.size = box_size
	box.material = box_material
	box.use_collision = collision
	_geometry_root.add_child(box)
	return box

func _create_fireflies_and_pollen() -> void:
	var width_m: float = float(_map_width) * TILE_SIZE
	var depth_m: float = float(_map_height) * TILE_SIZE
	var center_x: float = (float(_map_width) - 1.0) * TILE_SIZE * 0.5
	var center_z: float = (float(_map_height) - 1.0) * TILE_SIZE * 0.5

	var fireflies: CPUParticles3D = CPUParticles3D.new()
	fireflies.name = "MazeFireflies"
	fireflies.amount = 80
	fireflies.lifetime = 8.0
	fireflies.preprocess = 4.0
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(width_m * 0.5, WALL_HEIGHT * 0.45, depth_m * 0.5)
	fireflies.position = Vector3(center_x, WALL_HEIGHT * 0.5, center_z)
	fireflies.direction = Vector3(0.1, 0.2, 0.1)
	fireflies.spread = 180.0
	fireflies.gravity = Vector3(0.0, 0.04, 0.0)
	fireflies.initial_velocity_min = 0.2
	fireflies.initial_velocity_max = 0.55

	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.vertex_color_use_as_albedo = true
	p_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var mote_tex: Texture2D = load("res://assets/textures/glow_mote.png") as Texture2D
	if mote_tex != null:
		p_mat.albedo_texture = mote_tex

	var qmesh: QuadMesh = QuadMesh.new()
	qmesh.size = Vector2(0.15, 0.15)
	qmesh.material = p_mat
	fireflies.mesh = qmesh

	# Soft yellow (#FFF0A0) to pale cyan/blue (#7A9EB1) gradient
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 0.94, 0.62, 0.0))
	grad.add_point(0.2, Color(1.0, 0.94, 0.62, 0.85))
	grad.add_point(0.7, Color(0.48, 0.72, 0.86, 0.85))
	grad.set_color(1, Color(0.48, 0.72, 0.86, 0.0))
	fireflies.color_ramp = grad

	_geometry_root.add_child(fireflies)

func _create_maze_decor_and_coins() -> void:
	var open_cells: Array[Vector2i] = []
	for r: int in range(_map_height):
		for c: int in range(_map_width):
			if MAP[r].substr(c, 1) == ".":
				open_cells.append(Vector2i(c, r))

	var deltas: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]

	for cell: Vector2i in open_cells:
		var c: int = cell.x
		var r: int = cell.y
		var world_pos: Vector3 = _cell_to_world(c, r)

		var open_neighbors: int = 0
		for d: Vector2i in deltas:
			var nc: int = c + d.x
			var nr: int = r + d.y
			if nc >= 0 and nc < _map_width and nr >= 0 and nr < _map_height:
				if MAP[nr].substr(nc, 1) != "#":
					open_neighbors += 1

		# Coordinates-based hash for procedural deterministic placement
		var hash_val: int = abs(c * 7919 + r * 65537) % 100

		if open_neighbors == 1:
			# Dead end / corner: spawn glowing pink/gold mushrooms, shimmering crystals, or vases
			var prop_choice: int = hash_val % 4
			if prop_choice == 0:
				_spawn_glowing_mushrooms(world_pos)
			elif prop_choice == 1:
				_spawn_shimmering_crystal(world_pos + Vector3(0.5, 0.0, 0.5))
			elif prop_choice == 2:
				_spawn_destructible_vase(world_pos + Vector3(-0.5, 0.0, -0.5))
			else:
				_spawn_coin_pickup(world_pos)
		elif open_neighbors >= 3:
			# Junction / intersection: destructible vases, crystals, flowers, slabs
			if hash_val < 25:
				_spawn_destructible_vase(world_pos + Vector3(1.1, 0.0, -1.1))
			elif hash_val < 50:
				_spawn_shimmering_crystal(world_pos + Vector3(-1.1, 0.0, 1.1))
			elif hash_val < 75:
				_spawn_flower_bush(world_pos + Vector3(1.1, 0.0, 1.1))
			else:
				_spawn_cracked_stone_slab(world_pos)
		else:
			# Corridor: sprinkle vases, crystals, coins, and lavender flower bushes
			if hash_val < 12:
				_spawn_coin_pickup(world_pos)
			elif hash_val < 22:
				_spawn_destructible_vase(world_pos + Vector3(0.85, 0.0, 0.0))
			elif hash_val < 32:
				_spawn_shimmering_crystal(world_pos + Vector3(-0.85, 0.0, 0.0))
			elif hash_val > 82:
				_spawn_flower_bush(world_pos + Vector3(-1.0, 0.0, 0.8))

func _spawn_coin_pickup(pos: Vector3) -> void:
	if coin_scene != null:
		var coin: Node = coin_scene.instantiate()
		if coin is Node3D:
			(coin as Node3D).position = pos + Vector3(0.0, 0.15, 0.0)
			_geometry_root.add_child(coin)

func _spawn_destructible_vase(pos: Vector3) -> void:
	if DestructiblePropScript != null:
		var vase: Node3D = DestructiblePropScript.new() as Node3D
		vase.set("prop_type", 0) # VASE
		vase.position = pos
		_geometry_root.add_child(vase)

func _spawn_shimmering_crystal(pos: Vector3) -> void:
	if DestructiblePropScript != null:
		var crystal: Node3D = DestructiblePropScript.new() as Node3D
		crystal.set("prop_type", 1) # CRYSTAL
		crystal.position = pos
		_geometry_root.add_child(crystal)

func _spawn_glowing_mushrooms(pos: Vector3) -> void:
	var cluster: Node3D = Node3D.new()
	cluster.name = "GlowingMushroomCluster"
	cluster.position = pos

	# Pastel Gold (#EED28E) or Dusty Rose/Pink (#D98A9C)
	var is_gold: bool = (randf() > 0.5)
	var glow_color: Color = Color(0.933, 0.824, 0.557) if is_gold else Color(0.851, 0.541, 0.612)

	var cap_mat: StandardMaterial3D = StandardMaterial3D.new()
	cap_mat.albedo_color = glow_color
	cap_mat.emission_enabled = true
	cap_mat.emission = glow_color
	cap_mat.emission_energy_multiplier = 2.4

	var stem_mat: StandardMaterial3D = StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.90, 0.92, 0.88)
	stem_mat.roughness = 0.8

	var stem_mesh: CylinderMesh = CylinderMesh.new()
	stem_mesh.top_radius = 0.04
	stem_mesh.bottom_radius = 0.06
	stem_mesh.height = 0.35
	stem_mesh.material = stem_mat

	var cap_mesh: SphereMesh = SphereMesh.new()
	cap_mesh.radius = 0.14
	cap_mesh.height = 0.18
	cap_mesh.material = cap_mat

	var offsets: Array[Vector3] = [
		Vector3(-0.22, 0.0, -0.15),
		Vector3(0.18, 0.0, 0.2),
		Vector3(0.0, 0.0, -0.28)
	]

	for off: Vector3 in offsets:
		var stem: MeshInstance3D = MeshInstance3D.new()
		stem.mesh = stem_mesh
		stem.position = off + Vector3(0.0, 0.175, 0.0)
		cluster.add_child(stem)

		var cap: MeshInstance3D = MeshInstance3D.new()
		cap.mesh = cap_mesh
		cap.position = off + Vector3(0.0, 0.34, 0.0)
		cluster.add_child(cap)

	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0.0, 0.45, 0.0)
	light.light_color = glow_color
	light.light_energy = 1.1
	light.omni_range = 2.6
	cluster.add_child(light)

	_geometry_root.add_child(cluster)

func _spawn_flower_bush(pos: Vector3) -> void:
	var bush: Node3D = Node3D.new()
	bush.name = "FlowerBush"
	bush.position = pos

	var is_lavender: bool = (randf() > 0.4)
	var petal_color: Color = Color(0.722, 0.631, 0.851) if is_lavender else Color(0.949, 0.722, 0.635) # Lavender #B8A1D9 or Peach #F2B8A2

	var flower_mat: StandardMaterial3D = StandardMaterial3D.new()
	flower_mat.albedo_color = petal_color
	flower_mat.emission_enabled = true
	flower_mat.emission = petal_color
	flower_mat.emission_energy_multiplier = 0.4

	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.35, 0.52, 0.42)
	leaf_mat.roughness = 0.9

	var leaf_box: BoxMesh = BoxMesh.new()
	leaf_box.size = Vector3(0.35, 0.18, 0.35)
	leaf_box.material = leaf_mat

	var leaf_inst: MeshInstance3D = MeshInstance3D.new()
	leaf_inst.mesh = leaf_box
	leaf_inst.position = Vector3(0.0, 0.09, 0.0)
	bush.add_child(leaf_inst)

	var petal_mesh: SphereMesh = SphereMesh.new()
	petal_mesh.radius = 0.06
	petal_mesh.height = 0.10
	petal_mesh.material = flower_mat

	var p_offsets: Array[Vector3] = [
		Vector3(-0.1, 0.22, 0.05),
		Vector3(0.12, 0.20, -0.08),
		Vector3(0.02, 0.24, 0.12)
	]
	for p_off: Vector3 in p_offsets:
		var petal: MeshInstance3D = MeshInstance3D.new()
		petal.mesh = petal_mesh
		petal.position = p_off
		bush.add_child(petal)

	_geometry_root.add_child(bush)

func _spawn_cracked_stone_slab(pos: Vector3) -> void:
	var slab_mat: StandardMaterial3D = StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.20, 0.28, 0.25)
	slab_mat.roughness = 0.92

	var slab: CSGBox3D = CSGBox3D.new()
	slab.name = "CrackedSlab"
	slab.size = Vector3(1.6, 0.022, 1.6)
	slab.material = slab_mat
	slab.use_collision = false
	slab.position = pos + Vector3(0.0, 0.011, 0.0)
	_geometry_root.add_child(slab)

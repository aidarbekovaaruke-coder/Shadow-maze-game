extends Control
class_name MazeMapDisplay

var maze_rows: Array[String] = []
var unlocked_fragment_ids: Array[int] = []

func _find_all_symbols(target: String, rows_data: Array[String]) -> Array[Vector2i]:
	var found_cells: Array[Vector2i] = []
	for row_index: int in range(rows_data.size()):
		for column_index: int in range(rows_data[row_index].length()):
			if rows_data[row_index].substr(column_index, 1) == target:
				found_cells.append(Vector2i(column_index, row_index))
	return found_cells

func _fragment_for_cell(cell: Vector2i, terminals: Array[Vector2i]) -> int:
	var nearest_id: int = 1
	var nearest_distance: float = INF
	for index: int in range(terminals.size()):
		var distance: float = Vector2(cell).distance_squared_to(Vector2(terminals[index]))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = index + 1
	return nearest_id

func _find_symbol(target: String, rows_data: Array[String]) -> Vector2i:
	for row_index: int in range(rows_data.size()):
		var column_index: int = rows_data[row_index].find(target)
		if column_index >= 0:
			return Vector2i(column_index, row_index)
	return Vector2i(-1, -1)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2(460.0, 335.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0

func _draw() -> void:
	var rows_data: Array[String] = maze_rows if not maze_rows.is_empty() else LevelBuilder.MAP
	if rows_data.is_empty():
		return
	var columns: int = rows_data[0].length()
	var rows: int = rows_data.size()
	var cell_size: Vector2 = size / Vector2(float(columns), float(rows))
	var font: Font = get_theme_default_font()
	var font_size: int = maxi(7, int(minf(cell_size.x, cell_size.y) * 0.58))
	var terminal_cells: Array[Vector2i] = _find_all_symbols("C", rows_data)
	var exit_cell: Vector2i = _find_symbol("D", rows_data)
	if unlocked_fragment_ids.size() == 5 and exit_cell.x >= 0:
		var exit_position: Vector2 = (Vector2(exit_cell) + Vector2(0.5, 0.5)) * cell_size
		draw_circle(exit_position, maxf(3.0, minf(cell_size.x, cell_size.y) * 0.36), Color(1.0, 0.08, 0.12, 1.0))
		draw_string(font, exit_position + Vector2(5.0, -2.0), "EXIT / BOSS", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 12, Color(1.0, 0.12, 0.14, 1.0))
	for row: int in range(rows):
		for column: int in range(columns):
			var symbol_for_fragment: String = rows_data[row].substr(column, 1)
			var fragment_id_for_cell: int = _fragment_for_cell(Vector2i(column, row), terminal_cells)
			var unlocked: bool = unlocked_fragment_ids.has(fragment_id_for_cell)
			var cell_rect: Rect2 = Rect2(Vector2(float(column) * cell_size.x, float(row) * cell_size.y), cell_size)
			var symbol: String = symbol_for_fragment
			var fill: Color = Color(0.08, 0.12, 0.11, 1.0)
			if symbol == "#" or symbol == "S":
				fill = Color(0.36, 0.50, 0.38, 1.0) if unlocked else Color(0.10, 0.12, 0.12, 1.0)
			elif unlocked:
				fill = Color(0.72, 0.82, 0.64, 1.0)
			draw_rect(cell_rect, fill)
			if unlocked_fragment_ids.size() == 5 and symbol == "D":
				draw_circle(cell_rect.position + cell_size * 0.5, maxf(3.0, minf(cell_size.x, cell_size.y) * 0.34), Color(1.0, 0.12, 0.14, 1.0))
				draw_string(font, cell_rect.position + Vector2(5.0, font_size), "EXIT / BOSS", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 12, Color(1.0, 0.12, 0.14, 1.0))
			if not unlocked:
				draw_rect(cell_rect, Color(0.025, 0.03, 0.035, 0.96))
	for terminal_index: int in range(terminal_cells.size()):
		var terminal_cell: Vector2i = terminal_cells[terminal_index]
		if unlocked_fragment_ids.has(terminal_index + 1):
			continue
		var label_position: Vector2 = Vector2(8.0, (float(terminal_cell.y) + 2.0) * cell_size.y)
		draw_string(font, label_position, "LOCKED FRAGMENT", HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 12, Color(0.85, 0.85, 0.85, 1.0))

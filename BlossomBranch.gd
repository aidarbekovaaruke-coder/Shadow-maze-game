extends Control
class_name BlossomBranch

## Draws stylized blossoms and a branch using simple lines.
func _draw() -> void:
	var branch_bounds: Vector2 = get_size()
	var branch_color: Color = Color(0.19, 0.10, 0.13, 0.95)
	var blossom_color: Color = Color(1.0, 0.58, 0.72, 0.96)
	var twig_color: Color = Color(0.28, 0.15, 0.17, 0.9)
	var root_point: Vector2 = Vector2(branch_bounds.x * 0.15, branch_bounds.y * 0.08)
	var tip_point: Vector2 = Vector2(branch_bounds.x * 0.95, branch_bounds.y * 0.78)
	draw_line(root_point, tip_point, branch_color, 8.0, true)
	draw_line(Vector2(branch_bounds.x * 0.46, branch_bounds.y * 0.35), Vector2(branch_bounds.x * 0.59, branch_bounds.y * 0.02), twig_color, 4.0, true)
	draw_line(Vector2(branch_bounds.x * 0.68, branch_bounds.y * 0.53), Vector2(branch_bounds.x * 0.89, branch_bounds.y * 0.18), twig_color, 4.0, true)
	var blossoms: Array[Vector2] = [Vector2(0.38, 0.18), Vector2(0.55, 0.10), Vector2(0.65, 0.28), Vector2(0.78, 0.14), Vector2(0.84, 0.43), Vector2(0.52, 0.48)]
	for blossom: Vector2 in blossoms:
		var center: Vector2 = Vector2(blossom.x * branch_bounds.x, blossom.y * branch_bounds.y)
		for petal_index: int in range(5):
			var angle: float = TAU * float(petal_index) / 5.0
			draw_circle(center + Vector2(cos(angle), sin(angle)) * 7.0, 5.0, blossom_color, true, -1.0, true)
		draw_circle(center, 2.2, Color(1.0, 0.84, 0.53, 1.0), true, -1.0, true)

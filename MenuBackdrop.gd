extends ColorRect
class_name MenuBackdrop

## Рисует мягкие декоративные ветви и лепестковые группы поверх сохранённого фона.
func _draw() -> void:
	var panel_size: Vector2 = size
	var twig_color: Color = Color(0.17, 0.09, 0.13, 0.92)
	var blossom_color: Color = Color(1.0, 0.57, 0.72, 0.96)
	var points: Array[Vector2] = [Vector2(panel_size.x * 0.18, 0.0), Vector2(panel_size.x * 0.38, panel_size.y * 0.42), Vector2(panel_size.x * 0.68, panel_size.y * 0.72), Vector2(panel_size.x, panel_size.y * 0.92)]
	for index: int in range(points.size() - 1):
		draw_line(points[index], points[index + 1], twig_color, 6.0, true)
	var flowers: Array[Vector2] = [Vector2(0.34, 0.24), Vector2(0.54, 0.48), Vector2(0.79, 0.72), Vector2(0.83, 0.37)]
	for flower: Vector2 in flowers:
		var center: Vector2 = Vector2(flower.x * panel_size.x, flower.y * panel_size.y)
		for petal_index: int in range(5):
			var angle: float = TAU * float(petal_index) / 5.0
			draw_circle(center + Vector2(cos(angle), sin(angle)) * 8.0, 5.0, blossom_color, true, -1.0, true)
		draw_circle(center, 2.0, Color(1.0, 0.87, 0.57, 1.0), true, -1.0, true)

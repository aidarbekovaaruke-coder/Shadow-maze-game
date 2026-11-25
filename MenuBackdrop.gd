extends ColorRect
class_name MenuBackdrop

## Multicolored misty background with labyrinth arches, gradient atmosphere,
## and blooming botanical silhouettes in lavender, peach, dusty rose, and pastel gold.

func _ready() -> void:
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return

	# 1. Base Multi-stop Gradient: Deep Twilight Indigo-Violet to Conifer-Teal
	var top_color: Color = Color(0.063, 0.055, 0.133, 1.0) # Deep twilight violet #100E22
	var mid_color: Color = Color(0.094, 0.145, 0.133, 1.0) # Mist conifer-teal #182522
	var btm_color: Color = Color(0.078, 0.067, 0.122, 1.0) # Shadow lavender #14111F
	var colors: PackedColorArray = PackedColorArray([top_color, top_color, mid_color, mid_color])
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.55), Vector2(0, h * 0.55)
	])
	draw_polygon(points, colors)

	var colors_btm: PackedColorArray = PackedColorArray([mid_color, mid_color, btm_color, btm_color])
	var points_btm: PackedVector2Array = PackedVector2Array([
		Vector2(0, h * 0.55), Vector2(w, h * 0.55), Vector2(w, h), Vector2(0, h)
	])
	draw_polygon(points_btm, colors_btm)

	# 2. Warm Center-Top Golden & Peach Radiant Glow
	# Soft circular glow expanding from upper-center behind the logo
	var glow_center: Vector2 = Vector2(w * 0.5, h * 0.28)
	var glow_radii: Array[float] = [380.0, 240.0, 130.0]
	var glow_colors: Array[Color] = [
		Color(0.722, 0.631, 0.851, 0.08), # Lavender #B8A1D9
		Color(0.949, 0.722, 0.635, 0.11), # Peach #F2B8A2
		Color(0.933, 0.824, 0.557, 0.16)  # Pastel Gold #EED28E
	]
	for i in range(glow_radii.size()):
		draw_circle(glow_center, glow_radii[i], glow_colors[i], true, -1.0, true)

	# 3. Translucent Labyrinth Silhouette Arches in the Distance
	var arch_color: Color = Color(0.051, 0.082, 0.094, 0.52)
	var arch_highlight: Color = Color(0.722, 0.631, 0.851, 0.12) # Soft lavender arch rim

	# Draw 3 Majestic Maze Arches (Left, Center, Right)
	var arch_centers: Array[float] = [w * 0.18, w * 0.5, w * 0.82]
	var arch_widths: Array[float] = [w * 0.22, w * 0.32, w * 0.22]
	var arch_heights: Array[float] = [h * 0.78, h * 0.86, h * 0.78]

	for i in range(arch_centers.size()):
		var cx: float = arch_centers[i]
		var aw: float = arch_widths[i] * 0.5
		var ah: float = arch_heights[i]
		var base_y: float = h

		# Pillars
		draw_rect(Rect2(cx - aw, base_y - ah * 0.65, aw * 0.22, ah * 0.65), arch_color)
		draw_rect(Rect2(cx + aw * 0.78, base_y - ah * 0.65, aw * 0.22, ah * 0.65), arch_color)

		# Arch curvature (arc)
		var arch_pts: PackedVector2Array = PackedVector2Array()
		var rim_pts: PackedVector2Array = PackedVector2Array()
		var segments: int = 24
		var arch_r: float = aw * 0.89
		var arch_center_y: float = base_y - ah * 0.65
		for s in range(segments + 1):
			var angle: float = PI + (PI * float(s) / float(segments))
			var pt: Vector2 = Vector2(cx + cos(angle) * arch_r, arch_center_y + sin(angle) * (ah * 0.35))
			arch_pts.append(pt)
			rim_pts.append(pt)

		arch_pts.append(Vector2(cx + arch_r, base_y))
		arch_pts.append(Vector2(cx - arch_r, base_y))
		var a_colors: PackedColorArray = PackedColorArray()
		for _p in range(arch_pts.size()):
			a_colors.append(arch_color)
		draw_polygon(arch_pts, a_colors)

		# Delicate luminous rim on arch top
		for r_i in range(rim_pts.size() - 1):
			draw_line(rim_pts[r_i], rim_pts[r_i + 1], arch_highlight, 2.5, true)

	# 4. Botanical Vine Branches & Blooming Flowers
	var vine_color: Color = Color(0.12, 0.08, 0.11, 0.88)
	var branches: Array[Array] = [
		[Vector2(w * 0.02, h * 0.0), Vector2(w * 0.14, h * 0.22), Vector2(w * 0.26, h * 0.38), Vector2(w * 0.38, h * 0.44)],
		[Vector2(w * 0.98, h * 0.0), Vector2(w * 0.86, h * 0.24), Vector2(w * 0.74, h * 0.42), Vector2(w * 0.66, h * 0.52)],
		[Vector2(w * 0.0, h * 0.75), Vector2(w * 0.12, h * 0.82), Vector2(w * 0.28, h * 0.92)]
	]

	for branch in branches:
		var b_pts: Array = branch
		for idx in range(b_pts.size() - 1):
			draw_line(b_pts[idx], b_pts[idx + 1], vine_color, 4.0, true)

	# Flower clusters in palette colors: Lavender (#B8A1D9), Peach (#F2B8A2), Dusty Rose (#D98A9C), Gold (#EED28E)
	var flower_defs: Array[Dictionary] = [
		{"pos": Vector2(w * 0.14, h * 0.22), "color": Color(0.722, 0.631, 0.851, 0.95), "size": 6.5}, # Lavender
		{"pos": Vector2(w * 0.26, h * 0.38), "color": Color(0.851, 0.541, 0.612, 0.95), "size": 6.0}, # Dusty Rose
		{"pos": Vector2(w * 0.38, h * 0.44), "color": Color(0.949, 0.722, 0.635, 0.95), "size": 5.5}, # Peach
		{"pos": Vector2(w * 0.86, h * 0.24), "color": Color(0.933, 0.824, 0.557, 0.95), "size": 6.5}, # Gold
		{"pos": Vector2(w * 0.74, h * 0.42), "color": Color(0.722, 0.631, 0.851, 0.95), "size": 6.0}, # Lavender
		{"pos": Vector2(w * 0.66, h * 0.52), "color": Color(0.949, 0.722, 0.635, 0.95), "size": 5.5}, # Peach
		{"pos": Vector2(w * 0.12, h * 0.82), "color": Color(0.851, 0.541, 0.612, 0.95), "size": 6.0}  # Dusty Rose
	]

	var gold_center: Color = Color(0.933, 0.824, 0.557, 1.0)
	for fl in flower_defs:
		var center_pt: Vector2 = fl["pos"]
		var fl_color: Color = fl["color"]
		var fl_size: float = fl["size"]
		for p_idx in range(5):
			var a: float = TAU * float(p_idx) / 5.0
			var p_pos: Vector2 = center_pt + Vector2(cos(a), sin(a)) * (fl_size * 1.5)
			draw_circle(p_pos, fl_size, fl_color, true, -1.0, true)
		draw_circle(center_pt, fl_size * 0.6, gold_center, true, -1.0, true)

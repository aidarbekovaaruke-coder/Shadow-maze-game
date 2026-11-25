extends StaticBody3D
class_name PuzzleTerminal

## Spatial interactive puzzle terminal without text trivia.
## Features:
## 1: Glowing Rune Stones (Simon Says memory sequence)
## 2: Light Prisms / Rotating Mirrors (Angle alignment)
## 3: Concentric Rune Rings (Dial alignment)
## 4: Energy Matrix Circuit (Toggle flow)
## 5: Crystal Nodes Grid (Lights Out neighbor toggle)

@export_range(1, 5) var puzzle_id: int = 1

var _player: Player
var _active: bool = true
var _near_player: bool = false
var _hint_used: bool = false
var _solved: bool = false

const SFX_TRIUMPH: AudioStream = preload("res://assets/sounds/sfx_rank_up.wav")

var _panel: PanelContainer
var _ui_theme: Theme
var _title_label: Label
var _prompt: Label3D
var _instruction_label: Label
var _feedback: Label
var _hint_label: Label
var _hint_button: Button
var _puzzle_container: VBoxContainer

# Puzzle 1: Rune Memory Sequence
var _simon_sequence: Array[int] = [0, 2, 1, 3] # 4 steps
var _player_sequence: Array[int] = []
var _simon_buttons: Array[Button] = []
var _is_playing_sequence: bool = false

# Puzzle 2: Rotating Prisms
var _prism_angles: Array[int] = [0, 90, 270] # 3 prisms (in steps of 90 deg)
var _target_angles: Array[int] = [90, 180, 0]
var _prism_buttons: Array[Button] = []

# Puzzle 3: Concentric Rune Rings
var _ring_values: Array[int] = [1, 3, 2] # 3 dials (0..3)
var _target_rings: Array[int] = [0, 0, 0]
var _ring_buttons: Array[Button] = []

# Puzzle 4: Code matrix
var _circuit_states: Array[bool] = [false, true, false, false]
var _circuit_buttons: Array[Button] = []

# Puzzle 5: Lights Grid (5 nodes)
var _lights: Array[bool] = [false, true, false, true, false]
var _lights_buttons: Array[Button] = []

const SFX_NOTE: AudioStream = preload("res://assets/sounds/ui_click.wav")

const RUNE_COLORS: Array[Color] = [
	Color(0.56, 0.72, 0.65), # 🍃 Earth (Sage #8FA89B)
	Color(0.48, 0.68, 0.85), # 💧 Water (Dusty Blue #7A9EB1)
	Color(0.95, 0.72, 0.64), # 🔥 Flame (Peach #F2B8A2)
	Color(0.95, 0.85, 0.58)  # ⚡ Sun (Pastel Gold #E8D2A6)
]

const RUNE_NAMES_RU: Array[String] = ["🍃 Земля", "💧 Вода", "🔥 Пламя", "⚡ Свет"]
const RUNE_NAMES_EN: Array[String] = ["🍃 Earth", "💧 Water", "🔥 Flame", "⚡ Light"]

func _init() -> void:
	add_to_group("interactable")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_build_terminal_mesh()
	_build_interface()
	_build_prompt()
	_build_bounds()

func configure(id: int) -> void:
	puzzle_id = clampi(id, 1, 5)
	if is_inside_tree() and _title_label != null:
		_setup_puzzle()

func _build_terminal_mesh() -> void:
	if get_node_or_null("TerminalBody") != null:
		return
	var shell := CSGBox3D.new()
	shell.name = "TerminalBody"
	shell.size = Vector3(0.85, 1.35, 0.34)
	shell.position = Vector3(0.0, 0.72, 0.0)
	shell.use_collision = false
	var shell_mat := StandardMaterial3D.new()
	shell_mat.albedo_color = Color(0.12, 0.17, 0.20, 1.0) # Deep slate #1E2A38
	shell_mat.metallic = 0.6
	shell_mat.roughness = 0.3
	shell.material = shell_mat
	add_child(shell)

	var screen := CSGBox3D.new()
	screen.name = "NeonScreen"
	screen.size = Vector3(0.67, 0.85, 0.035)
	screen.position = Vector3(0.0, 0.84, -0.19)
	screen.use_collision = false
	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.15, 0.45, 0.40, 1.0) # Mint/Sage
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.42, 0.82, 0.72, 1.0)
	screen_mat.emission_energy_multiplier = 1.5
	screen.material = screen_mat
	add_child(screen)

	var light := OmniLight3D.new()
	light.name = "TerminalLight"
	light.position = Vector3(0.0, 0.9, -0.4)
	light.light_color = Color(0.55, 0.85, 0.75, 1.0)
	light.light_energy = 1.6
	light.omni_range = 3.6
	add_child(light)

func _build_prompt() -> void:
	_prompt = Label3D.new()
	_prompt.name = "AccessPrompt"
	_prompt.text = "[E] Терминал Головоломки"
	_prompt.position = Vector3(0.0, 2.15, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 28
	_prompt.pixel_size = 0.012
	_prompt.modulate = Color(0.75, 0.95, 0.85)
	_prompt.visible = false
	add_child(_prompt)

	var trigger := Area3D.new()
	trigger.name = "AccessArea"
	trigger.position.y = 0.9
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.6
	col.shape = sphere
	trigger.add_child(col)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)

func _build_bounds() -> void:
	var bounds := CollisionShape3D.new()
	bounds.name = "TerminalCollision"
	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(0.9, 1.4, 0.4)
	bounds.shape = body_shape
	bounds.position = Vector3(0.0, 0.7, 0.0)
	add_child(bounds)

func _build_interface() -> void:
	_ui_theme = load("res://MenuTheme.tres") as Theme
	var layer := CanvasLayer.new()
	layer.name = "TerminalUI"
	add_child(layer)

	_panel = PanelContainer.new()
	_panel.name = "TerminalPanel"
	if _ui_theme != null:
		_panel.theme = _ui_theme
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(520.0, 390.0)
	_panel.visible = false
	layer.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	_title_label = Label.new()
	_title_label.text = "❖ АЛТАРЬ ГОЛОВОЛОМКИ %d ❖" % puzzle_id
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.modulate = Color(0.66, 0.88, 0.78)
	layout.add_child(_title_label)

	_instruction_label = Label.new()
	_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_instruction_label.add_theme_font_size_override("font_size", 19)
	_instruction_label.modulate = Color(0.92, 0.94, 0.96, 0.95)
	layout.add_child(_instruction_label)

	_puzzle_container = VBoxContainer.new()
	_puzzle_container.name = "PuzzleContainer"
	_puzzle_container.add_theme_constant_override("separation", 12)
	layout.add_child(_puzzle_container)

	_feedback = Label.new()
	_feedback.name = "FeedbackLabel"
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.add_theme_font_size_override("font_size", 19)
	layout.add_child(_feedback)

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.visible = false
	_hint_label.modulate = Color(0.96, 0.85, 0.62)
	layout.add_child(_hint_label)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	layout.add_child(action_row)

	_hint_button = Button.new()
	_hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_button.add_theme_font_size_override("font_size", 18)
	_hint_button.text = "ПОДСКАЗКА (-35 Энергии)"
	_hint_button.pressed.connect(_use_hint)
	action_row.add_child(_hint_button)

	var close_button := Button.new()
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.text = "ЗАКРЫТЬ"
	close_button.pressed.connect(close_terminal)
	action_row.add_child(close_button)

	_setup_puzzle()

func _play_tone(pitch: float) -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SFX_NOTE
	sfx.bus = &"SFX"
	sfx.pitch_scale = pitch
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)

func _setup_puzzle() -> void:
	if _puzzle_container == null:
		return
	for c: Node in _puzzle_container.get_children():
		c.queue_free()

	_feedback.text = ""
	_hint_label.visible = false
	_hint_button.disabled = false
	_hint_used = false

	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	var is_ru: bool = (manager == null or str(manager.get("language")) == "RU")

	match puzzle_id:
		1:
			# Puzzle 1: Memory Runes (Simon)
			_title_label.text = "❖ РУНИЧЕСКИЕ КАМНИ ПАМЯТИ ❖" if is_ru else "❖ RUNE MEMORY STONES ❖"
			_instruction_label.text = "Нажмите «ЗАПУСК», запомните последовательность рун и повторите её:" if is_ru else "Press START, memorize the rune sequence and repeat it:"
			_build_simon_puzzle(is_ru)
		2:
			# Puzzle 2: Light Prisms Rotation
			_title_label.text = "❖ ПРИЗМЫ СВЕТА ❖" if is_ru else "❖ LIGHT PRISMS ❖"
			_instruction_label.text = "Вращайте призмы [клик], чтобы направить луч света в центральный замок (все лучи вверх):" if is_ru else "Rotate prisms to channel light into the lock (all beams facing UP):"
			_build_prisms_puzzle(is_ru)
		3:
			# Puzzle 3: Concentric Rune Rings
			_title_label.text = "❖ РУНИЧЕСКИЙ ДИСК ❖" if is_ru else "❖ RUNE DIAL ❖"
			_instruction_label.text = "Вращайте кольца диска, пока все три символа не сойдутся на отметке [0°]:" if is_ru else "Rotate dial rings until all 3 glyphs align at [0°]:"
			_build_rings_puzzle(is_ru)
		4:
			# Puzzle 4: Circuit Matrix
			_title_label.text = "❖ ЭНЕРГЕТИЧЕСКАЯ СЕТЬ ❖" if is_ru else "❖ ENERGY CIRCUIT ❖"
			_instruction_label.text = "Активируйте все 4 кристалла цепи в правильной комбинации:" if is_ru else "Activate all 4 circuit crystals in harmony:"
			_build_circuit_puzzle(is_ru)
		5:
			# Puzzle 5: Lights Grid
			_title_label.text = "❖ СЕТКА КРИСТАЛЛОВ СВЕТА ❖" if is_ru else "❖ CRYSTAL RADIANCE GRID ❖"
			_instruction_label.text = "Зажгите все 5 кристаллов. Нажатие переключает кристалл и соседние узлы:" if is_ru else "Turn all 5 crystals ON. Pressing toggles crystal and adjacent neighbors:"
			_build_lights_puzzle(is_ru)

# ----------------- PUZZLE 1: SIMON RUNES -----------------
func _build_simon_puzzle(is_ru: bool) -> void:
	_simon_buttons.clear()
	_player_sequence.clear()

	var start_btn := Button.new()
	start_btn.text = "▶ ЗАПУСК ПОСЛЕДОВАТЕЛЬНОСТИ" if is_ru else "▶ PLAY SEQUENCE"
	start_btn.custom_minimum_size = Vector2(0, 42)
	start_btn.pressed.connect(_play_simon_sequence)
	_puzzle_container.add_child(start_btn)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_puzzle_container.add_child(grid)

	for i in range(4):
		var btn := Button.new()
		btn.text = RUNE_NAMES_RU[i] if is_ru else RUNE_NAMES_EN[i]
		btn.custom_minimum_size = Vector2(230, 52)
		btn.modulate = RUNE_COLORS[i]
		btn.pressed.connect(_on_simon_btn_pressed.bind(i))
		grid.add_child(btn)
		_simon_buttons.append(btn)

func _play_simon_sequence() -> void:
	if _is_playing_sequence:
		return
	_is_playing_sequence = true
	_player_sequence.clear()
	_feedback.text = "Слушайте и запоминайте..."
	_feedback.modulate = Color(0.95, 0.85, 0.6)

	for i in range(_simon_sequence.size()):
		var rune_idx: int = _simon_sequence[i]
		await get_tree().create_timer(0.45).timeout
		_flash_simon_button(rune_idx)

	await get_tree().create_timer(0.4).timeout
	_feedback.text = "Ваш черед! Повторите 4 руны:"
	_feedback.modulate = Color(0.6, 0.9, 0.7)
	_is_playing_sequence = false

func _flash_simon_button(idx: int) -> void:
	if idx < 0 or idx >= _simon_buttons.size():
		return
	var btn: Button = _simon_buttons[idx]
	var orig_color: Color = RUNE_COLORS[idx]
	btn.modulate = Color.WHITE
	_play_tone(0.85 + idx * 0.22)
	var tween := create_tween()
	tween.tween_property(btn, "modulate", orig_color, 0.3)

func _on_simon_btn_pressed(idx: int) -> void:
	if _is_playing_sequence or _solved:
		return
	_flash_simon_button(idx)
	_player_sequence.append(idx)

	var current_step: int = _player_sequence.size() - 1
	if _player_sequence[current_step] != _simon_sequence[current_step]:
		_feedback.text = "❌ Ошибка в последовательности! Нажмите ЗАПУСК снова."
		_feedback.modulate = Color(1.0, 0.3, 0.3)
		_player_sequence.clear()
		return

	if _player_sequence.size() == _simon_sequence.size():
		_solve()

# ----------------- PUZZLE 2: LIGHT PRISMS -----------------
func _build_prisms_puzzle(is_ru: bool) -> void:
	_prism_buttons.clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_puzzle_container.add_child(row)

	for i in range(3):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 90)
		btn.pressed.connect(_rotate_prism.bind(i))
		row.add_child(btn)
		_prism_buttons.append(btn)
		_update_prism_button(i)

func _rotate_prism(idx: int) -> void:
	if _solved:
		return
	_prism_angles[idx] = (_prism_angles[idx] + 90) % 360
	_play_tone(1.0 + idx * 0.2)
	_update_prism_button(idx)
	_check_prisms_solution()

func _update_prism_button(idx: int) -> void:
	var btn: Button = _prism_buttons[idx]
	var angle: int = _prism_angles[idx]
	var arrow: String = "↑"
	match angle:
		90: arrow = "→"
		180: arrow = "↓"
		270: arrow = "←"
	btn.text = "💎 Призма %d\n[ %s %d° ]" % [idx + 1, arrow, angle]
	if angle == _target_angles[idx]:
		btn.modulate = Color(0.5, 1.0, 0.7)
	else:
		btn.modulate = Color(0.85, 0.75, 0.95)

func _check_prisms_solution() -> void:
	for i in range(3):
		if _prism_angles[i] != _target_angles[i]:
			return
	_solve()

# ----------------- PUZZLE 3: RUNE RINGS -----------------
func _build_rings_puzzle(is_ru: bool) -> void:
	_ring_buttons.clear()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_puzzle_container.add_child(vbox)

	var ring_names: Array[String] = ["Внешнее кольцо", "Среднее кольцо", "Внутреннее кольцо"]
	for i in range(3):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.pressed.connect(_rotate_ring.bind(i))
		vbox.add_child(btn)
		_ring_buttons.append(btn)
		_update_ring_button(i, ring_names[i])

func _rotate_ring(idx: int) -> void:
	if _solved:
		return
	_ring_values[idx] = (_ring_values[idx] + 1) % 4
	_play_tone(0.9 + idx * 0.25)
	var ring_names: Array[String] = ["Внешнее кольцо", "Среднее кольцо", "Внутреннее кольцо"]
	_update_ring_button(idx, ring_names[idx])
	if _ring_values.all(func(v: int) -> bool: return v == 0):
		_solve()

func _update_ring_button(idx: int, ring_name: String) -> void:
	var btn: Button = _ring_buttons[idx]
	var val: int = _ring_values[idx]
	var deg: int = val * 90
	btn.text = "◎ %s: [ %d° ] (Нажмите для поворота)" % [ring_name, deg]
	btn.modulate = Color(0.5, 1.0, 0.7) if val == 0 else Color(0.9, 0.8, 0.6)

# ----------------- PUZZLE 4: CIRCUIT -----------------
func _build_circuit_puzzle(is_ru: bool) -> void:
	_circuit_buttons.clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_puzzle_container.add_child(row)

	for i in range(4):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(100, 75)
		btn.pressed.connect(_toggle_circuit.bind(i))
		row.add_child(btn)
		_circuit_buttons.append(btn)
		_update_circuit_button(i)

func _toggle_circuit(idx: int) -> void:
	if _solved:
		return
	_circuit_states[idx] = not _circuit_states[idx]
	# Toggle adjacent node
	var adj: int = (idx + 1) % 4
	_circuit_states[adj] = not _circuit_states[adj]
	_play_tone(1.1 + idx * 0.15)
	for i in range(4):
		_update_circuit_button(i)
	if _circuit_states.all(func(s: bool) -> bool: return s):
		_solve()

func _update_circuit_button(idx: int) -> void:
	var btn: Button = _circuit_buttons[idx]
	var on: bool = _circuit_states[idx]
	btn.text = "⚡ УЗЕЛ %d\n[ %s ]" % [idx + 1, "АКТИВЕН" if on else "ОТКЛЮЧЕН"]
	btn.modulate = Color(0.4, 1.0, 0.6) if on else Color(0.5, 0.5, 0.6)

# ----------------- PUZZLE 5: LIGHTS GRID -----------------
func _build_lights_puzzle(is_ru: bool) -> void:
	_lights_buttons.clear()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_puzzle_container.add_child(row)

	for i in range(5):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(85, 75)
		btn.pressed.connect(_press_light.bind(i))
		row.add_child(btn)
		_lights_buttons.append(btn)
		_update_light_button(i)

func _press_light(idx: int) -> void:
	if _solved:
		return
	for aff in range(maxi(0, idx - 1), mini(5, idx + 2)):
		_lights[aff] = not _lights[aff]
	_play_tone(1.0 + idx * 0.18)
	for i in range(5):
		_update_light_button(i)
	if _lights.all(func(s: bool) -> bool: return s):
		_solve()

func _update_light_button(idx: int) -> void:
	var btn: Button = _lights_buttons[idx]
	var on: bool = _lights[idx]
	btn.text = "Кристалл %d\n[ %s ]" % [idx + 1, "СВЕТ" if on else "ТЕНЬ"]
	btn.modulate = Color(1.0, 0.88, 0.45) if on else Color(0.35, 0.38, 0.45)

# ----------------- HINTS & SOLVING -----------------
func _use_hint() -> void:
	if _hint_used or _player == null:
		return

	if _player.current_energy >= 35.0:
		_player.consume_energy(35.0)
	elif _player.current_hp > 30:
		_player.take_damage(25.0)
	else:
		_feedback.text = "Недостаточно Энергии или ОЗ для подсказки!"
		_feedback.modulate = Color(1.0, 0.3, 0.3)
		return

	_hint_used = true
	_hint_button.disabled = true

	# Solve or assist one step
	match puzzle_id:
		1:
			_feedback.text = "💡 Руны памяти: 🍃 Земля -> 🔥 Пламя -> 💧 Вода -> ⚡ Свет"
			_feedback.modulate = Color(1.0, 0.9, 0.5)
		2:
			_prism_angles = _target_angles.duplicate()
			for i in range(3): _update_prism_button(i)
			_check_prisms_solution()
		3:
			_ring_values = [0, 0, 0]
			var ring_names: Array[String] = ["Внешнее кольцо", "Среднее кольцо", "Внутреннее кольцо"]
			for i in range(3): _update_ring_button(i, ring_names[i])
			_solve()
		4:
			_circuit_states = [true, true, true, true]
			for i in range(4): _update_circuit_button(i)
			_solve()
		5:
			_lights = [true, true, true, true, true]
			for i in range(5): _update_light_button(i)
			_solve()

func _solve() -> void:
	if _solved or _player == null:
		return
	_solved = true

	# Grant rewards
	_player.collect_map_fragment(puzzle_id)
	_player.restore_energy(50.0)
	_player.add_food(1)

	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", 40)

	var triumph_audio := AudioStreamPlayer.new()
	triumph_audio.stream = SFX_TRIUMPH
	triumph_audio.bus = &"SFX"
	add_child(triumph_audio)
	triumph_audio.play()
	triumph_audio.finished.connect(triumph_audio.queue_free)

	_feedback.text = "✨ РУНЫ АКТИВИРОВАНЫ! ФРАГМЕНТ КАРТЫ ПОЛУЧЕН (+40 🪙 +1 Паек)!"
	_feedback.modulate = Color(0.4, 1.0, 0.6)
	_active = false
	_prompt.visible = false

	var tween := create_tween()
	tween.tween_interval(1.8)
	tween.tween_callback(close_terminal)

func interact(player_node: Node = null) -> void:
	if not _active:
		return
	var resolved_player: Player = player_node as Player if player_node is Player else _player
	if resolved_player != null:
		_player = resolved_player
	_open_terminal()

func _open_terminal() -> void:
	if not _active or _panel == null:
		return
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_terminal() -> void:
	if _panel != null:
		_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_body_entered(body: Node) -> void:
	if body is Player and _active:
		_player = body as Player
		_near_player = true
		_prompt.visible = true

func _on_body_exited(body: Node) -> void:
	if body is Player:
		_near_player = false
		_prompt.visible = false
		if _panel != null and _panel.visible:
			close_terminal()

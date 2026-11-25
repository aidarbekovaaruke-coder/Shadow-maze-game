extends StaticBody3D
class_name DealAltar

## Mystical deal altar offering risk-and-reward trade-offs.
## Player can trade energy or HP for rations, gold, light buffs, or elite enemy challenges.

var _is_used: bool = false
var _player_nearby: bool = false
var _player: Player
var _panel: PanelContainer
var _prompt: Label3D
var _crystal_orb: CSGBox3D
var _altar_light: OmniLight3D
var _time: float = 0.0

const SFX_DEAL: AudioStream = preload("res://assets/sounds/ui_click.wav")

func _init() -> void:
	add_to_group("interactable")

func _ready() -> void:
	_build_altar_mesh()
	_build_ui()
	_build_trigger()

func _build_altar_mesh() -> void:
	# Base Pedestal (Deep twilight stone #2B3A4A)
	var ped_base := CSGBox3D.new()
	ped_base.name = "AltarBase"
	ped_base.size = Vector3(1.2, 0.4, 1.2)
	ped_base.position = Vector3(0.0, 0.2, 0.0)
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.17, 0.23, 0.29, 1.0) # #2B3A4A Deep Evening Blue
	stone_mat.roughness = 0.85
	ped_base.material = stone_mat
	add_child(ped_base)

	# Pillar
	var pillar := CSGBox3D.new()
	pillar.name = "AltarPillar"
	pillar.size = Vector3(0.7, 0.9, 0.7)
	pillar.position = Vector3(0.0, 0.85, 0.0)
	pillar.material = stone_mat
	add_child(pillar)

	# Altar Top Dish
	var dish := CSGBox3D.new()
	dish.name = "AltarTop"
	dish.size = Vector3(1.1, 0.15, 1.1)
	dish.position = Vector3(0.0, 1.35, 0.0)
	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.35, 0.28, 0.48, 1.0)
	rune_mat.metallic = 0.5
	dish.material = rune_mat
	add_child(dish)

	# Floating Mystical Crystal (#684292 / #C87D87 Lavender & Smoky Rose)
	_crystal_orb = CSGBox3D.new()
	_crystal_orb.name = "MysticCrystal"
	_crystal_orb.size = Vector3(0.35, 0.35, 0.35)
	_crystal_orb.position = Vector3(0.0, 1.8, 0.0)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.78, 0.52, 0.92, 1.0)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color(0.78, 0.52, 0.92, 1.0)
	crystal_mat.emission_energy_multiplier = 2.2
	_crystal_orb.material = crystal_mat
	add_child(_crystal_orb)

	# Altar Light
	_altar_light = OmniLight3D.new()
	_altar_light.name = "AltarLight"
	_altar_light.position = Vector3(0.0, 1.9, 0.0)
	_altar_light.light_color = Color(0.75, 0.58, 0.96, 1.0) # Soft lavender
	_altar_light.light_energy = 2.2
	_altar_light.omni_range = 5.0
	add_child(_altar_light)

	# Particles
	var motes := CPUParticles3D.new()
	motes.name = "AltarMotes"
	motes.amount = 16
	motes.lifetime = 2.5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.6
	motes.direction = Vector3(0.0, 1.0, 0.0)
	motes.gravity = Vector3(0.0, 0.3, 0.0)
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.4
	motes.color = Color(0.85, 0.65, 0.98, 0.8)
	motes.position = Vector3(0.0, 1.8, 0.0)
	add_child(motes)

	# Collision
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 1.6, 1.2)
	col.shape = box
	col.position = Vector3(0.0, 0.8, 0.0)
	add_child(col)

	# Prompt
	_prompt = Label3D.new()
	_prompt.name = "PromptLabel"
	_prompt.text = "[E] Алтарь Сделок"
	_prompt.position = Vector3(0.0, 2.35, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 28
	_prompt.pixel_size = 0.012
	_prompt.modulate = Color(0.92, 0.82, 0.98, 1.0)
	_prompt.visible = false
	add_child(_prompt)

func _build_trigger() -> void:
	var area := Area3D.new()
	area.name = "TriggerArea"
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.8
	col.shape = sphere
	col.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "AltarUI"
	add_child(canvas)

	_panel = PanelContainer.new()
	_panel.name = "AltarPanel"
	var theme_res: Theme = load("res://MenuTheme.tres") as Theme
	if theme_res != null:
		_panel.theme = theme_res
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(460.0, 340.0)
	_panel.visible = false
	canvas.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "❖ АЛТАРЬ СДЕЛОК ❖"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(0.85, 0.72, 0.98)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Принеси жертву древней магии лабиринта ради даров выживания:"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.modulate = Color(0.85, 0.90, 0.95, 0.85)
	vbox.add_child(subtitle)

	# Deal Button 1: Energy -> Food & Gold
	var btn1 := Button.new()
	btn1.name = "DealEnergyBtn"
	btn1.text = "⚡ ЖЕРТВА ЭНЕРГИИ (-35 Энергии)\n-> Получить +2 Пайка и +45 Монет"
	btn1.custom_minimum_size = Vector2(0, 52)
	btn1.pressed.connect(_on_deal_energy)
	vbox.add_child(btn1)

	# Deal Button 2: HP -> Radiance Blessing
	var btn2 := Button.new()
	btn2.name = "DealHPBtn"
	btn2.text = "♥ ЖЕРТВА КРОВИ (-20 HP)\n-> Благословение Света (+5м радиус света & +100 Энергии)"
	btn2.custom_minimum_size = Vector2(0, 52)
	btn2.pressed.connect(_on_deal_hp)
	vbox.add_child(btn2)

	# Deal Button 3: Summon Elite Guardian
	var btn3 := Button.new()
	btn3.name = "DealSummonBtn"
	btn3.text = "⚔ ВЫЗОВ ТЕНИ (Призыв Элитного Стража)\n-> Победа дает +70 Монет и гарантированный Паек"
	btn3.custom_minimum_size = Vector2(0, 52)
	btn3.pressed.connect(_on_deal_summon)
	vbox.add_child(btn3)

	# Deal Button 4: Consecration & Banking Gold
	var btn4 := Button.new()
	btn4.name = "DealBankBtn"
	btn4.text = "⚜ ОСВЯЩЕНИЕ АЛТАРЯ (Запечатать золото)\n-> Обезопасить всё добытое в походе золото от потери при гибели (+25 ⚡)"
	btn4.custom_minimum_size = Vector2(0, 52)
	btn4.pressed.connect(_on_deal_bank)
	vbox.add_child(btn4)

	var close_btn := Button.new()
	close_btn.text = "ОТОЙТИ ОТ АЛТАРЯ"
	close_btn.pressed.connect(_close_altar)
	vbox.add_child(close_btn)

func _process(delta: float) -> void:
	_time += delta
	if _crystal_orb != null:
		_crystal_orb.rotate_y(1.2 * delta)
		_crystal_orb.rotate_x(0.6 * delta)
		_crystal_orb.position.y = 1.8 + sin(_time * 2.5) * 0.08
	if _altar_light != null:
		_altar_light.light_energy = 2.2 + sin(_time * 3.0) * 0.4

func _on_body_entered(body: Node) -> void:
	if _is_used:
		return
	if body is Player or body.is_in_group("player"):
		_player = body as Player
		_player_nearby = true
		_prompt.visible = true

func _on_body_exited(body: Node) -> void:
	if body is Player or body.is_in_group("player"):
		_player_nearby = false
		_prompt.visible = false
		_close_altar()

func interact(player: Node) -> void:
	if _is_used:
		return
	if player is Player:
		_player = player as Player
	_open_altar()

func _open_altar() -> void:
	if _panel != null:
		_panel.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_altar() -> void:
	if _panel != null:
		_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _play_sfx() -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SFX_DEAL
	sfx.bus = &"SFX"
	sfx.pitch_scale = 1.3
	add_child(sfx)
	sfx.play()

func _on_deal_energy() -> void:
	if _player == null or _is_used:
		return
	if _player.current_energy < 35.0:
		if _player.has_method("show_map_message"):
			_player.show_map_message("Недостаточно энергии для этой сделки!")
		return

	_is_used = true
	_player.consume_energy(35.0)
	_player.add_food(2)

	var manager: Node = get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if manager != null and manager.has_method("add_coins"):
		manager.call("add_coins", 45)

	_play_sfx()
	if _player.has_method("show_map_message"):
		_player.show_map_message("Сделка заключена! Получено: +2 Пайка и +45 Монет!")
	_finalize_altar()

func _on_deal_hp() -> void:
	if _player == null or _is_used:
		return
	if _player.current_hp <= 20:
		if _player.has_method("show_map_message"):
			_player.show_map_message("Слишком мало здоровья для жертвы крови!")
		return

	_is_used = true
	_player.take_damage(20.0)
	_player.restore_energy(100.0)
	# Expand base light range as blessing
	_player.base_light_range += 4.0

	_play_sfx()
	if _player.has_method("show_map_message"):
		_player.show_map_message("Благословение получено! Радиус света увеличен и Энергия полна!")
	_finalize_altar()

func _on_deal_summon() -> void:
	if _player == null or _is_used:
		return
	_is_used = true

	# Spawn an elite enemy near altar
	var enemy_scene: PackedScene = load("res://Enemy.tscn") as PackedScene
	if enemy_scene != null:
		var enemy_inst: Node = enemy_scene.instantiate()
		get_parent().add_child(enemy_inst)
		if enemy_inst is Node3D:
			(enemy_inst as Node3D).global_position = global_position + Vector3(2.5, 0.0, 2.5)
		if enemy_inst is Enemy:
			(enemy_inst as Enemy).max_hp = 120.0
			(enemy_inst as Enemy).current_hp = 120.0
			(enemy_inst as Enemy).attack_damage = 22.0

	_play_sfx()
	if _player.has_method("show_map_message"):
		_player.show_map_message("⚔ Элитный Теневой Страж призван! Одолей его ради сокровищ!")
	_finalize_altar()

func _on_deal_bank() -> void:
	if _player == null:
		return
	if _player.has_method("bank_coins"):
		_player.call("bank_coins")
	_play_sfx()
	_finalize_altar()

func _finalize_altar() -> void:
	_close_altar()
	_prompt.visible = false
	if _crystal_orb != null:
		var crystal_mat: StandardMaterial3D = _crystal_orb.material as StandardMaterial3D
		if crystal_mat != null:
			crystal_mat.emission = Color(0.4, 0.6, 0.5)
	if _altar_light != null:
		_altar_light.light_color = Color(0.4, 0.7, 0.6)

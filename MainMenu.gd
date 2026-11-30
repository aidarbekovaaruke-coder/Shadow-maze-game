extends Control
class_name MainMenu

const LEVEL_ONE_PATH: String = "res://MainLevel.tscn"

# Node references
@onready var manager: Node = _resolve_game_manager()

func _resolve_game_manager() -> Node:
	if not is_inside_tree():
		return null
	if get_parent() != null:
		var gm2: Node = get_parent().get_node_or_null("GameManager")
		if gm2 != null:
			return gm2
	if get_tree() != null and get_tree().root != null:
		var gm: Node = get_tree().root.get_node_or_null("GameManager")
		if gm != null:
			return gm
	return get_node_or_null("/root/GameManager")
@onready var notice_label: Label = get_node_or_null("NoticeLabel") as Label
@onready var stats_text: Label = get_node_or_null("StatsBox/StatsText") as Label
@onready var game_title: Label = get_node_or_null("GameTitle") as Label

# Buttons
@onready var play_button: Button = (get_node_or_null("CenterRow/MenuLayout/PlayButton") if get_node_or_null("CenterRow/MenuLayout/PlayButton") else find_child("PlayButton", true, false)) as Button
@onready var characters_button: Button = (get_node_or_null("CenterRow/MenuLayout/CharactersButton") if get_node_or_null("CenterRow/MenuLayout/CharactersButton") else find_child("CharactersButton", true, false)) as Button
@onready var shop_button: Button = get_node_or_null("BottomButtons/ShopButton") as Button
@onready var settings_button: Button = get_node_or_null("BottomButtons/SettingsButton") as Button
@onready var codex_button: Button = get_node_or_null("BottomButtons/CodexButton") as Button
@onready var trophies_button: Button = get_node_or_null("BottomButtons/TrophiesButton") as Button
@onready var earn_coins_button: Button = get_node_or_null("BottomButtons/EarnCoinsButton") as Button
@onready var exit_button: Button = get_node_or_null("ExitButton") as Button
@onready var controls_button: Button = get_node_or_null("ControlsButton") as Button

# Panels
@onready var character_panel: Control = get_node_or_null("CharacterSelectPanel") as Control
@onready var level_panel: Control = get_node_or_null("LevelSelectPanel") as Control
@onready var settings_panel: Control = get_node_or_null("SettingsPanel") as Control
@onready var codex_panel: Control = get_node_or_null("CodexPanel") as Control
@onready var trophies_panel: Control = get_node_or_null("TrophiesPanel") as Control
@onready var controls_panel: Control = get_node_or_null("ControlsPanel") as Control
@onready var sword_shop_panel: Control = get_node_or_null("SwordShopPanel") as Control

# Sword Showcase & Armory Controls
@onready var sword_showcase: Control = find_child("SwordShowcase", true, false) as Control
@onready var sword_display: SubViewportContainer = find_child("SwordDisplay", true, false) as SubViewportContainer
@onready var sword_root: Node3D = find_child("SwordRoot", true, false) as Node3D
@onready var sword_title_label: Label = find_child("SwordTitleLabel", true, false) as Label
@onready var sword_rank_label: Label = find_child("SwordRankLabel", true, false) as Label
@onready var sword_armory_hint: Button = find_child("SwordArmoryHint", true, false) as Button
@onready var sword_click_button: Button = find_child("SwordClickButton", true, false) as Button
@onready var shop_title: Label = get_node_or_null("SwordShopPanel/ShopMargin/ShopVBox/HeaderBox/ShopTitle") as Label
@onready var shop_coins_label: Label = get_node_or_null("SwordShopPanel/ShopMargin/ShopVBox/HeaderBox/ShopCoinsLabel") as Label
@onready var shop_subtitle: Label = get_node_or_null("SwordShopPanel/ShopMargin/ShopVBox/ShopSubtitle") as Label
@onready var swords_cards_container: HBoxContainer = get_node_or_null("SwordShopPanel/ShopMargin/ShopVBox/SwordsScroll/SwordsCardsContainer") as HBoxContainer
@onready var shop_close_button: Button = get_node_or_null("SwordShopPanel/ShopMargin/ShopVBox/ShopCloseButton") as Button

# Character Select Controls
@onready var girl_button: Button = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterChoices/CharacterButtons/GirlChoiceButton") as Button
@onready var boy_button: Button = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterChoices/CharacterButtons/BoyChoiceButton") as Button
@onready var girl_desc: Label = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterChoices/CharacterButtons/GirlDesc") as Label
@onready var boy_desc: Label = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterChoices/CharacterButtons/BoyDesc") as Label
@onready var character_panel_title: Label = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterTitle") as Label
@onready var character_back_button: Button = get_node_or_null("CharacterSelectPanel/CharacterPanelContent/CharacterBackButton") as Button
@onready var character_preview_root: Node3D = find_child("CharacterPreviewRoot", true, false) as Node3D
@onready var active_char_name: Label = find_child("ActiveCharName", true, false) as Label
@onready var active_char_role: Label = find_child("ActiveCharRole", true, false) as Label
@onready var active_char_quote: Label = find_child("ActiveCharQuote", true, false) as Label

const GIRL_SCENE: PackedScene = preload("res://characters/GirlCharacter.tscn")
const BOY_SCENE: PackedScene = preload("res://characters/BoyCharacter.tscn")
var _current_char_preview: Node3D = null

# Sound effects matching the game's theme
const SFX_CLICK: AudioStream = preload("res://assets/sounds/ui_click.wav")
const SFX_CHAR_SELECT: AudioStream = preload("res://assets/sounds/ui_char_select.wav")
const SFX_TOGGLE: AudioStream = preload("res://assets/sounds/ui_toggle.wav")
const SFX_BACK: AudioStream = preload("res://assets/sounds/ui_back.wav")
const SFX_RANK_UP: AudioStream = preload("res://assets/sounds/sfx_rank_up.wav")
const SFX_COIN: AudioStream = preload("res://assets/sounds/sfx_coin_1.wav")

# Level Select Controls
@onready var level_grid: GridContainer = get_node_or_null("LevelSelectPanel/PanelMargin/PanelContent/LevelGrid") as GridContainer
@onready var level_back_button: Button = get_node_or_null("LevelSelectPanel/PanelMargin/PanelContent/CloseLevelButton") as Button

# Settings Controls
@onready var music_slider: HSlider = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/MusicSlider") as HSlider
@onready var music_value: Label = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/MusicValue") as Label
@onready var sfx_slider: HSlider = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/SfxSlider") as HSlider
@onready var sfx_value: Label = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/SfxValue") as Label
@onready var mute_button: CheckButton = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/MuteButton") as CheckButton
@onready var language_button: Button = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/LanguageButton") as Button
@onready var fullscreen_button: Button = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/FullscreenButton") as Button
@onready var vsync_button: Button = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/VsyncButton") as Button
@onready var reset_button: Button = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/ResetProgressButton") as Button
@onready var settings_back_button: Button = get_node_or_null("SettingsPanel/SettingsMargin/SettingsContent/CloseSettingsButton") as Button

# Other Panel Controls
@onready var codex_back_button: Button = get_node_or_null("CodexPanel/CodexContent/BackButton") as Button
@onready var trophies_title: Label = get_node_or_null("TrophiesPanel/TrophiesMargin/TrophiesContent/TrophiesTitle") as Label
@onready var trophies_list: VBoxContainer = get_node_or_null("TrophiesPanel/TrophiesMargin/TrophiesContent/TrophiesScroll/TrophyList") as VBoxContainer
@onready var trophies_back_button: Button = get_node_or_null("TrophiesPanel/TrophiesMargin/TrophiesContent/BackButton") as Button
@onready var controls_back_button: Button = get_node_or_null("ControlsPanel/ControlsMargin/ControlsContent/CloseControlsButton") as Button

# Audio
@onready var bg_music: AudioStreamPlayer = get_node_or_null("BackgroundMusic") as AudioStreamPlayer
@onready var hover_sound: AudioStreamPlayer = get_node_or_null("HoverSound") as AudioStreamPlayer
@onready var click_sound: AudioStreamPlayer = get_node_or_null("ClickSound") as AudioStreamPlayer
 
var _notice_tween: Tween

const TEXT_EN: Dictionary = {
	"game_title": "SHADOW MAZE",
	"play": "PLAY",
	"characters": "CHARACTERS",
	"settings": "SETTINGS",
 	"codex": "CODEX",
	"trophies": "TROPHIES",
	"exit": "EXIT",
	"controls": "CONTROLS",
	"shop": "SHOP",
	"earn_coins": "EARN COINS",
	"back": "BACK",
	"close": "CLOSE",
	"active_char": "Active Character: %s",
	"levels_unlocked": "Levels Unlocked: %d / %d",
	"bosses_defeated": "Bosses Defeated: %d / %d",
	"coins": "Coins: %d",
	"music_volume": "MUSIC VOLUME",
	"sfx_volume": "SFX VOLUME",
	"mute": "MUTE ALL AUDIO",
	"language": "LANGUAGE: ENGLISH",
	"reset": "RESET PROGRESS",
	"reset_done": "Progress has been reset!",
	"shop_soon": "Shop will be available soon!",
	"coins_soon": "Minigame will be available soon!",
	"level": "Level %d",
	"locked": "Locked",
	"ach_first_step": "First Step - Start the journey",
	"ach_first_blood": "First Blood - Defeat an enemy",
	"ach_big_brain": "Big Brain - Solve a puzzle",
	"ach_maze_conqueror": "Maze Conqueror - Complete all levels",
	"unlocked_status": "UNLOCKED",
	"locked_status": "LOCKED",
	"character_title": "SELECT CHARACTER",
	"char_lily": "LILY",
	"char_lui": "LUI",
	"char_lily_active": "LILY [ACTIVE]",
	"char_lui_active": "LUI [ACTIVE]",
	"char_lily_desc": "Lily • Pink Hoodie & Lantern",
	"char_lui_desc": "Lui • White Hoodie & Blue Denim",
	"char_lily_role": "The Lightbearer • Vintage Lantern",
	"char_lui_role": "The Shadow Runner • Urban Instincts",
	"char_lily_quote": "«Let the lantern guide us through the darkness...»",
	"char_lui_quote": "«No shadow maze is fast enough to trap me.»",
	"armory_title": "SWORD ARMORY",
	"armory_subtitle": "Unlock elemental blades with coins or equip your preferred weapon.",
	"armory_hint": "⚔ [ CHOOSE SWORD ]",
	"buy": "BUY (%d 💰)",
	"free": "FREE",
	"equip": "EQUIP",
	"equipped": "✓ EQUIPPED",
	"coins_balance": "🪙 COINS: %d",
	"not_enough_coins": "Not enough coins! Defeat enemies and collect coins in the maze.",
	"sword_bought": "Sword acquired: %s!",
	"sword_equipped": "Equipped: %s!",
	"trophy_road_title": "EXPLORER'S ROAD",
	"current_league": "Current League: %s (Rank %d/5)",
	"current_trophies": "🏆 Trophies: %d",
	"risk_warning": "⚠️ Risk Zone: Defeat in maze deducts -6 trophies",
	"claim_reward": "CLAIM REWARD",
	"reward_claimed": "✓ CLAIMED",
	"locked_rank": "🔒 Requires %d 🏆",
	"rank_stat": "League: %s (%d 🏆)",
	"achievements_header": "⚔ ACHIEVEMENTS & MILESTONES"
}

const TEXT_RU: Dictionary = {
	"game_title": "ЛАБИРИНТ ТЕНЕЙ",
	"play": "ИГРАТЬ",
	"characters": "ПЕРСОНАЖИ",
	"settings": "НАСТРОЙКИ",
	"codex": "КОДЕКС",
	"trophies": "НАГРАДЫ",
	"exit": "ВЫХОД",
	"controls": "УПРАВЛЕНИЕ",
	"shop": "МАГАЗИН",
	"earn_coins": "ЗАРАБОТАТЬ МОНЕТЫ",
	"back": "НАЗАД",
	"close": "ЗАКРЫТЬ",
	"active_char": "Персонаж: %s",
	"levels_unlocked": "Открыто уровней: %d / %d",
	"bosses_defeated": "Побеждено боссов: %d / %d",
	"coins": "Монеты: %d",
	"music_volume": "ГРОМКОСТЬ МУЗЫКИ",
	"sfx_volume": "ГРОМКОСТЬ ЭФФЕКТОВ",
	"mute": "ОТКЛЮЧИТЬ ЗВУК",
	"language": "ЯЗЫК: РУССКИЙ",
	"reset": "СБРОСИТЬ ПРОГРЕСС",
	"reset_done": "Прогресс сброшен!",
	"shop_soon": "Магазин скоро откроется!",
	"coins_soon": "Мини-игра скоро откроется!",
	"level": "Уровень %d",
	"locked": "Закрыт",
	"ach_first_step": "Первый шаг - Начало пути",
	"ach_first_blood": "Первая кровь - Победите врага",
	"ach_big_brain": "Большой ум - Решите головоломку",
	"ach_maze_conqueror": "Покоритель лабиринта - Пройдите всё",
	"unlocked_status": "ОТКРЫТО",
	"locked_status": "ЗАКРЫТО",
	"character_title": "ВЫБОР ПЕРСОНАЖА",
	"char_lily": "ЛИЛИЯ",
	"char_lui": "ЛУИ",
	"char_lily_active": "ЛИЛИЯ [ВЫБРАНО]",
	"char_lui_active": "ЛУИ [ВЫБРАНО]",
	"char_lily_desc": "Лилия • Розовое худи и фонарь",
	"char_lui_desc": "Луи • Белое худи и синие джинсы",
	"char_lily_role": "Хранительница Света • Винтажный Фонарь",
	"char_lui_role": "Бедовый Бегун • Уличная Ловкость",
	"char_lily_quote": "«Пусть фонарь укажет нам путь сквозь тьму...»",
	"char_lui_quote": "«Ни один лабиринт теней не удержит меня.»",
	"armory_title": "АРСЕНАЛ МЕЧЕЙ",
	"armory_subtitle": "Купите стихийные клинки за монеты или выберите экипированный меч.",
	"armory_hint": "⚔ [ ВЫБРАТЬ МЕЧ ]",
	"buy": "КУПИТЬ (%d 💰)",
	"free": "БЕСПЛАТНО",
	"equip": "ВЫБРАТЬ",
	"equipped": "✓ ВЫБРАНО",
	"coins_balance": "🪙 МОНЕТЫ: %d",
	"not_enough_coins": "Недостаточно монет! Побеждайте стражей и собирайте монеты в лабиринте.",
	"sword_bought": "Клинок приобретен: %s!",
	"sword_equipped": "Экипирован меч: %s!",
	"trophy_road_title": "ДОРОГА ИССЛЕДОВАТЕЛЯ",
	"current_league": "Текущая лига: %s (Ранг %d/5)",
	"current_trophies": "🏆 Кубки: %d",
	"risk_warning": "⚠️ Зона риска: при гибели в лабиринте теряется -6 кубков",
	"claim_reward": "ЗАБРАТЬ НАГРАДУ",
	"reward_claimed": "✓ ПОЛУЧЕНО",
	"locked_rank": "🔒 Требуется %d 🏆",
	"rank_stat": "Лига: %s (%d 🏆)",
	"achievements_header": "⚔ ДОСТИЖЕНИЯ И ИСПЫТАНИЯ"
}

func _enter_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_hide_all_panels()
	_connect_signals()
	_refresh_settings_ui()
	_refresh_stats()
	_refresh_language()
	_refresh_character_buttons()
	_populate_levels()
	_populate_trophies()
	_update_showcase_sword()
	var init_skin: String = manager.get("selected_skin") if manager != null else "girl"
	_update_character_preview(init_skin)
	if bg_music != null and bg_music.stream != null and not bg_music.playing:
		bg_music.play()

func _process(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if character_panel != null and character_panel.visible and character_preview_root != null:
		character_preview_root.rotate_y(delta * 0.75)

func _connect_signals() -> void:
	# Main buttons
	if play_button != null:
		play_button.pressed.connect(_on_play_pressed)
	if characters_button != null:
		characters_button.pressed.connect(func() -> void:
			var cur_skin: String = manager.get("selected_skin") if manager != null else "girl"
			_update_character_preview(cur_skin)
			_show_panel(character_panel)
		)
	if settings_button != null:
		settings_button.pressed.connect(func() -> void: _show_panel(settings_panel))
	if codex_button != null:
		codex_button.pressed.connect(func() -> void: _show_panel(codex_panel))
	if trophies_button != null:
		trophies_button.pressed.connect(func() -> void:
			_populate_trophies()
			_show_panel(trophies_panel)
		)
	if earn_coins_button != null:
		earn_coins_button.pressed.connect(_on_earn_coins_pressed)
	if shop_button != null:
		shop_button.pressed.connect(_on_shop_pressed)
	if exit_button != null:
		exit_button.pressed.connect(_on_exit_pressed)
	if controls_button != null:
		controls_button.pressed.connect(func() -> void: _show_panel(controls_panel))

	# Sword showcase click & armory hint
	if sword_click_button != null:
		sword_click_button.pressed.connect(_open_sword_armory)
	if sword_armory_hint != null:
		sword_armory_hint.pressed.connect(_open_sword_armory)
	if sword_display != null:
		sword_display.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_open_sword_armory()
		)
	if sword_showcase != null:
		sword_showcase.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_open_sword_armory()
		)
	if shop_close_button != null:
		shop_close_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)

	# Manager reactive listeners
	if manager != null and manager.has_signal("sword_equipped_changed"):
		manager.connect("sword_equipped_changed", func(_id: String) -> void:
			_update_showcase_sword()
			_populate_sword_cards()
			_refresh_stats()
		)
	if manager != null and manager.has_signal("coins_changed"):
		manager.connect("coins_changed", func(_c: int) -> void:
			_refresh_stats()
			_update_shop_coins_label()
		)
	if manager != null and manager.has_signal("trophies_changed"):
		manager.connect("trophies_changed", func(_trophies: int, _delta: int) -> void:
			_refresh_stats()
			_populate_trophies()
			var cur_skin: String = manager.get("selected_skin") if manager != null else "girl"
			_update_character_preview(cur_skin)
		)
	if manager != null and manager.has_signal("rank_up_achieved"):
		manager.connect("rank_up_achieved", func(_rank_id: int, rank_name: String) -> void:
			play_sfx(SFX_RANK_UP, 1.0, -2.0)
			_show_notice("🎉 НОВЫЙ РАНГ: %s!" % rank_name if str(manager.get("language")) == "RU" else "🎉 NEW RANK: %s!" % rank_name)
		)

	# Back buttons
	if character_back_button != null:
		character_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)
	if level_back_button != null:
		level_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)
	if settings_back_button != null:
		settings_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)
	if codex_back_button != null:
		codex_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)
	if trophies_back_button != null:
		trophies_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)
	if controls_back_button != null:
		controls_back_button.pressed.connect(func() -> void:
			_play_back()
			_hide_all_panels()
		)

	# Character choices
	if girl_button != null:
		girl_button.pressed.connect(_on_girl_selected)
	if boy_button != null:
		boy_button.pressed.connect(_on_boy_selected)

	# Settings controls
	if music_slider != null:
		music_slider.value_changed.connect(_on_music_volume_changed)
	if sfx_slider != null:
		sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	if mute_button != null:
		mute_button.toggled.connect(_on_mute_toggled)
	if language_button != null:
		language_button.pressed.connect(_on_language_pressed)
	if fullscreen_button != null:
		fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	if vsync_button != null:
		vsync_button.pressed.connect(_on_vsync_pressed)
	if reset_button != null:
		reset_button.pressed.connect(_on_reset_pressed)

func _hide_all_panels() -> void:
	var panels: Array[Control] = [character_panel, level_panel, settings_panel, codex_panel, trophies_panel, controls_panel, sword_shop_panel]
	for p: Control in panels:
		if p != null:
			p.visible = false

func _show_panel(panel: Control) -> void:
	_play_click()
	_hide_all_panels()
	if panel != null:
		panel.visible = true

func _on_play_pressed() -> void:
	_play_click()
	var error: Error = get_tree().change_scene_to_file(LEVEL_ONE_PATH)
	if error != OK:
		_show_notice("Unable to load Level: %s" % error_string(error))

func _on_exit_pressed() -> void:
	_play_click()
	get_tree().quit()

func _on_shop_pressed() -> void:
	_open_sword_armory()

func _open_sword_armory() -> void:
	_show_panel(sword_shop_panel)
	_populate_sword_cards()

func _update_shop_coins_label() -> void:
	if shop_coins_label == null or manager == null:
		return
	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN
	var cur_c: int = int(manager.get("coins"))
	shop_coins_label.text = texts["coins_balance"] % cur_c

func _update_showcase_sword() -> void:
	if manager == null:
		return
	var cur_sword: String = str(manager.get("equipped_sword"))
	if cur_sword == "":
		cur_sword = "diamond"
	if sword_root != null and sword_root.has_method("set_sword"):
		sword_root.call("set_sword", cur_sword)

	var sdata: Dictionary = manager.call("get_sword_data", cur_sword)
	var lang: String = manager.get("language") if manager != null else "EN"
	var is_ru: bool = (lang == "RU")
	var s_name: String = sdata.get("name_ru", "") if is_ru else sdata.get("name_en", "")
	var s_desc: String = sdata.get("desc_ru", "") if is_ru else sdata.get("desc_en", "")
	var s_color: Color = sdata.get("color", Color(0.42, 0.9, 1.0))

	if sword_title_label != null:
		sword_title_label.text = "[ %s ]" % s_name.to_upper()
		sword_title_label.add_theme_color_override("font_color", s_color.lerp(Color.WHITE, 0.35))
	if sword_rank_label != null:
		sword_rank_label.text = s_desc

func _populate_sword_cards() -> void:
	if swords_cards_container == null or manager == null:
		return
	for child: Node in swords_cards_container.get_children():
		swords_cards_container.remove_child(child)
		child.queue_free()

	_update_shop_coins_label()
	var lang: String = manager.get("language") if manager != null else "EN"
	var is_ru: bool = (lang == "RU")
	var equipped: String = str(manager.get("equipped_sword"))
	var unlocked_list: Array = manager.get("unlocked_swords") if manager != null else ["diamond"]

	var order: Array = manager.get("SWORDS_ORDER") if manager != null and "SWORDS_ORDER" in manager else ["diamond", "flame", "earth", "wind", "water", "dark"]

	for sword_id: String in order:
		var sdata: Dictionary = manager.call("get_sword_data", sword_id)
		var is_equipped: bool = (sword_id == equipped)
		var is_unlocked: bool = unlocked_list.has(sword_id)
		var price: int = int(sdata.get("price", 0))
		var s_name: String = sdata.get("name_ru", "") if is_ru else sdata.get("name_en", "")
		var s_desc: String = sdata.get("desc_ru", "") if is_ru else sdata.get("desc_en", "")
		var s_color: Color = sdata.get("color", Color.WHITE)

		# Card Container
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(154, 325)

		var card_style: StyleBoxFlat = StyleBoxFlat.new()
		card_style.content_margin_left = 10
		card_style.content_margin_top = 10
		card_style.content_margin_right = 10
		card_style.content_margin_bottom = 10
		card_style.corner_radius_top_left = 10
		card_style.corner_radius_top_right = 10
		card_style.corner_radius_bottom_right = 10
		card_style.corner_radius_bottom_left = 10

		if is_equipped:
			card_style.bg_color = Color(0.12, 0.22, 0.24, 0.95)
			card_style.border_width_left = 2
			card_style.border_width_top = 2
			card_style.border_width_right = 2
			card_style.border_width_bottom = 2
			card_style.border_color = Color(0.50, 0.85, 0.72, 1.0)
			card_style.shadow_color = Color(0.35, 0.65, 0.55, 0.4)
			card_style.shadow_size = 6
		else:
			card_style.bg_color = Color(0.09, 0.13, 0.16, 0.90)
			card_style.border_width_left = 1
			card_style.border_width_top = 1
			card_style.border_width_right = 1
			card_style.border_width_bottom = 1
			card_style.border_color = Color(0.35, 0.48, 0.45, 0.55)

		card.add_theme_stylebox_override("panel", card_style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		card.add_child(vbox)

		# 1. Sword image preview in framed panel
		var img_frame: PanelContainer = PanelContainer.new()
		img_frame.custom_minimum_size = Vector2(132, 126)
		var frame_style: StyleBoxFlat = StyleBoxFlat.new()
		frame_style.bg_color = Color(0.06, 0.09, 0.12, 0.85)
		frame_style.border_width_left = 1
		frame_style.border_width_top = 1
		frame_style.border_width_right = 1
		frame_style.border_width_bottom = 1
		frame_style.border_color = s_color.lerp(Color.WHITE, 0.25)
		frame_style.corner_radius_top_left = 8
		frame_style.corner_radius_top_right = 8
		frame_style.corner_radius_bottom_right = 8
		frame_style.corner_radius_bottom_left = 8
		img_frame.add_theme_stylebox_override("panel", frame_style)

		var img_rect: TextureRect = TextureRect.new()
		img_rect.custom_minimum_size = Vector2(124, 118)
		img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tex_path: String = sdata.get("texture", "")
		if tex_path != "" and ResourceLoader.exists(tex_path):
			img_rect.texture = load(tex_path) as Texture2D
		img_frame.add_child(img_rect)
		vbox.add_child(img_frame)

		# 2. Sword Name
		var name_lbl: Label = Label.new()
		name_lbl.text = s_name
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.modulate = s_color.lerp(Color.WHITE, 0.35)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(name_lbl)

		# 3. Sword Lore / Stat
		var desc_lbl: Label = Label.new()
		desc_lbl.text = s_desc
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.add_theme_font_size_override("font_size", 16)
		desc_lbl.modulate = Color(0.75, 0.86, 0.82, 0.9)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(desc_lbl)

		# Spacer
		var spacer: Control = Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(spacer)

		# 4. Price tag at the bottom
		var price_lbl: Label = Label.new()
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_lbl.add_theme_font_size_override("font_size", 16)
		if is_equipped:
			price_lbl.text = TEXT_RU["equipped"] if is_ru else TEXT_EN["equipped"]
			price_lbl.modulate = Color(0.50, 0.88, 0.72, 1.0)
		elif is_unlocked:
			price_lbl.text = TEXT_RU["unlocked_status"] if is_ru else TEXT_EN["unlocked_status"]
			price_lbl.modulate = Color(0.66, 0.88, 0.75, 0.95)
		else:
			price_lbl.text = ("🪙 %d Монет" if is_ru else "🪙 %d Coins") % price
			price_lbl.modulate = Color(0.98, 0.82, 0.65, 1.0)
		vbox.add_child(price_lbl)

		# 5. Action Button
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.add_theme_font_size_override("font_size", 14)

		if is_equipped:
			btn.text = TEXT_RU["equipped"] if is_ru else TEXT_EN["equipped"]
			btn.disabled = true
			var btn_eq_style: StyleBoxFlat = StyleBoxFlat.new()
			btn_eq_style.bg_color = Color(0.32, 0.52, 0.44, 0.85)
			btn_eq_style.corner_radius_top_left = 6
			btn_eq_style.corner_radius_top_right = 6
			btn_eq_style.corner_radius_bottom_right = 6
			btn_eq_style.corner_radius_bottom_left = 6
			btn.add_theme_stylebox_override("disabled", btn_eq_style)
		elif is_unlocked:
			btn.text = TEXT_RU["equip"] if is_ru else TEXT_EN["equip"]
			var equip_id: String = sword_id
			var sword_title: String = s_name
			btn.pressed.connect(func() -> void:
				_play_toggle()
				manager.call("equip_sword", equip_id)
				var msg: String = (TEXT_RU["sword_equipped"] if is_ru else TEXT_EN["sword_equipped"]) % sword_title
				_show_notice(msg)
				_update_showcase_sword()
				_populate_sword_cards()
			)
		else:
			btn.text = (TEXT_RU["buy"] if is_ru else TEXT_EN["buy"]) % price
			var buy_id: String = sword_id
			var sword_title: String = s_name
			var sword_price: int = price
			btn.pressed.connect(func() -> void:
				var cur_c: int = int(manager.get("coins"))
				if cur_c < sword_price:
					_play_back()
					var msg: String = TEXT_RU["not_enough_coins"] if is_ru else TEXT_EN["not_enough_coins"]
					_show_notice(msg)
				else:
					if manager.call("buy_sword", buy_id):
						_play_char_select()
						manager.call("equip_sword", buy_id)
						var msg: String = (TEXT_RU["sword_bought"] if is_ru else TEXT_EN["sword_bought"]) % sword_title
						_show_notice(msg)
						_refresh_stats()
						_update_showcase_sword()
						_populate_sword_cards()
			)

		vbox.add_child(btn)
		swords_cards_container.add_child(card)

func _on_earn_coins_pressed() -> void:
	_play_click()
	var lang: String = manager.get("language") if manager != null else "EN"
	var msg: String = TEXT_RU["coins_soon"] if lang == "RU" else TEXT_EN["coins_soon"]
	_show_notice(msg)

func _on_girl_selected() -> void:
	_play_char_select()
	if manager != null:
		manager.set("selected_skin", "girl")
		manager.call("save_game")
	_refresh_character_buttons()
	_refresh_stats()
	_update_character_preview("girl")

func _on_boy_selected() -> void:
	_play_char_select()
	if manager != null:
		manager.set("selected_skin", "boy")
		manager.call("save_game")
	_refresh_character_buttons()
	_refresh_stats()
	_update_character_preview("boy")

func _refresh_character_buttons() -> void:
	var skin: String = manager.get("selected_skin") if manager != null else "girl"
	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN

	if character_panel_title != null:
		character_panel_title.text = texts["character_title"]

	if girl_button != null:
		girl_button.button_pressed = (skin == "girl")
		girl_button.text = texts["char_lily_active"] if skin == "girl" else texts["char_lily"]
	if boy_button != null:
		boy_button.button_pressed = (skin == "boy")
		boy_button.text = texts["char_lui_active"] if skin == "boy" else texts["char_lui"]

	if girl_desc != null:
		girl_desc.text = texts["char_lily_desc"]
	if boy_desc != null:
		boy_desc.text = texts["char_lui_desc"]

func _update_character_preview(skin: String) -> void:
	if character_preview_root == null:
		return
	if _current_char_preview != null and is_instance_valid(_current_char_preview):
		_current_char_preview.queue_free()
		_current_char_preview = null

	var scene: PackedScene = GIRL_SCENE if skin == "girl" else BOY_SCENE
	if scene != null:
		_current_char_preview = scene.instantiate() as Node3D
		character_preview_root.add_child(_current_char_preview)

	var old_aura: Node = character_preview_root.get_node_or_null("RankAuraPreview")
	if old_aura != null:
		old_aura.queue_free()

	if manager != null and manager.has_method("get_current_rank"):
		var rank_info: Dictionary = manager.call("get_current_rank")
		var aura_col: Color = rank_info.get("color", Color(0.92, 0.78, 0.48))
		var aura_mesh: MeshInstance3D = MeshInstance3D.new()
		aura_mesh.name = "RankAuraPreview"
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.55
		torus.outer_radius = 0.72
		torus.rings = 32
		torus.ring_segments = 20
		aura_mesh.mesh = torus
		aura_mesh.position = Vector3(0.0, 0.04, 0.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(aura_col.r, aura_col.g, aura_col.b, 0.55)
		aura_mesh.material_override = mat
		character_preview_root.add_child(aura_mesh)

	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN

	if skin == "girl":
		if active_char_name != null:
			active_char_name.text = "[ %s ]" % texts["char_lily"]
		if active_char_role != null:
			active_char_role.text = texts["char_lily_role"]
		if active_char_quote != null:
			active_char_quote.text = texts["char_lily_quote"]
	else:
		if active_char_name != null:
			active_char_name.text = "[ %s ]" % texts["char_lui"]
		if active_char_role != null:
			active_char_role.text = texts["char_lui_role"]
		if active_char_quote != null:
			active_char_quote.text = texts["char_lui_quote"]

func _on_music_volume_changed(val: float) -> void:
	if manager != null:
		manager.call("set_music_volume", val)
	if music_value != null:
		music_value.text = "%d%%" % int(round(val * 100.0))

func _on_sfx_volume_changed(val: float) -> void:
	if manager != null:
		manager.call("set_sfx_volume", val)
	if sfx_value != null:
		sfx_value.text = "%d%%" % int(round(val * 100.0))
	_play_click()

func _on_fullscreen_pressed() -> void:
	_play_click()
	if manager != null:
		var cur: bool = bool(manager.get("fullscreen"))
		manager.call("set_fullscreen", not cur)
	_refresh_settings_ui()

func _on_vsync_pressed() -> void:
	_play_click()
	if manager != null:
		var cur: bool = bool(manager.get("vsync"))
		manager.call("set_vsync", not cur)
	_refresh_settings_ui()

func _on_mute_toggled(toggled: bool) -> void:
	_play_toggle()
	if manager != null:
		manager.call("set_muted", toggled)

func _on_language_pressed() -> void:
	_play_toggle()
	if manager != null:
		var cur: String = manager.get("language")
		var next_lang: String = "RU" if cur == "EN" else "EN"
		manager.set("language", next_lang)
		manager.call("save_game")
	_refresh_language()
	_refresh_settings_ui()
	_refresh_stats()
	_populate_trophies()

func _on_reset_pressed() -> void:
	_play_click()
	if manager != null:
		manager.set("unlocked_levels", 1)
		manager.set("bosses_defeated", 0)
		manager.set("coins", 0)
		manager.set("trophies", 0)
		manager.set("highest_trophies", 0)
		manager.set("claimed_rank_rewards", [])
		manager.set("unlocked_swords", ["diamond"])
		manager.set("equipped_sword", "diamond")
		manager.set("has_diamond_sword", false)
		var achs: Dictionary = {
			"first_step": true,
			"first_blood": false,
			"big_brain": false,
			"maze_conqueror": false
		}
		manager.set("achievements", achs)
		manager.call("save_game")
	_refresh_stats()
	_populate_levels()
	_populate_trophies()
	_populate_sword_cards()
	_update_showcase_sword()
	var lang: String = manager.get("language") if manager != null else "EN"
	var msg: String = TEXT_RU["reset_done"] if lang == "RU" else TEXT_EN["reset_done"]
	_show_notice(msg)

func _refresh_settings_ui() -> void:
	if manager == null:
		return
	var m_vol: float = float(manager.get("music_volume"))
	var s_vol: float = float(manager.get("sfx_volume"))
	var muted: bool = bool(manager.get("is_muted"))
	var fs: bool = bool(manager.get("fullscreen"))
	var vs: bool = bool(manager.get("vsync"))
	var is_ru: bool = (str(manager.get("language")) == "RU")

	if music_slider != null:
		music_slider.value = m_vol
	if music_value != null:
		music_value.text = "%d%%" % int(round(m_vol * 100.0))
	if sfx_slider != null:
		sfx_slider.value = s_vol
	if sfx_value != null:
		sfx_value.text = "%d%%" % int(round(s_vol * 100.0))
	if mute_button != null:
		mute_button.button_pressed = muted
	if fullscreen_button != null:
		fullscreen_button.text = ("ПОЛНОЭКРАННЫЙ: %s" % ("ВКЛ" if fs else "ВЫКЛ")) if is_ru else ("FULLSCREEN: %s" % ("ON" if fs else "OFF"))
	if vsync_button != null:
		vsync_button.text = ("V-SYNC: %s" % ("ВКЛ" if vs else "ВЫКЛ")) if is_ru else ("V-SYNC: %s" % ("ON" if vs else "OFF"))
	if language_button != null:
		language_button.text = ("ЯЗЫК: РУССКИЙ" if is_ru else "LANGUAGE: ENGLISH")

func _refresh_stats() -> void:
	if stats_text == null or manager == null:
		return
	var lang: String = manager.get("language")
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN
	var skin: String = manager.get("selected_skin")
	var skin_name: String = (texts["char_lily"] if skin == "girl" else texts["char_lui"])
	var unlocked: int = int(manager.get("unlocked_levels"))
	var bosses: int = int(manager.get("bosses_defeated"))
	var coins: int = int(manager.get("coins"))

	var rank_name: String = "Блуждающий огонёк" if lang == "RU" else "Wandering Wisp"
	var trophies_cnt: int = 0
	if manager.has_method("get_current_rank"):
		var cur_r: Dictionary = manager.call("get_current_rank")
		rank_name = cur_r.get("name_ru" if lang == "RU" else "name_en", rank_name)
		trophies_cnt = int(manager.get("trophies"))

	var line1: String = texts["active_char"] % skin_name
	var line2: String = texts["levels_unlocked"] % [unlocked, 5]
	var line3: String = texts["bosses_defeated"] % [bosses, 5]
	var line4: String = texts["coins"] % coins
	var line5: String = (texts["rank_stat"] if texts.has("rank_stat") else "🏆 Лига: %s (%d 🏆)") % [rank_name, trophies_cnt]
	stats_text.text = "%s\n%s\n%s\n%s\n%s" % [line1, line2, line3, line4, line5]

func _refresh_language() -> void:
	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN

	var cur_skin: String = manager.get("selected_skin") if manager != null else "girl"
	_update_character_preview(cur_skin)
	_refresh_character_buttons()

	if game_title != null:
		game_title.text = texts["game_title"]
	if play_button != null:
		play_button.text = texts["play"]
	if characters_button != null:
		characters_button.text = texts["characters"]
	if shop_button != null:
		shop_button.text = texts["shop"]
	if settings_button != null:
		settings_button.text = texts["settings"]
	if codex_button != null:
		codex_button.text = texts["codex"]
	if trophies_button != null:
		trophies_button.text = texts["trophies"]
	if earn_coins_button != null:
		earn_coins_button.text = texts["earn_coins"]
	if exit_button != null:
		exit_button.text = texts["exit"]
	if controls_button != null:
		controls_button.text = texts["controls"]

	if language_button != null:
		language_button.text = texts["language"]
	if mute_button != null:
		mute_button.text = texts["mute"]
	if reset_button != null:
		reset_button.text = texts["reset"]

	if character_back_button != null:
		character_back_button.text = texts["back"]
	if level_back_button != null:
		level_back_button.text = texts["back"]
	if settings_back_button != null:
		settings_back_button.text = texts["back"]
	if codex_back_button != null:
		codex_back_button.text = texts["back"]
	if trophies_back_button != null:
		trophies_back_button.text = texts["back"]
	if controls_back_button != null:
		controls_back_button.text = texts["close"]
	if shop_close_button != null:
		shop_close_button.text = texts["close"]
	if shop_title != null:
		shop_title.text = texts["armory_title"]
	if shop_subtitle != null:
		shop_subtitle.text = texts["armory_subtitle"]
	if sword_armory_hint != null:
		sword_armory_hint.text = texts["armory_hint"]
	_update_shop_coins_label()
	_update_showcase_sword()

func _populate_levels() -> void:
	if level_grid == null:
		return
	for child: Node in level_grid.get_children():
		child.queue_free()

	var unlocked: int = int(manager.get("unlocked_levels")) if manager != null else 1
	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN

	for i: int in range(1, 6):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(180, 50)
		if i <= unlocked:
			btn.text = texts["level"] % i
			btn.disabled = false
			var level_num: int = i
			btn.pressed.connect(func() -> void:
				_play_click()
				if level_num == 1:
					get_tree().change_scene_to_file(LEVEL_ONE_PATH)
				else:
					_show_notice("Level %d loaded!" % level_num)
			)
		else:
			btn.text = "%s (%s)" % [texts["level"] % i, texts["locked"]]
			btn.disabled = true
		level_grid.add_child(btn)

func _populate_trophies() -> void:
	if trophies_list == null:
		trophies_list = find_child("TrophyList", true, false) as VBoxContainer
	if trophies_list == null:
		return
	for child: Node in trophies_list.get_children():
		child.queue_free()

	var lang: String = manager.get("language") if manager != null else "EN"
	var texts: Dictionary = TEXT_RU if lang == "RU" else TEXT_EN
	if trophies_title != null:
		trophies_title.text = texts["trophy_road_title"]

	var cur_trophies: int = int(manager.get("trophies")) if manager != null else 0
	var cur_rank: Dictionary = manager.call("get_current_rank") if manager != null and manager.has_method("get_current_rank") else {}
	var next_rank: Dictionary = manager.call("get_next_rank") if manager != null and manager.has_method("get_next_rank") else {}
	var cur_rank_name: String = str(cur_rank.get("name_ru" if lang == "RU" else "name_en", "Блуждающий огонёк"))
	var cur_rank_color: Color = cur_rank.get("color", Color(0.92, 0.78, 0.48))
	var next_rank_name: String = str(next_rank.get("name_ru" if lang == "RU" else "name_en", ""))
	var cur_rank_id: int = int(cur_rank.get("id", 1))
	var next_min: int = int(next_rank.get("min_trophies", 100))
	var cur_min: int = int(cur_rank.get("min_trophies", 0))

	# 1. Header Box: Current League & Progression
	var header_panel: PanelContainer = PanelContainer.new()
	var header_style: StyleBoxFlat = StyleBoxFlat.new()
	header_style.bg_color = Color(0.09, 0.13, 0.16, 0.9)
	header_style.border_width_left = 1
	header_style.border_width_top = 1
	header_style.border_width_right = 1
	header_style.border_width_bottom = 1
	header_style.border_color = cur_rank_color.lerp(Color.WHITE, 0.3)
	header_style.corner_radius_top_left = 10
	header_style.corner_radius_top_right = 10
	header_style.corner_radius_bottom_right = 10
	header_style.corner_radius_bottom_left = 10
	header_style.content_margin_left = 14
	header_style.content_margin_top = 12
	header_style.content_margin_right = 14
	header_style.content_margin_bottom = 12
	header_panel.add_theme_stylebox_override("panel", header_style)

	var header_vbox: VBoxContainer = VBoxContainer.new()
	header_vbox.add_theme_constant_override("separation", 6)
	header_panel.add_child(header_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	header_vbox.add_child(top_row)

	var rank_label: Label = Label.new()
	rank_label.text = texts["current_league"] % [cur_rank_name, cur_rank_id]
	rank_label.add_theme_font_size_override("font_size", 20)
	rank_label.add_theme_color_override("font_color", cur_rank_color)
	rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(rank_label)

	var trophy_counter: Label = Label.new()
	trophy_counter.text = texts["current_trophies"] % cur_trophies
	trophy_counter.add_theme_font_size_override("font_size", 20)
	trophy_counter.add_theme_color_override("font_color", Color(0.96, 0.82, 0.45))
	top_row.add_child(trophy_counter)

	# Progress bar towards next league
	var pbar: ProgressBar = ProgressBar.new()
	pbar.custom_minimum_size = Vector2(0, 18)
	pbar.show_percentage = false
	if cur_rank_id < 5:
		pbar.min_value = cur_min
		pbar.max_value = next_min
		pbar.value = clampf(cur_trophies, cur_min, next_min)
	else:
		pbar.min_value = 0
		pbar.max_value = 100
		pbar.value = 100
	header_vbox.add_child(pbar)

	var progress_sub: Label = Label.new()
	progress_sub.add_theme_font_size_override("font_size", 16)
	progress_sub.add_theme_color_override("font_color", Color(0.72, 0.78, 0.82))
	if cur_rank_id < 5:
		var needed: int = maxi(0, next_min - cur_trophies)
		progress_sub.text = ("До лиги «%s»: %d / %d 🏆 (осталось %d)" % [next_rank_name, cur_trophies, next_min, needed]) if lang == "RU" else ("To «%s»: %d / %d 🏆 (%d remaining)" % [next_rank_name, cur_trophies, next_min, needed])
	else:
		progress_sub.text = "★ ВЫСШИЙ РАНГ ЛАБИРИНТА ДОСТИГНУТ ★" if lang == "RU" else "★ SUPREME MIST RANK ACHIEVED ★"
		progress_sub.add_theme_color_override("font_color", Color(0.88, 0.72, 1.0))
	header_vbox.add_child(progress_sub)

	if cur_trophies >= 300:
		var risk_lbl: Label = Label.new()
		risk_lbl.text = texts["risk_warning"]
		risk_lbl.add_theme_font_size_override("font_size", 16)
		risk_lbl.add_theme_color_override("font_color", Color(0.95, 0.62, 0.62))
		header_vbox.add_child(risk_lbl)

	trophies_list.add_child(header_panel)

	# 2. Road Milestones (5 Leagues)
	var divider: Label = Label.new()
	divider.text = "══════ 🏆 ЭТАПЫ ДОРОГИ ИССЛЕДОВАТЕЛЯ 🏆 ══════" if lang == "RU" else "══════ 🏆 LEAGUES & MILESTONES 🏆 ══════"
	divider.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	divider.add_theme_font_size_override("font_size", 16)
	divider.add_theme_color_override("font_color", Color(0.58, 0.68, 0.64))
	trophies_list.add_child(divider)

	var ranks_array: Array = manager.RANKS_DATA if manager != null else []
	for r: Dictionary in ranks_array:
		var r_id: int = int(r["id"])
		var r_min: int = int(r["min_trophies"])
		var r_name: String = str(r["name_ru"] if lang == "RU" else r["name_en"])
		var r_color: Color = r.get("color", Color.WHITE)
		var r_title: String = str(r["reward_title_ru"] if lang == "RU" else r["reward_title_en"])
		var r_desc: String = str(r["reward_desc_ru"] if lang == "RU" else r["reward_desc_en"])
		var is_unlocked: bool = (cur_trophies >= r_min)
		var is_claimed: bool = bool(manager.call("is_rank_reward_claimed", r_id)) if manager != null and manager.has_method("is_rank_reward_claimed") else false

		var card: PanelContainer = PanelContainer.new()
		var card_style: StyleBoxFlat = StyleBoxFlat.new()
		card_style.bg_color = Color(0.12, 0.16, 0.19, 0.9) if is_unlocked else Color(0.08, 0.10, 0.12, 0.65)
		card_style.border_width_left = 2 if is_unlocked else 1
		card_style.border_width_top = 1
		card_style.border_width_right = 1
		card_style.border_width_bottom = 1
		card_style.border_color = r_color if is_unlocked else Color(0.28, 0.32, 0.35, 0.5)
		card_style.corner_radius_top_left = 8
		card_style.corner_radius_top_right = 8
		card_style.corner_radius_bottom_right = 8
		card_style.corner_radius_bottom_left = 8
		card_style.content_margin_left = 12
		card_style.content_margin_top = 10
		card_style.content_margin_right = 12
		card_style.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", card_style)

		var card_hbox: HBoxContainer = HBoxContainer.new()
		card_hbox.add_theme_constant_override("separation", 14)
		card.add_child(card_hbox)

		# Rank number badge
		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(48, 48)
		var b_style: StyleBoxFlat = StyleBoxFlat.new()
		b_style.bg_color = Color(0.15, 0.20, 0.24, 0.9) if is_unlocked else Color(0.09, 0.11, 0.13, 0.8)
		b_style.border_width_left = 1
		b_style.border_width_top = 1
		b_style.border_width_right = 1
		b_style.border_width_bottom = 1
		b_style.border_color = r_color
		b_style.corner_radius_top_left = 6
		b_style.corner_radius_top_right = 6
		b_style.corner_radius_bottom_right = 6
		b_style.corner_radius_bottom_left = 6
		badge.add_theme_stylebox_override("panel", b_style)
		var badge_lbl: Label = Label.new()
		badge_lbl.text = "R%d" % r_id
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 18)
		badge_lbl.add_theme_color_override("font_color", r_color)
		badge.add_child(badge_lbl)
		card_hbox.add_child(badge)

		# Card info
		var info_vbox: VBoxContainer = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 2)
		card_hbox.add_child(info_vbox)

		var title_lbl: Label = Label.new()
		title_lbl.text = "%s (%d 🏆)" % [r_name, r_min]
		title_lbl.add_theme_font_size_override("font_size", 18)
		title_lbl.add_theme_color_override("font_color", r_color if is_unlocked else Color(0.65, 0.68, 0.70))
		info_vbox.add_child(title_lbl)

		var reward_lbl: Label = Label.new()
		reward_lbl.text = "🎁 %s" % r_title
		reward_lbl.add_theme_font_size_override("font_size", 18)
		reward_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6) if is_unlocked else Color(0.55, 0.58, 0.60))
		info_vbox.add_child(reward_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = r_desc
		desc_lbl.add_theme_font_size_override("font_size", 16)
		desc_lbl.add_theme_color_override("font_color", Color(0.70, 0.75, 0.78, 0.9) if is_unlocked else Color(0.45, 0.48, 0.50))
		info_vbox.add_child(desc_lbl)

		# Action item
		var action_box: CenterContainer = CenterContainer.new()
		card_hbox.add_child(action_box)

		if is_claimed:
			var claimed_lbl: Label = Label.new()
			claimed_lbl.text = texts["reward_claimed"]
			claimed_lbl.add_theme_font_size_override("font_size", 12)
			claimed_lbl.add_theme_color_override("font_color", Color(0.45, 0.88, 0.62))
			action_box.add_child(claimed_lbl)
		elif is_unlocked:
			var claim_btn: Button = Button.new()
			claim_btn.text = texts["claim_reward"]
			claim_btn.custom_minimum_size = Vector2(140, 36)
			claim_btn.add_theme_font_size_override("font_size", 11)
			var target_id: int = r_id
			claim_btn.pressed.connect(func() -> void:
				if manager != null and manager.has_method("claim_rank_reward"):
					var ok: bool = bool(manager.call("claim_rank_reward", target_id))
					if ok:
						play_sfx(SFX_RANK_UP, 1.0, -2.0)
						_populate_trophies()
						_refresh_stats()
						_show_notice("Награда лиги получена!" if lang == "RU" else "League reward claimed!")
			)
			action_box.add_child(claim_btn)
		else:
			var lock_lbl: Label = Label.new()
			lock_lbl.text = texts["locked_rank"] % r_min
			lock_lbl.add_theme_font_size_override("font_size", 11)
			lock_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.60))
			action_box.add_child(lock_lbl)

		trophies_list.add_child(card)

	# 3. Game Achievements Section
	var ach_divider: Label = Label.new()
	ach_divider.text = "══════ %s ══════" % texts["achievements_header"]
	ach_divider.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ach_divider.add_theme_font_size_override("font_size", 12)
	ach_divider.add_theme_color_override("font_color", Color(0.58, 0.68, 0.64))
	trophies_list.add_child(ach_divider)

	var achs: Dictionary = manager.get("achievements") if manager != null else {}
	var trophy_defs: Array[Dictionary] = [
		{"id": "first_step", "name": texts["ach_first_step"]},
		{"id": "first_blood", "name": texts["ach_first_blood"]},
		{"id": "big_brain", "name": texts["ach_big_brain"]},
		{"id": "maze_conqueror", "name": texts["ach_maze_conqueror"]}
	]

	var ach_panel: PanelContainer = PanelContainer.new()
	var ach_style: StyleBoxFlat = StyleBoxFlat.new()
	ach_style.bg_color = Color(0.08, 0.11, 0.13, 0.75)
	ach_style.border_width_left = 1
	ach_style.border_width_top = 1
	ach_style.border_width_right = 1
	ach_style.border_width_bottom = 1
	ach_style.border_color = Color(0.3, 0.38, 0.40, 0.5)
	ach_style.corner_radius_top_left = 8
	ach_style.corner_radius_top_right = 8
	ach_style.corner_radius_bottom_right = 8
	ach_style.corner_radius_bottom_left = 8
	ach_style.content_margin_left = 12
	ach_style.content_margin_top = 10
	ach_style.content_margin_right = 12
	ach_style.content_margin_bottom = 10
	ach_panel.add_theme_stylebox_override("panel", ach_style)

	var ach_vbox: VBoxContainer = VBoxContainer.new()
	ach_vbox.add_theme_constant_override("separation", 6)
	ach_panel.add_child(ach_vbox)

	for t: Dictionary in trophy_defs:
		var row: HBoxContainer = HBoxContainer.new()
		var unlocked: bool = bool(achs.get(t["id"], false))
		var icon_lbl: Label = Label.new()
		icon_lbl.text = "✓" if unlocked else "🔒"
		icon_lbl.add_theme_font_size_override("font_size", 13)
		icon_lbl.add_theme_color_override("font_color", Color(0.45, 0.88, 0.62) if unlocked else Color(0.55, 0.58, 0.60))
		row.add_child(icon_lbl)

		var name_lbl: Label = Label.new()
		name_lbl.text = t["name"]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 12)
		name_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.90) if unlocked else Color(0.55, 0.58, 0.60))
		row.add_child(name_lbl)

		var status_lbl: Label = Label.new()
		status_lbl.text = "[%s]" % (texts["unlocked_status"] if unlocked else texts["locked_status"])
		status_lbl.add_theme_font_size_override("font_size", 11)
		status_lbl.add_theme_color_override("font_color", Color(0.45, 0.88, 0.62) if unlocked else Color(0.55, 0.58, 0.60))
		row.add_child(status_lbl)

		ach_vbox.add_child(row)

	trophies_list.add_child(ach_panel)

func _show_notice(message: String) -> void:
	if notice_label == null:
		return
	notice_label.text = message
	notice_label.visible = true
	notice_label.modulate.a = 1.0
	if _notice_tween != null and _notice_tween.is_running():
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(2.0)
	_notice_tween.tween_property(notice_label, "modulate:a", 0.0, 0.4)
	_notice_tween.tween_callback(func() -> void: notice_label.visible = false)

func play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = -4.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func _play_click() -> void:
	play_sfx(SFX_CLICK, randf_range(0.96, 1.04), -5.0)

func _play_char_select() -> void:
	play_sfx(SFX_CHAR_SELECT, 1.0, -3.0)

func _play_toggle() -> void:
	play_sfx(SFX_TOGGLE, 1.0, -4.0)

func _play_back() -> void:
	play_sfx(SFX_BACK, 1.0, -5.0)

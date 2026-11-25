extends Node

## Stores selected character, progression, achievements and audio settings.

const SAVE_PATH: String = "user://savegame.save"
const BACKUP_PATH: String = "user://savegame.bak"
const MAX_LEVELS: int = 5

var selected_skin: String = "girl"
var unlocked_levels: int = 1
var bosses_defeated: int = 0
var achievements: Dictionary = {
	"first_step": true,
	"first_blood": false,
	"big_brain": false,
	"maze_conqueror": false
}
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var is_muted: bool = false
var fullscreen: bool = false
var vsync: bool = true
var coins: int = 100
var has_diamond_sword: bool = false
var language: String = "EN"
var food_count: int = 1
var extra_blocks: int = 5
var unlocked_swords: Array = ["diamond"]
var equipped_sword: String = "diamond"

const SWORDS_ORDER: Array[String] = ["diamond", "flame", "earth", "wind", "water", "dark"]

const SWORDS_DATA: Dictionary = {
	"diamond": {
		"id": "diamond",
		"name_ru": "Алмазный Клинок",
		"name_en": "Diamond Sword",
		"desc_ru": "Ранг S • Сияние Кристалла (+2м к радиусу света)",
		"desc_en": "Rank S • Crystal Radiance (+2m light radius)",
		"price": 0,
		"texture": "res://assets/swords/sword_diamond.png",
		"color": Color(0.35, 0.88, 1.0),
		"bonus_dmg": 0.0,
	},
	"flame": {
		"id": "flame",
		"name_ru": "Клинок Инферно",
		"name_en": "Inferno Blade",
		"desc_ru": "Ранг A • Пламя Очищения (+12 Урона, +12 Энергии за победу)",
		"desc_en": "Rank A • Purifying Flame (+12 Dmg, +12 Energy on kill)",
		"price": 80,
		"texture": "res://assets/swords/sword_flame.png",
		"color": Color(1.0, 0.45, 0.12),
		"bonus_dmg": 12.0,
	},
	"earth": {
		"id": "earth",
		"name_ru": "Сокрушитель Скал",
		"name_en": "Titan Stone",
		"desc_ru": "Ранг A • Руны Земли (+18 Урона, -25% траты выносливости)",
		"desc_en": "Rank A • Earth Runes (+18 Dmg, -25% stamina sprint cost)",
		"price": 140,
		"texture": "res://assets/swords/sword_earth.png",
		"color": Color(0.85, 0.72, 0.50),
		"bonus_dmg": 18.0,
	},
	"wind": {
		"id": "wind",
		"name_ru": "Штормовой Клинок",
		"name_en": "Zephyr Gale",
		"desc_ru": "Ранг S • Вихри Небес (+24 Урона, ускорение бега)",
		"desc_en": "Rank S • Zephyr Whirlwind (+24 Dmg, faster sprint speed)",
		"price": 200,
		"texture": "res://assets/swords/sword_wind.png",
		"color": Color(0.72, 0.90, 1.0),
		"bonus_dmg": 24.0,
	},
	"water": {
		"id": "water",
		"name_ru": "Прилив Океана",
		"name_en": "Tidal Crest",
		"desc_ru": "Ранг S • Прилив Жизни (+30 Урона, постоянная регенерация энергии)",
		"desc_en": "Rank S • Tidal Flow (+30 Dmg, passive energy regeneration)",
		"price": 260,
		"texture": "res://assets/swords/sword_water.png",
		"color": Color(0.25, 0.82, 0.96),
		"bonus_dmg": 30.0,
	},
	"dark": {
		"id": "dark",
		"name_ru": "Клинок Бездны",
		"name_en": "Void Edge",
		"desc_ru": "Ранг EX • Теневой Жатвец (+40 Урона, +20 Энергии за победу)",
		"desc_en": "Rank EX • Void Harvester (+40 Dmg, +20 Energy on kill)",
		"price": 340,
		"texture": "res://assets/swords/sword_dark.png",
		"color": Color(0.68, 0.42, 0.92),
		"bonus_dmg": 40.0,
	}
}

signal language_changed(new_language: String)
signal sword_equipped_changed(sword_id: String)
signal coins_changed(new_amount: int)
signal autosave_triggered

func is_sword_unlocked(sword_id: String) -> bool:
	return unlocked_swords.has(sword_id)

func buy_sword(sword_id: String) -> bool:
	if not SWORDS_DATA.has(sword_id):
		return false
	if is_sword_unlocked(sword_id):
		return true
	var price: int = int(SWORDS_DATA[sword_id]["price"])
	if coins >= price:
		coins -= price
		unlocked_swords.append(sword_id)
		coins_changed.emit(coins)
		save_game()
		return true
	return false

func equip_sword(sword_id: String) -> void:
	if is_sword_unlocked(sword_id):
		equipped_sword = sword_id
		sword_equipped_changed.emit(sword_id)
		save_game()

func get_sword_data(sword_id: String) -> Dictionary:
	if SWORDS_DATA.has(sword_id):
		return SWORDS_DATA[sword_id]
	return SWORDS_DATA["diamond"]

func get_equipped_sword_data() -> Dictionary:
	return get_sword_data(equipped_sword)

func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	save_game()

func _ready() -> void:
	load_game()
	_apply_audio_settings()
	_apply_window_settings()

func save_game() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "selected_skin", selected_skin)
	config.set_value("progress", "unlocked_levels", unlocked_levels)
	config.set_value("progress", "bosses_defeated", bosses_defeated)
	config.set_value("progress", "achievements", achievements)
	config.set_value("progress", "coins", coins)
	config.set_value("progress", "has_diamond_sword", has_diamond_sword)
	config.set_value("progress", "language", language)
	config.set_value("progress", "food_count", food_count)
	config.set_value("progress", "extra_blocks", extra_blocks)
	config.set_value("progress", "unlocked_swords", unlocked_swords)
	config.set_value("progress", "equipped_sword", equipped_sword)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "is_muted", is_muted)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "vsync", vsync)
	var error: Error = config.save(SAVE_PATH)
	if error != OK:
		push_error("Unable to save game settings. Error code: %d" % error)
	# Redundancy backup to protect against sudden termination
	config.save(BACKUP_PATH)
	autosave_triggered.emit()

func load_game() -> void:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)
	if error != OK:
		# Fallback to redundant backup if primary save is missing or corrupted
		error = config.load(BACKUP_PATH)
	if error != OK:
		# Create a save file with default values when none exists.
		save_game()
		return
	selected_skin = str(config.get_value("progress", "selected_skin", "girl"))
	if selected_skin != "girl" and selected_skin != "boy":
		selected_skin = "girl"
	unlocked_levels = clampi(int(config.get_value("progress", "unlocked_levels", 1)), 1, MAX_LEVELS)
	bosses_defeated = clampi(int(config.get_value("progress", "bosses_defeated", 0)), 0, MAX_LEVELS)
	coins = int(config.get_value("progress", "coins", 100))
	has_diamond_sword = bool(config.get_value("progress", "has_diamond_sword", false))
	language = str(config.get_value("progress", "language", "EN"))
	food_count = int(config.get_value("progress", "food_count", 1))
	extra_blocks = int(config.get_value("progress", "extra_blocks", 5))
	var loaded_swords: Variant = config.get_value("progress", "unlocked_swords", ["diamond"])
	if loaded_swords is Array:
		unlocked_swords = loaded_swords
	else:
		unlocked_swords = ["diamond"]
	if not unlocked_swords.has("diamond"):
		unlocked_swords.append("diamond")
	equipped_sword = str(config.get_value("progress", "equipped_sword", "diamond"))
	if not unlocked_swords.has(equipped_sword):
		equipped_sword = "diamond"
	var loaded_achievements: Variant = config.get_value("progress", "achievements", achievements)
	if loaded_achievements is Dictionary:
		achievements = loaded_achievements as Dictionary
	music_volume = clampf(float(config.get_value("audio", "music_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)
	is_muted = bool(config.get_value("audio", "is_muted", false))
	fullscreen = bool(config.get_value("video", "fullscreen", false))
	vsync = bool(config.get_value("video", "vsync", true))

func get_text(key: String) -> String:
	var texts_en: Dictionary = {
		"play": "PLAY",
		"characters": "CHARACTERS",
		"shop": "SHOP",
		"earn_coins": "EARN COINS",
		"earn_coins_ru": "ЗАРАБОТАТЬ МОНЕТЫ",
		"settings": "SETTINGS",
		"exit": "EXIT",
		"rations": "Rations",
		"rations_ru": "Еда",
		"blocks": "Building Blocks",
		"blocks_ru": "Блоки",
		"legendary_diamond_sword": "LEGENDARY DIAMOND SWORD",
		"legendary_diamond_sword_ru": "АЛМАЗНЫЙ МЕЧ",
		"coins": "Coins: %d",
		"coins_ru": "Монеты: %d",
		"hint_not_enough_hp": "NOT ENOUGH HP FOR A HINT!",
		"hint_not_enough_hp_ru": "НЕ ХВАТАЕТ HP ДЛЯ ПОДСКАЗКИ!",
		"full_map_assembled": "FULL MAP ASSEMBLED! BOSS DOOR UNLOCKED!",
		"full_map_assembled_ru": "Карта собрана полностью! Дверь босса разблокирована!",
		"acccess_granted": "ACCESS GRANTED! FRAGMENT OBTAINED!",
		"acccess_granted_ru": "ДОСТУП ОТКРЫТ! ФРАГМЕНТ ПОЛУЧЕН!",
		"menu_title": "SHADOW MAZE",
		"menu_title_ru": "ТЕНЕВОЙ ЛАБИРИНТ",
		"character_select": "SELECT CHARACTER",
		"character_select_ru": "ВЫБОР ПЕРСОНАЖА",
		"level_select": "SELECT LEVEL",
		"level_select_ru": "ВЫБОР УРОВНЯ",
		"controls": "CONTROLS",
		"controls_ru": "УПРАВЛЕНИЕ",
		"credits": "CREDITS",
		"credits_ru": "КРЕДИТЫ",
		"fullscreen": "FULLSCREEN",
		"fullscreen_ru": "ПОЛНОЭКРАННЫЙ РЕЖИМ",
		"vsync": "V-SYNC",
		"vsync_ru": "ВЕРТИКАЛЬНАЯ СИНХРОНИЗАЦИЯ",
	}

	var texts_ru: Dictionary = {
		"play": "ИГРАТЬ",
		"characters": "ПЕРСОНАЖИ",
		"shop": "МАГАЗИН",
		"earn_coins": "ЗАРАБОТАТЬ МОНЕТЫ",
		"settings": "НАСТРОЙКИ",
		"exit": "ВЫХОД",
		"rations": "Еда",
		"rations_ru": "Еда",
		"blocks": "Блоки",
		"blocks_ru": "Блоки",
		"legendary_diamond_sword": "АЛМАЗНЫЙ МЕЧ",
		"legendary_diamond_sword_ru": "АЛМАЗНЫЙ МЕЧ",
		"coins": "Монеты: %d",
		"coins_ru": "Монеты: %d",
		"hint_not_enough_hp": "НЕ ХВАТАЕТ HP ДЛЯ ПОДСКАЗКИ!",
		"hint_not_enough_hp_ru": "НЕ ХВАТАЕТ HP ДЛЯ ПОДСКАЗКИ!",
		"full_map_assembled": "Карта собрана полностью! Дверь босса разблокирована!",
		"full_map_assembled_ru": "Карта собрана полностью! Дверь босса разблокирована!",
		"acccess_granted": "ДОСТУП ОТКРЫТ! ФРАГМЕНТ ПОЛУЧЕН!",
		"acccess_granted_ru": "ДОСТУП ОТКРЫТ! ФРАГМЕНТ ПОЛУЧЕН!",
		"menu_title": "ТЕНЕВОЙ ЛАБИРИНТ",
		"menu_title_ru": "ТЕНЕВОЙ ЛАБИРИНТ",
		"character_select": "ВЫБОР ПЕРСОНАЖА",
		"character_select_ru": "ВЫБОР ПЕРСОНАЖА",
		"level_select": "ВЫБОР УРОВНЯ",
		"level_select_ru": "ВЫБОР УРОВНЯ",
		"controls": "УПРАВЛЕНИЕ",
		"controls_ru": "УПРАВЛЕНИЕ",
		"credits": "КРЕДИТЫ",
		"credits_ru": "КРЕДИТЫ",
		"fullscreen": "ПОЛНОЭКРАННЫЙ РЕЖИМ",
		"fullscreen_ru": "ПОЛНОЭКРАННЫЙ РЕЖИМ",
		"vsync": "ВЕРТИКАЛЬНАЯ СИНХРОНИЗАЦИЯ",
		"vsync_ru": "ВЕРТИКАЛЬНАЯ СИНХРОНИЗАЦИЯ",
	}

	if language == "RU":
		if key in texts_ru:
			return texts_ru[key]
		else:
			return texts_en[key]
	else:
		if key in texts_en:
			return texts_en[key]
		else:
			return texts_ru[key]

func _on_language_changed() -> void:
	if language == "EN":
		language = "RU"
	else:
		language = "EN"
	language_changed.emit(language)
	save_game()

func unlock_next_level(level_number: int) -> void:
	unlocked_levels = clampi(maxi(unlocked_levels, level_number + 1), 1, MAX_LEVELS)
	save_game()

func record_boss_defeat() -> void:
	bosses_defeated = mini(MAX_LEVELS, bosses_defeated + 1)
	if bosses_defeated >= MAX_LEVELS:
		unlock_achievement("maze_conqueror")
	save_game()

func unlock_achievement(achievement_id: String) -> void:
	if achievements.has(achievement_id):
		achievements[achievement_id] = true
		save_game()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_audio_settings()
	save_game()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_audio_settings()
	save_game()

func set_muted(value: bool) -> void:
	is_muted = value
	_apply_audio_settings()
	save_game()

func _apply_audio_settings() -> void:
	var master_index: int = AudioServer.get_bus_index("Master")
	if master_index >= 0:
		AudioServer.set_bus_mute(master_index, is_muted)
	var music_index: int = AudioServer.get_bus_index("Music")
	if music_index >= 0:
		AudioServer.set_bus_volume_linear(music_index, music_volume)
	var sfx_index: int = AudioServer.get_bus_index("SFX")
	if sfx_index >= 0:
		AudioServer.set_bus_volume_linear(sfx_index, sfx_volume)

func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_window_settings()
	save_game()

func set_vsync(enabled: bool) -> void:
	vsync = enabled
	_apply_window_settings()
	save_game()

func _apply_window_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var vsync_mode: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)


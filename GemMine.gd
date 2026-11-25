extends Control
class_name GemMine

const GRID_SIZE: int = 6
const CRYSTAL_TYPES: int = 5
const MOVES_LIMIT: int = 15
const MATCH_SCORE: int = 10

var grid: Array = []
var moves_remaining: int = MOVES_LIMIT
var matched_this_turn: int = 0
var selected_cell: Vector2i = Vector2i(-1, -1)
var game_over: bool = false

const TEXT_EN: Dictionary = {"gem_mine_title": "GEM MINE - MATCH-3", "moves_remaining": "Moves remaining: %d", "coins_earned": "Coins earned: %d", "game_over": "Game Over", "final_coins": "Final coins: %d", "collect": "COLLECT & CLOSE", "instructions": "Click a crystal, then an adjacent crystal to swap. Match 3+ to clear!", "earned_coins": "Earned %d coins! +%d to your total.", "no_matches": "No matches this turn"}

const TEXT_RU: Dictionary = {"gem_mine_title": "МАГАЗИН КРИСТАЛЛОВ - 3 В РЯДУ", "moves_remaining": "Оставшиеся ходы: %d", "coins_earned": "Начислено монет: %d", "game_over": "Игра окончена", "final_coins": "Итоговые монеты: %d", "collect": "ЗАБРАТЬ И ВЫЙТИ", "instructions": "Нажмите на кристалл, затем на соседний кристалл — поменяйте местами. Соберите 3 и более одинаковых, чтобы исчезну!", "earned_coins": "Набрано %d монет! +%d к вашему общему счету.", "no_matches": "Ничего не подобрано за ход"}

func _ready() -> void:
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    var manager: Node = get_node("/root/GameManager") as Node
    var current_lang: String = manager.get("language")
    var texts: Dictionary
    if current_lang == "RU":
        texts = TEXT_RU
    else:
        texts = TEXT_EN
    
    $TitleLabel.text = texts["gem_mine_title"]
    $MovesLabel.text = texts["moves_remaining"] % MOVES_LIMIT
    $CoinsLabel.text = texts["coins_earned"] % 0
    $GameOverLabel.text = texts["game_over"]
    $FinalCoinsLabel.text = texts["final_coins"] % 0
    $CollectButton.text = texts["collect"]
    $InstructionsLabel.text = texts["instructions"]
    
    _init_grid()
    _update_moves_label()
    _update_coins_label()
    _connect_signals()

func _init_grid() -> void:
    grid = []
    for y in range(GRID_SIZE):
        var row = []
        for x in range(GRID_SIZE):
            row.append(0)
        grid.append(row)
    
    var crystal_ids = Array()
    for i in range(CRYSTAL_TYPES):
        var count = int(GRID_SIZE * GRID_SIZE / CRYSTAL_TYPES)
        for j in range(count):
            crystal_ids.append(i)
    while crystal_ids.size() < GRID_SIZE * GRID_SIZE:
        crystal_ids.append(randi() % CRYSTAL_TYPES)
    
    for i in range(crystal_ids.size() - 1, 0, -1):
        var j = randi() % (i + 1)
        var tmp = crystal_ids[i]
        crystal_ids[i] = crystal_ids[j]
        crystal_ids[j] = tmp
    
    var idx = 0
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            grid[y][x] = crystal_ids[idx]
            idx += 1
    
    while _has_matches():
        _shuffle_grid()

func _has_matches() -> bool:
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE - 2):
            if grid[y][x] == grid[y][x+1] == grid[y][x+2] and grid[y][x] != 0:
                return true
    for x in range(GRID_SIZE):
        for y in range(GRID_SIZE - 2):
            if grid[y][x] == grid[y+1][x] == grid[y+2][x] and grid[y][x] != 0:
                return true
    return false

func _shuffle_grid() -> void:
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var nx = randi() % GRID_SIZE
            var ny = randi() % GRID_SIZE
            var temp = grid[y][x]
            grid[y][x] = grid[ny][nx]
            grid[ny][nx] = temp

func _on_cell_pressed(cell_pos: Vector2i) -> void:
    if game_over or selected_cell == Vector2i(-1, -1):
        selected_cell = cell_pos
        return
    
    var target_cell = cell_pos
    var dx = abs(selected_cell.x - target_cell.x)
    var dy = abs(selected_cell.y - target_cell.y)
    
    if dx + dy != 1:
        selected_cell = Vector2i(-1, -1)
        return
    
    var temp = grid[selected_cell.y][selected_cell.x]
    grid[selected_cell.y][selected_cell.x] = grid[target_cell.y][target_cell.x]
    grid[target_cell.y][target_cell.x] = temp
    
    matched_this_turn = _check_matches()
    
    if matched_this_turn == 0:
        var temp2 = grid[selected_cell.y][selected_cell.x]
        grid[selected_cell.y][selected_cell.x] = grid[target_cell.y][target_cell.x]
        grid[target_cell.y][target_cell.x] = temp2
        moves_remaining -= 1
        _update_moves_label()
        if moves_remaining <= 0:
            _end_game()
        selected_cell = Vector2i(-1, -1)
        return
    
    selected_cell = Vector2i(-1, -1)
    _apply_gravity()
    moves_remaining -= 1
    _update_moves_label()
    
    if moves_remaining <= 0 and not _has_matches():
        _end_game()
    elif not _has_matches() and moves_remaining > 0:
        _add_new_crystals()
    
    while _has_matches():
        matched_this_turn += _clear_matches()
        _apply_gravity()
        matched_this_turn += _check_matches()
    
    _update_coins_label()

func _check_matches() -> int:
    var count = 0
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE - 2):
            if grid[y][x] == grid[y][x+1] == grid[y][x+2] and grid[y][x] != 0:
                count += 1
    for x in range(GRID_SIZE):
        for y in range(GRID_SIZE - 2):
            if grid[y][x] == grid[y+1][x] == grid[y+2][x] and grid[y][x] != 0:
                count += 1
    return count

func _clear_matches() -> int:
    var total_removed = 0
    var removed_cells = Array()
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            if _is_part_of_match(y, x):
                removed_cells.append(Vector2i(x, y))
    for cell in removed_cells:
        grid[cell.y][cell.x] = 0
        total_removed += 1
    return total_removed

func _is_part_of_match(y: int, x: int) -> bool:
    if x <= GRID_SIZE - 3 and grid[y][x] == grid[y][x+1] == grid[y][x+2] and grid[y][x] != 0:
        return true
    if x >= 2 and grid[y][x] == grid[y][x-1] == grid[y][x-2] and grid[y][x] != 0:
        return true
    if y <= GRID_SIZE - 3 and grid[y][x] == grid[y+1][x] == grid[y+2][x] and grid[y][x] != 0:
        return true
    if y >= 2 and grid[y][x] == grid[y-1][x] == grid[y-2][x] and grid[y][x] != 0:
        return true
    return false

func _apply_gravity() -> void:
    for x in range(GRID_SIZE):
        var empty_slots = 0
        for y in range(GRID_SIZE - 1, -1, -1):
            if grid[y][x] == 0:
                empty_slots += 1
            elif empty_slots > 0:
                grid[y + empty_slots][x] = grid[y][x]
                grid[y][x] = 0
        for i in range(empty_slots):
            grid[i].append(randi() % CRYSTAL_TYPES)

func _add_new_crystals() -> void:
    for x in range(GRID_SIZE):
        for y in range(GRID_SIZE - 1, -1, -1):
            if grid[y][x] == 0:
                grid[y][x] = randi() % CRYSTAL_TYPES

func _on_collect_pressed() -> void:
    var manager: Node = get_node_or_null("/root/GameManager") as Node
    var coins_earned = int(matched_this_turn / 3) * MATCH_SCORE
    if coins_earned > 0:
        if manager != null:
            var current_coins: int = int(manager.get("coins"))
            manager.set("coins", current_coins + coins_earned)
        var current_lang = manager.get("language") if manager != null else "EN"
        var lang_texts: Dictionary = TEXT_RU if current_lang == "RU" else TEXT_EN
        _show_notification(lang_texts["earned_coins"] % [coins_earned, coins_earned])
    else:
        var current_lang = manager.get("language") if manager != null else "EN"
        var lang_texts: Dictionary = TEXT_RU if current_lang == "RU" else TEXT_EN
        _show_notification(lang_texts["no_matches"])
    _exit_game()

func _show_notification(text: String) -> void:
    print("NOTIFICATION: %s" % text)

func _end_game() -> void:
    game_over = true
    var manager: Node = get_node_or_null("/root/GameManager") as Node
    var total_earned = matched_this_turn / 3 * MATCH_SCORE
    if manager != null:
        var current_coins: int = int(manager.get("coins"))
        manager.set("coins", current_coins + total_earned)
    var panel = get_node_or_null("GameOverPanel")
    if panel != null:
        panel.visible = true
    var final_coins_lbl = get_node_or_null("FinalCoinsLabel")
    if final_coins_lbl != null:
        var current_lang = manager.get("language") if manager != null else "EN"
        var lang_texts: Dictionary = TEXT_RU if current_lang == "RU" else TEXT_EN
        final_coins_lbl.text = lang_texts["final_coins"] % total_earned

func _exit_game() -> void:
    get_tree().change_scene_to_file("res://MainMenu.tscn")

func _connect_signals() -> void:
    $CollectButton.pressed.connect(_on_collect_pressed)
    connect("mouse_pressed", _on_grid_mouse_pressed)

func _on_grid_mouse_pressed(button: int, position: Vector2) -> void:
    if game_over:
        return
    var viewport_size = get_viewport_rect().size
    var cell_x = int(position.x / (viewport_size.x / GRID_SIZE))
    var cell_y = int(position.y / (viewport_size.y / GRID_SIZE))
    if cell_x >= 0 and cell_x < GRID_SIZE and cell_y >= 0 and cell_y < GRID_SIZE:
        _on_cell_pressed(Vector2i(cell_x, cell_y))

func _update_moves_label() -> void:
    var manager: Node = get_node("/root/GameManager") as Node
    var current_lang = manager.get("language")
    var texts: Dictionary
    if current_lang == "RU":
        texts = TEXT_RU
    else:
        texts = TEXT_EN
    $MovesLabel.text = texts["moves_remaining"] % moves_remaining

func _update_coins_label() -> void:
    var manager: Node = get_node("/root/GameManager") as Node
    var current_coins: int = int(manager.get("coins"))
    var current_lang = manager.get("language")
    var texts: Dictionary
    if current_lang == "RU":
        texts = TEXT_RU
    else:
        texts = TEXT_EN
    $CoinsLabel.text = texts["coins_earned"] % current_coins

extends Node2D

const TEAM_PLAYER := "player"
const TEAM_ENEMY := "enemy"
const MODE_IDLE := "idle"
const MODE_MOVE := "move"
const MODE_ATTACK := "attack"
const MODE_LOCKED := "locked"
const NO_CELL := Vector2i(-999, -999)

const SOURCE_ID := 0
const MAP_CENTER := Vector2i(6, 4)
const MAP_RADIUS := 6
const LABEL_OFFSET := Vector2(14, 14)
const UNIT_OFFSET := Vector2(0, -10)
const STEP_TIME := 0.12
const OBJECTIVE_TEXT := "Objective: Defeat both raiders and hold the crossing."
const DIRS := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const BOARD_TARGET_RATIO := Vector2(0.33, 0.67)
const BOARD_SCALE := 2.35

const GRASS_TILE := Vector2i(5, 2)
const PATH_TILE := Vector2i(2, 1)
const WATER_TILE := Vector2i(4, 10)
const CLIFF_MID_TILE := Vector2i(6, 5)
const CLIFF_BASE_TILE := Vector2i(8, 6)
const BUSH_TILE := Vector2i(8, 2)
const ROCK_TILE := Vector2i(2, 5)
const FLOWER_TILE := Vector2i(8, 3)

const MOVE_FILL := Color(0.24, 0.80, 1.0, 0.22)
const MOVE_LINE := Color(0.60, 0.95, 1.0, 0.95)
const PATH_FILL := Color(1.0, 1.0, 1.0, 0.06)
const PATH_LINE := Color(0.98, 1.0, 1.0, 0.90)
const ATTACK_FILL := Color(1.0, 0.26, 0.24, 0.22)
const ATTACK_LINE := Color(1.0, 0.58, 0.52, 0.95)
const SELECT_LINE := Color(1.0, 0.96, 0.62, 1.0)
const HOVER_OK := Color(1.0, 0.92, 0.23, 1.0)
const HOVER_BAD := Color(1.0, 0.42, 0.38, 1.0)
const PLAYER_PRIMARY := Color(0.25, 0.67, 1.0, 1.0)
const PLAYER_SECONDARY := Color(0.16, 0.29, 0.47, 1.0)
const PLAYER_CLOAK := Color(0.20, 0.44, 0.72, 1.0)
const ENEMY_PRIMARY := Color(0.95, 0.39, 0.34, 1.0)
const ENEMY_SECONDARY := Color(0.46, 0.16, 0.14, 1.0)
const ENEMY_CLOAK := Color(0.66, 0.24, 0.21, 1.0)
const SKIN_TONE := Color(0.98, 0.84, 0.70, 1.0)

const WATER_CELLS := [Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3), Vector2i(5, 4), Vector2i(7, 4), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(6, 6)]
const PATH_CELLS := [Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(6, 4), Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 4), Vector2i(4, 3), Vector2i(4, 5), Vector2i(8, 3), Vector2i(8, 5)]
const BUSH_CELLS := [Vector2i(2, 5), Vector2i(4, 6), Vector2i(8, 2), Vector2i(9, 6)]
const ROCK_CELLS := [Vector2i(4, 2), Vector2i(8, 6), Vector2i(11, 4)]
const FLOWER_CELLS := [Vector2i(1, 4), Vector2i(3, 1), Vector2i(7, 7), Vector2i(10, 1), Vector2i(10, 7)]
const FOREST_DECOR := [
	{"cell": Vector2i(1, 3), "texture": "res://assets/forest_sheet_512/09_rock_cluster.png", "blocking": true, "scale": 0.72},
	{"cell": Vector2i(2, 6), "texture": "res://assets/forest_sheet_512/10_stump_moss.png", "blocking": false, "scale": 0.78},
	{"cell": Vector2i(4, 1), "texture": "res://assets/forest_sheet_512/13_fence_wood.png", "blocking": false, "scale": 0.78},
	{"cell": Vector2i(9, 1), "texture": "res://assets/forest_sheet_512/07_fern.png", "blocking": false, "scale": 0.72},
	{"cell": Vector2i(11, 2), "texture": "res://assets/forest_sheet_512/05_bush_round.png", "blocking": true, "scale": 0.72},
	{"cell": Vector2i(11, 6), "texture": "res://assets/forest_sheet_512/16_barrel_wood.png", "blocking": false, "scale": 0.56},
	{"cell": Vector2i(5, 1), "texture": "res://assets/forest_sheet_512/06_mushrooms_red.png", "blocking": false, "scale": 0.66},
	{"cell": Vector2i(9, 7), "texture": "res://assets/forest_sheet_512/08_flowers_wild.png", "blocking": false, "scale": 0.66},
]

@onready var ground_tile_map: TileMapLayer = $GroundTileMapLayer
@onready var cliff_mid_tile_map: TileMapLayer = $CliffMidTileMapLayer
@onready var cliff_base_tile_map: TileMapLayer = $CliffBaseTileMapLayer
@onready var obstacle_tile_map: TileMapLayer = $ObstacleTileMapLayer
@onready var decor_tile_map: TileMapLayer = $DecorTileMapLayer

var _hud_layer
var _status_label
var _objective_label
var _log_label
var _coord_label
var _hint_label
var _info_label
var _forecast_label
var _phase_label
var _wait_button
var _end_turn_button
var _restart_button
var _sprite_decor_layer
var _actor_layer
var _overlay_layer
var _layer_base_positions = {}

var _terrain_by_cell = {}
var _obstacle_cells = {}
var _reachable_cells = {}
var _attack_cells: Array = []
var _preview_path: Array = []
var _units: Array = []
var _unit_markers = {}
var _turn_number := 1
var _current_team := TEAM_PLAYER
var _selected_unit_id := -1
var _hovered_cell := Vector2i.ZERO
var _has_hover := false
var _mode := MODE_IDLE
var _input_locked := false
var _log_message := "Click a blue unit to begin."
var _victory_text := ""


func _ready() -> void:
	_build_runtime_layers()
	_cache_layer_base_positions()
	_build_hud()
	get_viewport().size_changed.connect(_center_board)
	_setup_demo()


func _process(_delta: float) -> void:
	_update_hover()
	_update_unit_marker_effects()


func _unhandled_input(event: InputEvent) -> void:
	if _input_locked:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_left_click()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_right_click()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and _current_team == TEAM_PLAYER and not _is_battle_over() and _mode != MODE_ATTACK:
			_cycle_selectable_unit()
		elif event.keycode == KEY_SPACE and _selected_unit_id != -1 and _current_team == TEAM_PLAYER and not _is_battle_over():
			_confirm_wait()
	elif event.is_action_pressed("ui_accept") and _current_team == TEAM_PLAYER and not _is_battle_over():
		_end_player_turn_early()


func _build_runtime_layers() -> void:
	_sprite_decor_layer = Node2D.new()
	_sprite_decor_layer.y_sort_enabled = true
	_sprite_decor_layer.z_index = 3
	add_child(_sprite_decor_layer)
	_actor_layer = Node2D.new()
	_actor_layer.y_sort_enabled = true
	_actor_layer.z_index = 4
	add_child(_actor_layer)
	_overlay_layer = Node2D.new()
	_overlay_layer.z_index = 20
	add_child(_overlay_layer)


func _cache_layer_base_positions() -> void:
	_layer_base_positions = {
		"ground": ground_tile_map.position,
		"cliff_mid": cliff_mid_tile_map.position,
		"cliff_base": cliff_base_tile_map.position,
		"obstacle": obstacle_tile_map.position,
		"decor": decor_tile_map.position,
		"sprite_decor": _sprite_decor_layer.position,
		"actor": _actor_layer.position,
		"overlay": _overlay_layer.position,
	}


func _center_board() -> void:
	var viewport_size = get_viewport_rect().size
	var desired_center = Vector2(viewport_size.x * BOARD_TARGET_RATIO.x, viewport_size.y * BOARD_TARGET_RATIO.y)
	var local_center = ground_tile_map.map_to_local(MAP_CENTER)
	var scale_vec = Vector2.ONE * BOARD_SCALE
	var offset = desired_center - (local_center * BOARD_SCALE)

	_apply_board_transform(ground_tile_map, "ground", offset, scale_vec)
	_apply_board_transform(cliff_mid_tile_map, "cliff_mid", offset, scale_vec)
	_apply_board_transform(cliff_base_tile_map, "cliff_base", offset, scale_vec)
	_apply_board_transform(obstacle_tile_map, "obstacle", offset, scale_vec)
	_apply_board_transform(decor_tile_map, "decor", offset, scale_vec)
	_apply_board_transform(_sprite_decor_layer, "sprite_decor", offset, scale_vec)
	_apply_board_transform(_actor_layer, "actor", offset, scale_vec)
	_apply_board_transform(_overlay_layer, "overlay", offset, scale_vec)


func _apply_board_transform(layer: Node2D, key: String, offset: Vector2, scale_vec: Vector2) -> void:
	var base: Vector2 = _layer_base_positions[key]
	layer.scale = scale_vec
	layer.position = (base * BOARD_SCALE) + offset


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 100
	add_child(_hud_layer)
	_status_label = _make_label(Vector2(14, 10), Color.WHITE, 4)
	_objective_label = _make_label(Vector2(14, 38), Color(0.86, 0.96, 1.0, 1.0), 3)
	_objective_label.text = OBJECTIVE_TEXT
	_log_label = _make_label(Vector2(14, 66), Color(1.0, 0.94, 0.78, 1.0), 3)
	_hint_label = _make_label(Vector2(14, 94), Color(0.82, 0.86, 0.92, 1.0), 2)
	_hint_label.text = "LMB: select / move / attack    RMB/Space: wait    Tab: next unit    Enter: end turn"
	_coord_label = _make_label(Vector2.ZERO, Color.WHITE, 3)
	_coord_label.visible = false
	_info_label = _make_label(Vector2(900, 128), Color(0.90, 0.98, 1.0, 1.0), 3)
	_forecast_label = _make_label(Vector2(900, 228), Color(1.0, 0.95, 0.84, 1.0), 3)
	_phase_label = _make_label(Vector2(350, 18), Color.WHITE, 5)
	_phase_label.size = Vector2(320, 40)
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.visible = false
	_wait_button = _make_button("Wait", Vector2(900, 14), _confirm_wait)
	_end_turn_button = _make_button("End Turn", Vector2(1080, 14), _end_player_turn_early)
	_restart_button = _make_button("Restart", Vector2(1080, 64), _setup_demo)


func _make_label(pos: Vector2, color: Color, outline: int) -> Label:
	var label = Label.new()
	label.position = pos
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", outline)
	_hud_layer.add_child(label)
	return label


func _make_button(text: String, pos: Vector2, callback: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(160, 42)
	button.pressed.connect(callback)
	_hud_layer.add_child(button)
	return button


func _setup_demo() -> void:
	_current_team = TEAM_PLAYER
	_turn_number = 1
	_selected_unit_id = -1
	_mode = MODE_IDLE
	_input_locked = false
	_reachable_cells.clear()
	_attack_cells.clear()
	_preview_path.clear()
	_log_message = "Blue squad moves first. Take the center path or flank the pond."
	_victory_text = ""
	_generate_battlefield()
	_units = [
		{"id": 1, "team": TEAM_PLAYER, "name": "Vanguard", "role": "shield", "cell": Vector2i(2, 4), "move": 4, "attack": 3, "hp": 8, "max_hp": 8, "acted": false},
		{"id": 2, "team": TEAM_PLAYER, "name": "Scout", "role": "blade", "cell": Vector2i(3, 5), "move": 5, "attack": 2, "hp": 5, "max_hp": 5, "acted": false},
		{"id": 101, "team": TEAM_ENEMY, "name": "Raider", "role": "axe", "cell": Vector2i(10, 3), "move": 3, "attack": 3, "hp": 5, "max_hp": 5, "acted": false},
		{"id": 102, "team": TEAM_ENEMY, "name": "Poacher", "role": "bow", "cell": Vector2i(10, 5), "move": 4, "attack": 2, "hp": 4, "max_hp": 4, "acted": false},
	]
	_center_board()
	_refresh_scene()
	_show_phase_banner("Player Phase", PLAYER_PRIMARY)


func _generate_battlefield() -> void:
	_terrain_by_cell.clear()
	_obstacle_cells.clear()
	ground_tile_map.clear()
	cliff_mid_tile_map.clear()
	cliff_base_tile_map.clear()
	obstacle_tile_map.clear()
	decor_tile_map.clear()
	_clear_children(_sprite_decor_layer)
	for y in range(MAP_CENTER.y - MAP_RADIUS, MAP_CENTER.y + MAP_RADIUS + 1):
		for x in range(MAP_CENTER.x - MAP_RADIUS, MAP_CENTER.x + MAP_RADIUS + 1):
			var cell = Vector2i(x, y)
			if abs(cell.x - MAP_CENTER.x) + abs(cell.y - MAP_CENTER.y) > MAP_RADIUS:
				continue
			cliff_mid_tile_map.set_cell(cell, SOURCE_ID, CLIFF_MID_TILE)
			cliff_base_tile_map.set_cell(cell, SOURCE_ID, CLIFF_BASE_TILE)
			if WATER_CELLS.has(cell):
				_terrain_by_cell[cell] = "water"
				ground_tile_map.set_cell(cell, SOURCE_ID, WATER_TILE)
			elif PATH_CELLS.has(cell):
				_terrain_by_cell[cell] = "path"
				ground_tile_map.set_cell(cell, SOURCE_ID, PATH_TILE)
			else:
				_terrain_by_cell[cell] = "grass"
				ground_tile_map.set_cell(cell, SOURCE_ID, GRASS_TILE)
	for cell in BUSH_CELLS:
		obstacle_tile_map.set_cell(cell, SOURCE_ID, BUSH_TILE)
		_obstacle_cells[cell] = true
	for cell in ROCK_CELLS:
		obstacle_tile_map.set_cell(cell, SOURCE_ID, ROCK_TILE)
		_obstacle_cells[cell] = true
	for cell in FLOWER_CELLS:
		if has_ground(cell) and not _obstacle_cells.has(cell):
			decor_tile_map.set_cell(cell, SOURCE_ID, FLOWER_TILE)
	for entry in FOREST_DECOR:
		_place_forest_decor(entry)


func _place_forest_decor(entry: Dictionary) -> void:
	var cell = entry["cell"]
	if entry.get("blocking", false):
		_obstacle_cells[cell] = true
		if obstacle_tile_map.get_cell_source_id(cell) == -1:
			obstacle_tile_map.set_cell(cell, SOURCE_ID, BUSH_TILE)
	var texture = load(entry["texture"]) as Texture2D
	if texture == null:
		return
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var decor_scale = float(entry.get("scale", 1.0))
	sprite.scale = Vector2.ONE * decor_scale
	sprite.position = ground_tile_map.map_to_local(cell) - Vector2(texture.get_width() * 0.5 * decor_scale, (texture.get_height() - 6.0) * decor_scale)
	_sprite_decor_layer.add_child(sprite)


func _update_hover() -> void:
	var old_hover = _hovered_cell
	var old_has_hover = _has_hover
	var cell = ground_tile_map.local_to_map(ground_tile_map.get_local_mouse_position())
	_has_hover = has_ground(cell)
	if _has_hover:
		_hovered_cell = cell
		_coord_label.visible = true
		_coord_label.text = "(%d, %d) %s" % [cell.x, cell.y, _terrain_summary(cell)]
		_coord_label.position = get_viewport().get_mouse_position() + LABEL_OFFSET
	else:
		_coord_label.visible = false
	var next_preview = _build_preview_path()
	if old_has_hover != _has_hover or (_has_hover and old_hover != _hovered_cell) or not _paths_match(_preview_path, next_preview):
		_preview_path = next_preview
		_rebuild_overlay()
		_update_hud()


func _build_preview_path() -> Array:
	if _selected_unit_id == -1 or _mode != MODE_MOVE or not _has_hover or not _reachable_cells.has(_hovered_cell):
		return []
	var start = _selected_cell()
	if _hovered_cell == start:
		return []
	return _find_path(start, _hovered_cell, _selected_unit_id)


func _handle_left_click() -> void:
	if _current_team != TEAM_PLAYER or _is_battle_over():
		return
	var cell = ground_tile_map.local_to_map(ground_tile_map.get_local_mouse_position())
	if not has_ground(cell):
		if _mode == MODE_MOVE:
			_clear_selection()
		return
	var target_index = _get_unit_index_at(cell)
	if target_index != -1:
		var target = _units[target_index]
		if target["team"] == TEAM_PLAYER and not bool(target["acted"]) and _mode != MODE_ATTACK:
			_select_unit(int(target["id"]))
			return
		if target["team"] == TEAM_ENEMY and _attack_cells.has(cell):
			_player_attack(target_index)
			return
	if _selected_unit_id != -1 and _mode == MODE_MOVE and _reachable_cells.has(cell) and cell != _selected_cell():
		_move_selected_unit(cell)


func _handle_right_click() -> void:
	if _mode == MODE_ATTACK:
		_confirm_wait()
	else:
		_clear_selection()


func _select_unit(unit_id: int) -> void:
	_selected_unit_id = unit_id
	_mode = MODE_MOVE
	_refresh_scene()


func _clear_selection() -> void:
	_selected_unit_id = -1
	_mode = MODE_IDLE
	_reachable_cells.clear()
	_attack_cells.clear()
	_preview_path.clear()
	_refresh_scene()


func _cycle_selectable_unit() -> void:
	var candidates: Array = []
	for unit in _units:
		if unit["team"] == TEAM_PLAYER and int(unit["hp"]) > 0 and not bool(unit["acted"]):
			candidates.append(int(unit["id"]))
	if candidates.is_empty():
		return
	var next_index = 0
	if _selected_unit_id != -1:
		var current_index = candidates.find(_selected_unit_id)
		if current_index != -1:
			next_index = (current_index + 1) % candidates.size()
	_select_unit(candidates[next_index])


func _confirm_wait() -> void:
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return
	_units[unit_index]["acted"] = true
	_log_message = "%s waits." % _units[unit_index]["name"]
	_after_player_action()


func _move_selected_unit(destination: Vector2i) -> void:
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return
	var path = _find_path(_units[unit_index]["cell"], destination, _selected_unit_id)
	if path.is_empty():
		return
	_input_locked = true
	_mode = MODE_LOCKED
	_preview_path.clear()
	await _animate_unit_movement(_selected_unit_id, path)
	_units[unit_index]["cell"] = destination
	_input_locked = false
	_mode = MODE_ATTACK
	_refresh_scene()
	if _attack_cells.is_empty():
		_units[unit_index]["acted"] = true
		_log_message = "%s moves to (%d, %d) and waits." % [_units[unit_index]["name"], destination.x, destination.y]
		_after_player_action()
	else:
		_log_message = "%s moved. Choose a target or press Wait." % _units[unit_index]["name"]
		_update_hud()


func _player_attack(target_index: int) -> void:
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return
	_input_locked = true
	_mode = MODE_LOCKED
	await _animate_attack(_selected_unit_id, _units[target_index]["cell"])
	_apply_attack(unit_index, target_index)
	_units[unit_index]["acted"] = true
	_input_locked = false
	_after_player_action()


func _animate_unit_movement(unit_id: int, path: Array) -> void:
	var marker = _unit_markers.get(unit_id)
	if marker == null:
		return
	var tween = create_tween()
	for step in path:
		tween.tween_property(marker, "position", ground_tile_map.map_to_local(step) + UNIT_OFFSET, STEP_TIME)
	await tween.finished


func _animate_attack(unit_id: int, target_cell: Vector2i) -> void:
	var marker = _unit_markers.get(unit_id)
	if marker == null:
		return
	var start = marker.position
	var target = ground_tile_map.map_to_local(target_cell) + UNIT_OFFSET
	var tween = create_tween()
	tween.tween_property(marker, "position", start.lerp(target, 0.35), 0.08)
	tween.tween_property(marker, "position", start, 0.08)
	await tween.finished


func _after_player_action() -> void:
	_selected_unit_id = -1
	_mode = MODE_IDLE
	_reachable_cells.clear()
	_attack_cells.clear()
	_preview_path.clear()
	if _resolve_battle_state():
		_refresh_scene()
		return
	if _all_team_units_acted(TEAM_PLAYER):
		_run_enemy_turn()
	else:
		_refresh_scene()


func _end_player_turn_early() -> void:
	if _current_team != TEAM_PLAYER or _input_locked or _is_battle_over():
		return
	_log_message = "Player turn ended early."
	_run_enemy_turn()


func _run_enemy_turn() -> void:
	_current_team = TEAM_ENEMY
	_mode = MODE_LOCKED
	_selected_unit_id = -1
	_reachable_cells.clear()
	_attack_cells.clear()
	_preview_path.clear()
	for i in range(_units.size()):
		if _units[i]["team"] == TEAM_ENEMY and int(_units[i]["hp"]) > 0:
			_units[i]["acted"] = false
	_input_locked = true
	_show_phase_banner("Enemy Phase", ENEMY_PRIMARY)
	_refresh_scene()
	await get_tree().create_timer(0.2).timeout
	for i in range(_units.size()):
		if _units[i]["team"] != TEAM_ENEMY or int(_units[i]["hp"]) <= 0:
			continue
		await _enemy_take_action(i)
		if _resolve_battle_state():
			_input_locked = false
			_refresh_scene()
			return
		await get_tree().create_timer(0.1).timeout
	_turn_number += 1
	for i in range(_units.size()):
		if _units[i]["team"] == TEAM_PLAYER and int(_units[i]["hp"]) > 0:
			_units[i]["acted"] = false
	_current_team = TEAM_PLAYER
	_mode = MODE_IDLE
	_input_locked = false
	_log_message = "Player turn %d. Push forward." % _turn_number
	_show_phase_banner("Player Phase", PLAYER_PRIMARY)
	_refresh_scene()


func _enemy_take_action(enemy_index: int) -> void:
	var enemy = _units[enemy_index]
	var targets = _get_attackable_enemy_indexes_from(enemy_index, enemy["cell"], TEAM_PLAYER)
	if targets.is_empty():
		var path = _find_enemy_move_path(enemy_index)
		if not path.is_empty():
			await _animate_unit_movement(int(enemy["id"]), path)
			_units[enemy_index]["cell"] = path[path.size() - 1]
			enemy = _units[enemy_index]
			targets = _get_attackable_enemy_indexes_from(enemy_index, enemy["cell"], TEAM_PLAYER)
	if not targets.is_empty():
		var defender_index = _pick_best_attack_target(enemy_index, targets)
		await _animate_attack(int(enemy["id"]), _units[defender_index]["cell"])
		_apply_attack(enemy_index, defender_index)
	else:
		_log_message = "%s waits." % enemy["name"]
	_units[enemy_index]["acted"] = true
	_refresh_scene()


func _find_enemy_move_path(enemy_index: int) -> Array:
	return _find_approach_path_for_unit(enemy_index, TEAM_PLAYER)


func _apply_attack(attacker_index: int, defender_index: int) -> void:
	var preview = _build_combat_preview(attacker_index, defender_index)
	var attacker_name = _units[attacker_index]["name"]
	var defender_name = _units[defender_index]["name"]
	_units[defender_index]["hp"] = preview["defender_hp_after"]
	_log_message = "%s hits %s for %d damage." % [attacker_name, defender_name, preview["damage"]]
	if int(_units[defender_index]["hp"]) <= 0:
		_log_message += " %s is defeated." % defender_name
		return
	if int(preview["counter_damage"]) > 0:
		_units[attacker_index]["hp"] = preview["attacker_hp_after"]
		_log_message += " %s counters for %d." % [defender_name, preview["counter_damage"]]
		if int(_units[attacker_index]["hp"]) <= 0:
			_log_message += " %s falls." % attacker_name


func _resolve_battle_state() -> bool:
	if _alive_unit_indexes(TEAM_PLAYER).is_empty() or _alive_unit_indexes(TEAM_ENEMY).is_empty():
		_victory_text = "Victory. The crossing is secure." if not _alive_unit_indexes(TEAM_PLAYER).is_empty() else "Defeat. The raiders overran the line."
		_log_message = _victory_text
		return true
	return false


func _refresh_scene() -> void:
	_refresh_unit_markers()
	_rebuild_selection_cache()
	_preview_path = _build_preview_path()
	_rebuild_overlay()
	_update_hud()


func _refresh_unit_markers() -> void:
	var alive = {}
	for unit in _units:
		if int(unit["hp"]) <= 0:
			continue
		var id = unit["id"]
		alive[id] = true
		if not _unit_markers.has(id):
			_unit_markers[id] = _create_unit_marker()
			_actor_layer.add_child(_unit_markers[id])
		_update_unit_marker(_unit_markers[id], unit)
	for id in _unit_markers.keys():
		if alive.has(id):
			continue
		_unit_markers[id].queue_free()
		_unit_markers.erase(id)


func _create_unit_marker() -> Node2D:
	var root = Node2D.new()
	var select = Polygon2D.new()
	select.name = "SelectionGlow"
	select.polygon = PackedVector2Array([Vector2(0, -10), Vector2(20, 0), Vector2(0, 10), Vector2(-20, 0)])
	select.position = Vector2(0, 12)
	select.color = Color(1.0, 0.96, 0.44, 0.0)
	root.add_child(select)

	var base_ring = Line2D.new()
	base_ring.name = "BaseRing"
	base_ring.width = 2
	base_ring.closed = true
	base_ring.points = PackedVector2Array([Vector2(0, 2), Vector2(13, 10), Vector2(0, 18), Vector2(-13, 10)])
	root.add_child(base_ring)

	var shadow = Polygon2D.new()
	shadow.polygon = PackedVector2Array([Vector2(0, -8), Vector2(16, 0), Vector2(0, 8), Vector2(-16, 0)])
	shadow.color = Color(0, 0, 0, 0.26)
	shadow.position = Vector2(0, 12)
	root.add_child(shadow)

	var anchor = Node2D.new()
	anchor.name = "BodyAnchor"
	root.add_child(anchor)

	var cloak = Polygon2D.new()
	cloak.name = "Cloak"
	cloak.polygon = PackedVector2Array([Vector2(0, -13), Vector2(12, -2), Vector2(8, 14), Vector2(-8, 14), Vector2(-12, -2)])
	anchor.add_child(cloak)

	var legs = Line2D.new()
	legs.name = "Legs"
	legs.width = 2
	legs.points = PackedVector2Array([Vector2(-4, 14), Vector2(-2, 6), Vector2(0, 14), Vector2(2, 6), Vector2(4, 14)])
	anchor.add_child(legs)

	var body = Polygon2D.new()
	body.name = "Body"
	body.polygon = PackedVector2Array([Vector2(0, -14), Vector2(10, -5), Vector2(7, 9), Vector2(-7, 9), Vector2(-10, -5)])
	anchor.add_child(body)

	var head = Polygon2D.new()
	head.name = "Head"
	head.polygon = _make_circle_points(4.6, 8, Vector2(0, -18))
	anchor.add_child(head)

	var weapon = Line2D.new()
	weapon.name = "Weapon"
	weapon.width = 2
	anchor.add_child(weapon)

	var offhand = Polygon2D.new()
	offhand.name = "Offhand"
	anchor.add_child(offhand)

	var frame = Line2D.new()
	frame.name = "Frame"
	frame.width = 2
	frame.closed = true
	frame.points = body.polygon
	anchor.add_child(frame)

	var hp_back = Line2D.new()
	hp_back.name = "HealthBack"
	hp_back.width = 4
	hp_back.default_color = Color(0.04, 0.05, 0.07, 0.95)
	hp_back.points = PackedVector2Array([Vector2(-12, -24), Vector2(12, -24)])
	root.add_child(hp_back)

	var hp_fill = Line2D.new()
	hp_fill.name = "HealthFill"
	hp_fill.width = 2
	hp_fill.points = PackedVector2Array([Vector2(-11, -24), Vector2(11, -24)])
	root.add_child(hp_fill)

	var badge = Label.new()
	badge.name = "Badge"
	badge.position = Vector2(-12, -33)
	badge.size = Vector2(24, 14)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Color.WHITE)
	badge.add_theme_color_override("font_outline_color", Color.BLACK)
	badge.add_theme_constant_override("outline_size", 2)
	root.add_child(badge)

	return root


func _update_unit_marker(marker: Node2D, unit: Dictionary) -> void:
	marker.position = ground_tile_map.map_to_local(unit["cell"]) + UNIT_OFFSET
	var body_anchor = marker.get_node("BodyAnchor") as Node2D
	var selection_glow = marker.get_node("SelectionGlow") as Polygon2D
	var base_ring = marker.get_node("BaseRing") as Line2D
	var cloak = marker.get_node("BodyAnchor/Cloak") as Polygon2D
	var body = marker.get_node("BodyAnchor/Body") as Polygon2D
	var head = marker.get_node("BodyAnchor/Head") as Polygon2D
	var weapon = marker.get_node("BodyAnchor/Weapon") as Line2D
	var offhand = marker.get_node("BodyAnchor/Offhand") as Polygon2D
	var frame = marker.get_node("BodyAnchor/Frame") as Line2D
	var hp_fill = marker.get_node("HealthFill") as Line2D
	var badge = marker.get_node("Badge") as Label
	var legs = marker.get_node("BodyAnchor/Legs") as Line2D

	body_anchor.position = Vector2.ZERO
	var primary = PLAYER_PRIMARY if unit["team"] == TEAM_PLAYER else ENEMY_PRIMARY
	var secondary = PLAYER_SECONDARY if unit["team"] == TEAM_PLAYER else ENEMY_SECONDARY
	var cloak_color = PLAYER_CLOAK if unit["team"] == TEAM_PLAYER else ENEMY_CLOAK
	if bool(unit["acted"]) and _current_team == unit["team"]:
		primary = primary.darkened(0.35)
		secondary = secondary.darkened(0.35)
		cloak_color = cloak_color.darkened(0.35)

	body.color = primary
	cloak.color = cloak_color
	head.color = SKIN_TONE
	legs.default_color = secondary
	frame.default_color = Color.WHITE if unit["id"] == _selected_unit_id else Color(0.06, 0.10, 0.16, 1.0)
	base_ring.default_color = Color(1.0, 0.95, 0.70, 1.0) if unit["id"] == _selected_unit_id else secondary
	selection_glow.visible = unit["id"] == _selected_unit_id
	badge.text = String(unit["name"]).left(1)
	badge.modulate = Color(1.0, 0.98, 0.94, 1.0) if unit["team"] == TEAM_PLAYER else Color(1.0, 0.92, 0.88, 1.0)

	var hp_ratio = float(unit["hp"]) / max(1.0, float(unit["max_hp"]))
	hp_fill.default_color = Color(0.44, 0.94, 0.48, 1.0) if hp_ratio > 0.6 else Color(1.0, 0.84, 0.30, 1.0) if hp_ratio > 0.3 else Color(1.0, 0.42, 0.36, 1.0)
	hp_fill.points = PackedVector2Array([Vector2(-11, -24), Vector2(-11 + 22.0 * hp_ratio, -24)])
	_apply_unit_role_visuals(unit, weapon, offhand, secondary)


func _apply_unit_role_visuals(unit: Dictionary, weapon: Line2D, offhand: Polygon2D, accent: Color) -> void:
	var role = String(unit.get("role", "blade"))
	weapon.default_color = accent
	offhand.color = accent
	offhand.visible = true
	match role:
		"shield":
			weapon.points = PackedVector2Array([Vector2(6, -7), Vector2(16, -19)])
			offhand.polygon = PackedVector2Array([Vector2(-12, -7), Vector2(-4, -10), Vector2(-2, -2), Vector2(-10, 1)])
		"axe":
			weapon.points = PackedVector2Array([Vector2(4, -9), Vector2(15, -21)])
			offhand.polygon = PackedVector2Array([Vector2(12, -20), Vector2(17, -17), Vector2(10, -12), Vector2(8, -15)])
		"bow":
			weapon.points = PackedVector2Array([Vector2(9, -13), Vector2(14, -4), Vector2(11, 7)])
			offhand.polygon = PackedVector2Array([Vector2(6, -12), Vector2(8, -10), Vector2(7, 7), Vector2(5, 5)])
		_:
			weapon.points = PackedVector2Array([Vector2(7, -5), Vector2(16, -11)])
			offhand.polygon = PackedVector2Array([Vector2(-10, -3), Vector2(-4, -5), Vector2(-2, 1), Vector2(-8, 3)])


func _update_unit_marker_effects() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	for unit in _units:
		if int(unit["hp"]) <= 0:
			continue
		var marker = _unit_markers.get(unit["id"])
		if marker == null:
			continue
		var selection_glow = marker.get_node("SelectionGlow") as Polygon2D
		var body_anchor = marker.get_node("BodyAnchor") as Node2D
		var pulse = 0.5 + 0.5 * sin(now * 6.0 + float(unit["id"]))
		var bob = sin(now * 3.0 + float(unit["id"])) * 1.2
		body_anchor.position.y = bob
		if int(unit["id"]) == _selected_unit_id:
			selection_glow.color = Color(1.0, 0.94, 0.42, 0.18 + pulse * 0.12)
			selection_glow.scale = Vector2.ONE * (1.02 + pulse * 0.10)
		else:
			selection_glow.color = Color(0, 0, 0, 0)
			selection_glow.scale = Vector2.ONE


func _rebuild_selection_cache() -> void:
	_reachable_cells.clear()
	_attack_cells.clear()
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return
	var unit = _units[unit_index]
	if int(unit["hp"]) <= 0 or bool(unit["acted"]) or unit["team"] != TEAM_PLAYER or _current_team != TEAM_PLAYER:
		return
	if _mode == MODE_ATTACK:
		for idx in _get_attackable_enemy_indexes_from(unit_index, unit["cell"], TEAM_ENEMY):
			_attack_cells.append(_units[idx]["cell"])
		return
	_reachable_cells = _compute_reachable(unit)
	for idx in _get_attackable_enemy_indexes_from(unit_index, unit["cell"], TEAM_ENEMY):
		_attack_cells.append(_units[idx]["cell"])


func _rebuild_overlay() -> void:
	_clear_children(_overlay_layer)
	for cell in _reachable_cells.keys():
		if cell != _selected_cell():
			_overlay_layer.add_child(_make_highlight(cell, MOVE_FILL, MOVE_LINE, 1.5))
	for cell in _preview_path:
		_overlay_layer.add_child(_make_highlight(cell, PATH_FILL, PATH_LINE, 2.0))
	for cell in _attack_cells:
		_overlay_layer.add_child(_make_highlight(cell, ATTACK_FILL, ATTACK_LINE, 1.8))
	if _selected_cell() != NO_CELL:
		_overlay_layer.add_child(_make_highlight(_selected_cell(), Color(0, 0, 0, 0), SELECT_LINE, 2.2))
	if _has_hover:
		var color = HOVER_BAD
		if _attack_cells.has(_hovered_cell):
			color = ATTACK_LINE
		elif _reachable_cells.has(_hovered_cell):
			color = MOVE_LINE
		elif has_ground(_hovered_cell) and not has_obstacle(_hovered_cell) and _terrain_name(_hovered_cell) != "water":
			color = HOVER_OK
		_overlay_layer.add_child(_make_highlight(_hovered_cell, Color(0, 0, 0, 0), color, 2.0))
	if _selected_cell() != NO_CELL and _has_hover and _attack_cells.has(_hovered_cell):
		_overlay_layer.add_child(_make_attack_preview(_selected_cell(), _hovered_cell))


func _make_highlight(cell: Vector2i, fill_color: Color, line_color: Color, width: float) -> Node2D:
	var holder = Node2D.new()
	holder.position = ground_tile_map.map_to_local(cell)
	var fill = Polygon2D.new()
	fill.polygon = PackedVector2Array([Vector2(0, -8), Vector2(16, 0), Vector2(0, 8), Vector2(-16, 0)])
	fill.color = fill_color
	holder.add_child(fill)
	var frame = Line2D.new()
	frame.width = width
	frame.closed = true
	frame.default_color = line_color
	frame.points = fill.polygon
	holder.add_child(frame)
	return holder


func _make_attack_preview(from_cell: Vector2i, to_cell: Vector2i) -> Node2D:
	var holder = Node2D.new()
	var line = Line2D.new()
	line.width = 3
	line.default_color = ATTACK_LINE
	line.points = PackedVector2Array([ground_tile_map.map_to_local(from_cell), ground_tile_map.map_to_local(to_cell)])
	holder.add_child(line)

	var burst = Polygon2D.new()
	burst.position = ground_tile_map.map_to_local(to_cell)
	burst.polygon = PackedVector2Array([Vector2(0, -9), Vector2(4, -4), Vector2(10, 0), Vector2(4, 4), Vector2(0, 9), Vector2(-4, 4), Vector2(-10, 0), Vector2(-4, -4)])
	burst.color = Color(1.0, 0.75, 0.66, 0.34)
	holder.add_child(burst)
	return holder


func _update_hud() -> void:
	_status_label.text = "Turn %d  %s Phase" % [_turn_number, "Player" if _current_team == TEAM_PLAYER else "Enemy"]
	_objective_label.text = _victory_text if _is_battle_over() else OBJECTIVE_TEXT
	_log_label.text = _log_message
	_info_label.text = _selected_unit_text()
	_forecast_label.text = _forecast_text()
	_wait_button.text = "Skip Attack" if _mode == MODE_ATTACK else "Wait"
	_wait_button.disabled = _find_unit_index(_selected_unit_id) == -1 or _input_locked or _current_team != TEAM_PLAYER or _is_battle_over()
	_end_turn_button.disabled = _input_locked or _current_team != TEAM_PLAYER or _is_battle_over()
	_restart_button.disabled = _input_locked


func _selected_unit_text() -> String:
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return "Selected Unit\nNone"
	var unit = _units[unit_index]
	var state = "Choose destination" if _mode == MODE_MOVE else "Choose target or wait"
	return "Selected Unit\n%s  [%s]\nHP %d/%d  Move %d  Atk %d  Range %s  Guard %d\nState: %s" % [unit["name"], String(unit.get("role", "unit")).capitalize(), unit["hp"], unit["max_hp"], unit["move"], unit["attack"], _unit_range_text(unit), _unit_guard_bonus(unit) + _terrain_defense_bonus(unit["cell"]), state]


func _forecast_text() -> String:
	if _is_battle_over():
		return "Forecast\nBattle finished.\nPress Restart to play again."
	var unit_index = _find_unit_index(_selected_unit_id)
	if unit_index == -1:
		return "Forecast\nSelect a blue unit."
	if _has_hover and _attack_cells.has(_hovered_cell):
		var target_index = _get_unit_index_at(_hovered_cell)
		if target_index != -1:
			var preview = _build_combat_preview(unit_index, target_index)
			var counter_text = "No counter"
			if int(preview["counter_damage"]) > 0:
				counter_text = "Counter %d | Your HP %d -> %d" % [preview["counter_damage"], preview["attacker_hp_before"], preview["attacker_hp_after"]]
			return "Forecast\n%s -> %s\nDamage %d | HP %d -> %d\n%s" % [preview["attacker_name"], preview["defender_name"], preview["damage"], preview["defender_hp_before"], preview["defender_hp_after"], counter_text]
	if not _preview_path.is_empty():
		var post_targets = _get_attackable_enemy_indexes_from(unit_index, _hovered_cell, TEAM_ENEMY)
		if not post_targets.is_empty():
			var best_target = _pick_best_attack_target(unit_index, post_targets, _hovered_cell)
			var preview = _build_combat_preview(unit_index, best_target, _hovered_cell)
			return "Forecast\nMove to (%d, %d)\nSteps %d / %d\nThen hit %s for %d" % [_hovered_cell.x, _hovered_cell.y, _preview_path.size(), _units[unit_index]["move"], preview["defender_name"], preview["damage"]]
		return "Forecast\nMove to (%d, %d)\nSteps %d / %d\nNo target in range" % [_hovered_cell.x, _hovered_cell.y, _preview_path.size(), _units[unit_index]["move"]]
	return "Forecast\nBlue tiles: move\nRed tiles: current attack range"


func _compute_reachable(unit: Dictionary) -> Dictionary:
	var frontier: Array = [unit["cell"]]
	var cost = {unit["cell"]: 0}
	while not frontier.is_empty():
		var current = frontier.pop_front()
		for next in DIRS:
			var step = current + next
			if not _can_unit_enter(step, int(unit["id"])) or cost.has(step):
				continue
			var next_cost = int(cost[current]) + 1
			if next_cost > int(unit["move"]):
				continue
			cost[step] = next_cost
			frontier.append(step)
	return cost


func _find_path(start: Vector2i, goal: Vector2i, moving_unit_id: int) -> Array:
	if start == goal:
		return []
	var frontier: Array = [start]
	var came_from = {start: start}
	while not frontier.is_empty():
		var current = frontier.pop_front()
		if current == goal:
			break
		for dir in DIRS:
			var next = current + dir
			if next != goal and not _can_unit_enter(next, moving_unit_id):
				continue
			if came_from.has(next):
				continue
			came_from[next] = current
			frontier.append(next)
	if not came_from.has(goal):
		return []
	var path: Array = []
	var cursor = goal
	while cursor != start:
		path.push_front(cursor)
		cursor = came_from[cursor]
	return path


func _can_unit_enter(cell: Vector2i, moving_unit_id: int) -> bool:
	return has_ground(cell) and _terrain_name(cell) != "water" and not has_obstacle(cell) and not _is_cell_occupied(cell, moving_unit_id)


func _alive_unit_indexes(team: String) -> Array:
	var result: Array = []
	for i in range(_units.size()):
		if _units[i]["team"] == team and int(_units[i]["hp"]) > 0:
			result.append(i)
	return result


func _all_team_units_acted(team: String) -> bool:
	for unit in _units:
		if unit["team"] == team and int(unit["hp"]) > 0 and not bool(unit["acted"]):
			return false
	return true


func _get_attackable_enemy_indexes_from(attacker_index: int, from_cell: Vector2i, target_team: String) -> Array:
	var result: Array = []
	if attacker_index == -1 or int(_units[attacker_index]["hp"]) <= 0:
		return result
	var attacker = _units[attacker_index]
	for i in range(_units.size()):
		if _units[i]["team"] != target_team or int(_units[i]["hp"]) <= 0:
			continue
		if _unit_can_attack_from(attacker, from_cell, _units[i]["cell"]):
			result.append(i)
	return result


func _get_adjacent_enemy_indexes(cell: Vector2i, target_team: String) -> Array:
	var result: Array = []
	for dir in DIRS:
		var idx = _get_unit_index_at(cell + dir)
		if idx != -1 and _units[idx]["team"] == target_team:
			result.append(idx)
	return result


func _pick_lowest_hp_unit(indexes: Array) -> int:
	var best = indexes[0]
	for idx in indexes:
		if int(_units[idx]["hp"]) < int(_units[best]["hp"]):
			best = idx
	return best


func _pick_best_attack_target(attacker_index: int, indexes: Array, from_cell: Vector2i = NO_CELL) -> int:
	var best = indexes[0]
	var best_score := -INF
	for idx in indexes:
		var preview = _build_combat_preview(attacker_index, idx, from_cell)
		var score := float(preview["damage"]) * 10.0 - float(preview["counter_damage"]) * 6.0
		if bool(preview["can_defeat"]):
			score += 100.0
		score -= float(preview["defender_hp_after"]) * 2.0
		if score > best_score:
			best_score = score
			best = idx
	return best


func _find_approach_path_for_unit(unit_index: int, target_team: String) -> Array:
	var unit = _units[unit_index]
	var start = unit["cell"]
	var best_path: Array = []
	var best_score := -INF
	for target_index in _alive_unit_indexes(target_team):
		var target_cell = _units[target_index]["cell"]
		for candidate in _terrain_by_cell.keys():
			if candidate != start and not _can_unit_enter(candidate, int(unit["id"])):
				continue
			if not _unit_can_attack_from(unit, candidate, target_cell):
				continue
			var full_path = _find_path(start, candidate, int(unit["id"]))
			if full_path.is_empty() and candidate != start:
				continue
			var partial: Array = []
			var limit = min(int(unit["move"]), full_path.size())
			for i in range(limit):
				partial.append(full_path[i])
			var final_cell = start if partial.is_empty() else partial[partial.size() - 1]
			var targets = _get_attackable_enemy_indexes_from(unit_index, final_cell, target_team)
			var score := -float(full_path.size()) * 8.0 - float(_distance_to_team(final_cell, target_team)) * 2.0
			if not targets.is_empty():
				var best_target = _pick_best_attack_target(unit_index, targets, final_cell)
				var preview = _build_combat_preview(unit_index, best_target, final_cell)
				score += 400.0 + float(preview["damage"]) * 12.0 - float(preview["counter_damage"]) * 8.0
				if bool(preview["can_defeat"]):
					score += 100.0
			if _terrain_defense_bonus(final_cell) > 0:
				score += 3.0
			if final_cell == start:
				score -= 6.0
			if score > best_score:
				best_score = score
				best_path = partial
	return best_path


func _get_unit_index_at(cell: Vector2i) -> int:
	for i in range(_units.size()):
		if int(_units[i]["hp"]) > 0 and _units[i]["cell"] == cell:
			return i
	return -1


func _find_unit_index(unit_id: int) -> int:
	for i in range(_units.size()):
		if int(_units[i]["id"]) == unit_id:
			return i
	return -1


func _is_cell_occupied(cell: Vector2i, moving_unit_id: int = -1) -> bool:
	for unit in _units:
		if int(unit["hp"]) > 0 and int(unit["id"]) != moving_unit_id and unit["cell"] == cell:
			return true
	return false


func _selected_cell() -> Vector2i:
	var idx = _find_unit_index(_selected_unit_id)
	return _units[idx]["cell"] if idx != -1 else NO_CELL


func _terrain_summary(cell: Vector2i) -> String:
	var terrain = _terrain_name(cell)
	var guard = _terrain_defense_bonus(cell)
	return "%s  Guard +%d" % [terrain.capitalize(), guard] if guard > 0 else terrain.capitalize()


func _terrain_name(cell: Vector2i) -> String:
	return _terrain_by_cell.get(cell, "void")


func _terrain_defense_bonus(cell: Vector2i) -> int:
	match _terrain_name(cell):
		"grass":
			return 1
		_:
			return 0


func _unit_min_range(unit: Dictionary) -> int:
	return 2 if String(unit.get("role", "")) == "bow" else 1


func _unit_max_range(unit: Dictionary) -> int:
	return 3 if String(unit.get("role", "")) == "bow" else 1


func _unit_range_text(unit: Dictionary) -> String:
	var min_range = _unit_min_range(unit)
	var max_range = _unit_max_range(unit)
	return str(min_range) if min_range == max_range else "%d-%d" % [min_range, max_range]


func _unit_guard_bonus(unit: Dictionary) -> int:
	return 1 if String(unit.get("role", "")) == "shield" else 0


func _cell_distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _unit_can_attack_from(attacker: Dictionary, from_cell: Vector2i, target_cell: Vector2i) -> bool:
	var distance = _cell_distance(from_cell, target_cell)
	return distance >= _unit_min_range(attacker) and distance <= _unit_max_range(attacker)


func _estimate_damage(attacker: Dictionary, defender: Dictionary, defender_cell: Vector2i) -> int:
	var defense = _terrain_defense_bonus(defender_cell) + _unit_guard_bonus(defender)
	return max(1, int(attacker["attack"]) - defense)


func _build_combat_preview(attacker_index: int, defender_index: int, from_cell: Vector2i = NO_CELL) -> Dictionary:
	var attacker = _units[attacker_index]
	var defender = _units[defender_index]
	var attack_cell = from_cell if from_cell != NO_CELL else attacker["cell"]
	var damage = _estimate_damage(attacker, defender, defender["cell"])
	var defender_after = max(0, int(defender["hp"]) - damage)
	var can_counter = defender_after > 0 and _unit_can_attack_from(defender, defender["cell"], attack_cell)
	var counter_damage = 0
	var attacker_after = int(attacker["hp"])
	if can_counter:
		counter_damage = _estimate_damage(defender, attacker, attack_cell)
		attacker_after = max(0, attacker_after - counter_damage)
	return {
		"attacker_name": attacker["name"],
		"defender_name": defender["name"],
		"damage": damage,
		"counter_damage": counter_damage,
		"attacker_hp_before": int(attacker["hp"]),
		"attacker_hp_after": attacker_after,
		"defender_hp_before": int(defender["hp"]),
		"defender_hp_after": defender_after,
		"can_counter": can_counter,
		"can_defeat": defender_after <= 0,
	}


func _distance_to_team(from_cell: Vector2i, target_team: String) -> int:
	var best := 999999
	for i in range(_units.size()):
		if _units[i]["team"] != target_team or int(_units[i]["hp"]) <= 0:
			continue
		best = min(best, _cell_distance(from_cell, _units[i]["cell"]))
	return best


func _paths_match(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] != b[i]:
			return false
	return true


func _is_battle_over() -> bool:
	return not _victory_text.is_empty()


func has_ground(cell: Vector2i) -> bool:
	return _terrain_by_cell.has(cell)


func has_obstacle(cell: Vector2i) -> bool:
	return _obstacle_cells.has(cell)


func is_cell_walkable(cell: Vector2i) -> bool:
	return has_ground(cell) and _terrain_name(cell) != "water" and not has_obstacle(cell) and not _is_cell_occupied(cell)


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.free()


func _show_phase_banner(text: String, color: Color) -> void:
	_phase_label.text = text
	_phase_label.visible = true
	_phase_label.modulate = Color(color.r, color.g, color.b, 0.0)
	_phase_label.scale = Vector2.ONE * 0.92
	var tween = create_tween()
	tween.tween_property(_phase_label, "modulate", Color(color.r, color.g, color.b, 1.0), 0.12)
	tween.parallel().tween_property(_phase_label, "scale", Vector2.ONE, 0.14)
	tween.tween_interval(0.32)
	tween.tween_property(_phase_label, "modulate", Color(color.r, color.g, color.b, 0.0), 0.24)
	tween.finished.connect(func() -> void:
		_phase_label.visible = false
	)


func _make_circle_points(radius: float, segments: int, center: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(segments):
		var angle = TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points

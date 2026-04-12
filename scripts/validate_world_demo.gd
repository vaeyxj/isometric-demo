extends SceneTree

const WORLD_SCENE := preload("res://scenes/world.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WORLD_SCENE.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	_assert(world._current_team == world.TEAM_PLAYER, "battle should start on player phase")
	_assert(world._units.size() == 4, "demo should spawn 4 units")
	_assert(world._unit_max_range(world._units[3]) == 3, "poacher should keep ranged attack rules")

	var opened := false
	for round_idx in range(6):
		await _play_player_round(world)
		await _wait_until_player_phase(world)
		var enemy_alive = world._alive_unit_indexes(world.TEAM_ENEMY)
		if enemy_alive.size() < 2:
			opened = true
			break

	_assert(opened, "player automation should defeat at least one enemy within 6 rounds")

	var safety := 0
	while not world._is_battle_over() and safety < 10:
		await _play_player_round(world)
		await _wait_until_player_phase(world)
		safety += 1

	_assert(world._is_battle_over(), "demo should resolve to victory or defeat")
	_assert(world._alive_unit_indexes(world.TEAM_PLAYER).size() > 0, "automation should not lose the skirmish")
	_assert(world._alive_unit_indexes(world.TEAM_ENEMY).is_empty(), "automation should clear both enemies")
	print("VALIDATION_OK turn=%d log=%s" % [world._turn_number, world._log_message])
	quit()


func _play_player_round(world) -> void:
	var player_ids: Array = []
	for unit in world._units:
		if unit["team"] == world.TEAM_PLAYER and int(unit["hp"]) > 0:
			player_ids.append(int(unit["id"]))

	for unit_id in player_ids:
		if world._current_team != world.TEAM_PLAYER or world._is_battle_over():
			return
		var unit_index = world._find_unit_index(unit_id)
		if unit_index == -1 or bool(world._units[unit_index]["acted"]):
			continue
		await _take_best_action(world, unit_id)
		await _wait_for_unlock(world)
		if world._current_team != world.TEAM_PLAYER:
			return


func _take_best_action(world, unit_id: int) -> void:
	var unit_index = world._find_unit_index(unit_id)
	_assert(unit_index != -1, "unit %d should exist" % unit_id)
	var unit = world._units[unit_index]
	var targets = world._get_attackable_enemy_indexes_from(unit_index, unit["cell"], world.TEAM_ENEMY)
	if not targets.is_empty():
		world._select_unit(unit_id)
		await process_frame
		await world._player_attack(_pick_target(world, unit_index, targets))
		return

	world._select_unit(unit_id)
	await process_frame
	var plan = _choose_destination(world, unit)
	if plan["destination"] == unit["cell"]:
		world._confirm_wait()
		return

	await world._move_selected_unit(plan["destination"])
	await _wait_for_unlock(world)
	if world._current_team != world.TEAM_PLAYER or world._is_battle_over():
		return
	if world._mode == world.MODE_ATTACK and not world._attack_cells.is_empty():
		var target_cell = plan["target_cell"]
		if target_cell == Vector2i(-999, -999) or not world._attack_cells.has(target_cell):
			target_cell = world._attack_cells[0]
		var target_index = world._get_unit_index_at(target_cell)
		_assert(target_index != -1, "attack target should exist")
		await world._player_attack(target_index)
	elif world._mode == world.MODE_ATTACK:
		world._confirm_wait()


func _choose_destination(world, unit: Dictionary) -> Dictionary:
	var unit_index = world._find_unit_index(int(unit["id"]))
	var path = world._find_approach_path_for_unit(unit_index, world.TEAM_ENEMY)
	var destination: Vector2i = unit["cell"] if path.is_empty() else path[path.size() - 1]
	var attack_targets = world._get_attackable_enemy_indexes_from(unit_index, destination, world.TEAM_ENEMY)
	var target_cell := Vector2i(-999, -999)
	if not attack_targets.is_empty():
		var best_target = _pick_target(world, unit_index, attack_targets, destination)
		target_cell = world._units[best_target]["cell"]
	return {"destination": destination, "target_cell": target_cell}


func _pick_target(world, attacker_index: int, indexes: Array, from_cell: Vector2i = Vector2i(-999, -999)) -> int:
	return world._pick_best_attack_target(attacker_index, indexes, from_cell)


func _wait_until_player_phase(world) -> void:
	var guard := 0
	while guard < 600:
		if world._is_battle_over():
			return
		if world._current_team == world.TEAM_PLAYER and not world._input_locked:
			return
		await process_frame
		guard += 1
	_assert(false, "world did not return to player phase")


func _wait_for_unlock(world) -> void:
	var guard := 0
	while guard < 600:
		if not world._input_locked:
			return
		await process_frame
		guard += 1
	_assert(false, "world remained input locked")


func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("VALIDATION_FAIL: %s" % message)
	quit(1)

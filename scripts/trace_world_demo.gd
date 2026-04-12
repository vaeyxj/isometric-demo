extends SceneTree

const WORLD_SCENE := preload("res://scenes/world.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world = WORLD_SCENE.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	print(_snapshot(world, "start"))

	for i in range(10):
		await _play_player_round(world)
		await _wait_until_player_phase(world)
		print(_snapshot(world, "after round %d" % (i + 1)))
		if world._is_battle_over():
			break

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
	var unit = world._units[unit_index]
	var targets = world._get_attackable_enemy_indexes_from(unit_index, unit["cell"], world.TEAM_ENEMY)
	if not targets.is_empty():
		world._select_unit(unit_id)
		await process_frame
		await world._player_attack(world._pick_best_attack_target(unit_index, targets))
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
		await world._player_attack(world._get_unit_index_at(target_cell))
	elif world._mode == world.MODE_ATTACK:
		world._confirm_wait()


func _choose_destination(world, unit: Dictionary) -> Dictionary:
	var reachable = world._compute_reachable(unit)
	var unit_index = world._find_unit_index(int(unit["id"]))
	var best_cell: Vector2i = unit["cell"]
	var best_target_cell := Vector2i(-999, -999)
	var best_score := -INF

	for cell in reachable.keys():
		var score := -float(world._distance_to_team(cell, world.TEAM_ENEMY)) * 10.0
		var attack_targets = world._get_attackable_enemy_indexes_from(unit_index, cell, world.TEAM_ENEMY)
		if not attack_targets.is_empty():
			var best_target = world._pick_best_attack_target(unit_index, attack_targets, cell)
			var preview = world._build_combat_preview(unit_index, best_target, cell)
			score += 500.0 + float(preview["damage"]) * 12.0 - float(preview["counter_damage"]) * 8.0
			score -= float(preview["defender_hp_after"]) * 2.0
			best_target_cell = world._units[best_target]["cell"]
		if world._terrain_name(cell) == "path":
			score += 4.0
		if world._terrain_defense_bonus(cell) > 0:
			score += 3.0
		if cell == unit["cell"]:
			score -= 6.0
		if score > best_score:
			best_score = score
			best_cell = cell
			if attack_targets.is_empty():
				best_target_cell = Vector2i(-999, -999)

	return {"destination": best_cell, "target_cell": best_target_cell}


func _snapshot(world, label: String) -> String:
	var rows: Array[String] = [label]
	for unit in world._units:
		rows.append("%s %s hp=%d cell=%s acted=%s" % [unit["team"], unit["name"], unit["hp"], str(unit["cell"]), str(unit["acted"])])
	rows.append("turn=%d phase=%s log=%s" % [world._turn_number, world._current_team, world._log_message])
	return "\n".join(rows)


func _wait_until_player_phase(world) -> void:
	var guard := 0
	while guard < 600:
		if world._is_battle_over():
			return
		if world._current_team == world.TEAM_PLAYER and not world._input_locked:
			return
		await process_frame
		guard += 1


func _wait_for_unlock(world) -> void:
	var guard := 0
	while guard < 600:
		if not world._input_locked:
			return
		await process_frame
		guard += 1

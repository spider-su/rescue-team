extends RefCounted
## Contextual goals, not a solution playback system. Hints never act on the board.
static func goal(level: RefCounted) -> Dictionary:
	if level.valve_pos.x >= 0 and not level.water_drained:
		return _goal("valve", "engineer", level.valve_pos, "Drain the flooded route.", "Select ENGINEER, then tap the valve wheel.")
	if level.bridge_pos.x >= 0 and not level.bridge_built:
		return _goal("bridge", "engineer", level.bridge_pos, "The gap needs a safe crossing.", "Select ENGINEER, then tap the broken bridge to repair it.")
	# Mission 05 puts the fire in front of the crate approach; the gate is not
	# always the first objective. Keep the clue tied to the actual prerequisite.
	if level.level_id == "05" and not level.fire_cleared:
		return _goal("fire", "firefighter", level.fire_pos, "Clear the flame to free the engineer's route.", "Select FIREFIGHTER and tap the flame. Then select ENGINEER to reach the crate.")
	if level.has_gate and not level.gate_is_open():
		if level.level_id == "03":
			return _goal("gate", "engineer", level.crate_pos, "Push the crate north onto the blue switch.", "Select ENGINEER. Approach from below and tap the crate until it rests on the blue switch.")
		if level.level_id == "05":
			return _goal("gate", "engineer", level.crate_pos, "Power the gate with the crate.", "Select ENGINEER. Approach from the left and push toward the blue switch.")
		return _goal("gate", "engineer", level.crate_pos, "Theo can power the gate. Select ENGINEER, then tap the crate.", "Select ENGINEER. Push the highlighted crate toward the blue switch. Leave room behind it.")
	if level.has_fire and not level.fire_cleared:
		# Mission 04 offers a safe side route after the gate opens. A player
		# who has already collected the civilian need not clear an optional fire.
		if level.level_id == "04" and not level.carrying_role.is_empty():
			return _exit_goal(level)
		if level.level_id == "04":
			return _goal("fire", "firefighter", level.fire_pos, "Choose the direct flame corridor or the side lane.", "Maya can clear the flame. Or guide a rescuer along the side lane to the civilian.")
		return _goal("fire", "firefighter", level.fire_pos, "Select FIREFIGHTER, then tap the flame.", "Maya walks to the flame and sprays it. Then tap the next safe destination.")
	if not level.infected.is_empty():
		return _goal("infected", "ranger", level.infected.keys()[0], "Contain the infected blocking the passage.", "Select RANGER, then tap the highlighted infected to approach and stun it.")
	if level.carrying_role.is_empty():
		return _goal("civilian", level.selected, level.civilian_pos, "Select a rescuer, then tap the civilian.", "Tap the civilian to walk over and pick them up. UNDO reverses a whole tap.")
	return _exit_goal(level)

static func _exit_goal(level: RefCounted) -> Dictionary:
	return _goal("exit", level.carrying_role, level.exit_pos, "Take the civilian to the green exit.", "Select the rescuer carrying the civilian, then tap EXIT. If blocked, clear a passage first.")

static func _goal(key: String, role: String, target: Vector2i, nudge: String, detail: String) -> Dictionary:
	return {"key": key, "role": role, "target": target, "nudge": nudge, "detail": detail}

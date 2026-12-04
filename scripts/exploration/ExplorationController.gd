extends RefCounted
class_name ExplorationController

enum MoveMode {
	IDLE,
	WALK,
	RUN,
}

enum SpeedPreset {
	SLOW,
	NORMAL,
	FAST,
}

const SPEED_MULTIPLIERS := {
	SpeedPreset.SLOW: 0.6,
	SpeedPreset.NORMAL: 1.0,
	SpeedPreset.FAST: 1.65,
}

const SPEED_LABELS := {
	SpeedPreset.SLOW: "慢速",
	SpeedPreset.NORMAL: "正常",
	SpeedPreset.FAST: "快速",
}

var is_exploring: bool = true
var is_dragging: bool = false
var speed_preset: int = SpeedPreset.NORMAL
var mode: int = MoveMode.WALK
var facing: int = 1

var position_x: float = 400.0
var ground_y: float = 0.0
var min_x: float = 48.0
var max_x: float = 752.0

var walk_speed: float = 46.0
var run_speed: float = 92.0

var _mode_timer: float = 6.0
var _drag_cooldown: float = 0.0
var scroll_offset: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	_schedule_next_walk()


func set_bounds(left_x: float, right_x: float) -> void:
	min_x = minf(left_x, right_x)
	max_x = maxf(left_x, right_x)
	position_x = clampf(position_x, min_x, max_x)
	if position_x <= min_x:
		facing = 1
	elif position_x >= max_x:
		facing = -1


func configure_from_usable_rect(usable_rect: Rect2i, entity_width: float = 80.0, entity_height: float = 200.0) -> void:
	var half_w := entity_width * 0.5
	var left_x := float(usable_rect.position.x) + half_w
	var right_x := float(usable_rect.end.x) - half_w
	set_bounds(left_x, right_x)
	ground_y = float(usable_rect.end.y) - entity_height


func sync_position(x: float, y: float = ground_y) -> void:
	position_x = clampf(x, min_x, max_x)
	ground_y = y


func set_exploring(active: bool) -> void:
	is_exploring = active
	if not is_exploring:
		mode = MoveMode.IDLE
	elif mode == MoveMode.IDLE:
		mode = MoveMode.WALK
		_schedule_next_walk()


func toggle_exploring() -> bool:
	set_exploring(not is_exploring)
	return is_exploring


func set_speed_preset(preset: int) -> void:
	if SPEED_MULTIPLIERS.has(preset):
		speed_preset = preset


func cycle_speed_preset() -> int:
	speed_preset = (speed_preset + 1) % 3
	return speed_preset


func get_speed_multiplier() -> float:
	return float(SPEED_MULTIPLIERS.get(speed_preset, 1.0))


func get_speed_label() -> String:
	return str(SPEED_LABELS.get(speed_preset, "正常"))


func set_dragging(dragging: bool, cooldown: float = 0.4) -> void:
	is_dragging = dragging
	if dragging:
		_drag_cooldown = 0.0
		mode = MoveMode.IDLE
	else:
		_drag_cooldown = maxf(0.0, cooldown)
		if is_exploring:
			mode = MoveMode.WALK
			_schedule_next_walk()


func is_moving() -> bool:
	return is_exploring and not is_dragging and _drag_cooldown <= 0.0 and mode != MoveMode.IDLE


func is_running() -> bool:
	return is_moving() and mode == MoveMode.RUN


func get_current_speed() -> float:
	if not is_moving():
		return 0.0
	var base_speed := run_speed if mode == MoveMode.RUN else walk_speed
	return base_speed * get_speed_multiplier()


func get_scroll_speed() -> float:
	return get_current_speed() * float(facing)


func step(delta: float) -> float:
	if delta <= 0.0:
		return position_x

	if is_dragging:
		mode = MoveMode.IDLE
		return position_x

	if _drag_cooldown > 0.0:
		_drag_cooldown = maxf(0.0, _drag_cooldown - delta)
		if _drag_cooldown > 0.0:
			return position_x

	if not is_exploring:
		mode = MoveMode.IDLE
		return position_x

	_update_move_mode(delta)
	scroll_offset = fposmod(scroll_offset + get_scroll_speed() * delta, 64.0)
	return scroll_offset


func get_state() -> Dictionary:
	return {
		"is_exploring": is_exploring,
		"speed_preset": speed_preset,
		"facing": facing,
		"position_x": position_x,
	}


func restore_state(data: Dictionary) -> void:
	if data.has("is_exploring"):
		set_exploring(bool(data.get("is_exploring", true)))
	if data.has("speed_preset"):
		set_speed_preset(int(data.get("speed_preset", SpeedPreset.NORMAL)))
	if data.has("facing"):
		facing = -1 if int(data.get("facing", 1)) < 0 else 1
	if data.has("position_x"):
		position_x = clampf(float(data.get("position_x", position_x)), min_x, max_x)


func _update_move_mode(delta: float) -> void:
	_mode_timer -= delta
	if _mode_timer > 0.0:
		return
	if mode == MoveMode.RUN:
		mode = MoveMode.WALK
		_schedule_next_walk()
	else:
		mode = MoveMode.RUN
		_mode_timer = _rng.randf_range(1.8, 3.2)


func _schedule_next_walk() -> void:
	_mode_timer = _rng.randf_range(5.0, 9.0)

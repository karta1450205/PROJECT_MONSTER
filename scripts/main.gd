extends Node2D

const PetScene = preload("res://scenes/pet.tscn")
const SaveScript = preload("res://scripts/save_manager.gd")
const MonsterDataScript = preload("res://scripts/monster_data.gd")
const ExplorationScript = preload("res://scripts/exploration/ExplorationController.gd")
const PetStatusScript = preload("res://scripts/pet/PetStatusManager.gd")
const InventoryScript = preload("res://scripts/pet/InventoryManager.gd")
const PET_SCALE := 1.25
const PET_CENTER := Vector2(180.0, 520.0)
const WINDOW_SIZE := Vector2i(360, 640)
const PET_WIDTH := 100.0
const PET_HEIGHT := 100.0
const EDGE_MARGIN := 8.0
const TAB_NAMES := ["狀態", "背包", "技能", "設定"]
const TAB_WIDTH := 48.0
const TAB_GAP := 2.0
const TAB_START_X := 530.0
const TAB_Y := 174.0
const CONDITION_FIELDS := {"hunger": 100, "mood": 70, "energy": 100, "affinity": 0, "health": 100}

var pet: PetController
var monster: Dictionary
var active_tab := -1
var tabs_visible := false
var wheel_open_time := 0.0
var save_timer := 0.0
var dragging := false
var drag_offset := Vector2.ZERO
var ui_font: Font = ThemeDB.fallback_font
var exploration = ExplorationScript.new()
var status_manager = PetStatusScript.new()
var inventory = InventoryScript.new()
var inventory_feedback := ""
var control_rect := Rect2(32, 210, 150, 28)
var speed_rect := Rect2(194, 210, 150, 28)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui_font = _load_ui_font()
	var saved := SaveScript.load_game()
	var pet_save := status_manager.load_data()
	inventory.load_data(pet_save.get("inventory", {}))
	monster = _restore_monster(saved.get("monster", {}))
	if not pet_save.is_empty():
		monster["condition"] = status_manager.status.duplicate(true)
		if pet_save.has("window_position"):
			saved["window_position"] = pet_save["window_position"]
		if pet_save.has("pet_position"):
			saved["pet_position"] = pet_save["pet_position"]
		if pet_save.has("exploration") and pet_save["exploration"] is Dictionary:
			exploration.restore_state(pet_save["exploration"])
	else:
		status_manager.status = monster["condition"].duplicate(true)
	pet = PetScene.instantiate() as PetController
	pet.position = PET_CENTER
	pet.display_scale = PET_SCALE
	add_child(pet)
	var window_position: Variant = saved.get("window_position", [])
	if window_position is Array and window_position.size() == 2:
		DisplayServer.window_set_position(Vector2i(int(window_position[0]), int(window_position[1])))
	var saved_pet_position: Variant = saved.get("pet_position", [])
	if saved_pet_position is Array and saved_pet_position.size() == 2:
		pet.position = Vector2(float(saved_pet_position[0]), float(saved_pet_position[1]))
	_sync_exploration_bounds(true)
	_update_mouse_region()
	queue_redraw()

func _process(delta: float) -> void:
	if tabs_visible:
		wheel_open_time += delta
	if not dragging:
		exploration.step(delta)
	status_manager.update(delta, exploration.is_exploring)
	monster["condition"] = status_manager.status.duplicate(true)
	_update_mouse_region()
	queue_redraw()
	save_timer += delta
	if save_timer >= 2.0:
		save_timer = 0.0
		_save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _pet_hit_test(event.position) or tabs_visible:
			tabs_visible = not tabs_visible
			active_tab = -1
			wheel_open_time = 0.0
			_update_mouse_region()
			queue_redraw()
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var wheel_action := _wheel_button_at(event.position) if tabs_visible else -1
			if wheel_action >= 0:
				_handle_wheel_action(wheel_action)
				return
			if active_tab == 0 and _handle_inventory_click(event.position):
				queue_redraw()
				return
			if active_tab == 3:
				if Rect2(pet.position.x - 86, pet.position.y - 154, 172, 32).has_point(event.position):
					exploration.toggle_exploring()
				elif Rect2(pet.position.x - 86, pet.position.y - 116, 172, 32).has_point(event.position):
					exploration.cycle_speed_preset()
				elif Rect2(pet.position.x - 86, pet.position.y - 78, 172, 32).has_point(event.position):
					active_tab = -1
				_update_mouse_region()
				queue_redraw()
				return
			if active_tab == 0 and _handle_status_action(event.position):
				_save()
				queue_redraw()
				return
			if _pet_hit_test(event.position):
				dragging = true
				exploration.set_dragging(true)
				drag_offset = event.position - pet.position
			else:
				tabs_visible = false
				active_tab = -1
			_update_mouse_region()
			queue_redraw()
		else:
			dragging = false
			exploration.set_dragging(false)
			_update_mouse_region()
			_save()
	elif event is InputEventMouseMotion and dragging:
		pet.position = get_local_mouse_position() - drag_offset
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var win_pos := DisplayServer.window_get_position()
		pet.position.x = clampf(pet.position.x, float(usable.position.x - win_pos.x) + PET_WIDTH * 0.5, float(usable.end.x - win_pos.x) - PET_WIDTH * 0.5)
		pet.position.y = clampf(pet.position.y, float(usable.position.y - win_pos.y) + PET_HEIGHT * 0.5, float(usable.end.y - win_pos.y) - PET_HEIGHT * 0.5)
		_update_mouse_region()
		_save()

func _wheel_centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var _x := clampf(pet.position.x, 48.0, 312.0)
	var radius := 132.0
	for i in range(4):
		var angle := deg_to_rad(210.0 + 40.0 * float(i))
		result.append(pet.position + Vector2(cos(angle), sin(angle)) * radius)
	return result

func _visible_wheel_centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for center in _wheel_centers():
		result.append(Vector2(
			clampf(center.x, 34.0, float(WINDOW_SIZE.x) - 34.0),
			clampf(center.y, 34.0, float(WINDOW_SIZE.y) - 34.0)
		))
	return result

func _wheel_button_at(point: Vector2) -> int:
	var centers := _visible_wheel_centers()
	for i in range(centers.size()):
		if centers[i].distance_to(point) <= 30.0 and wheel_open_time >= i * 0.08 + 0.12:
			return i
	return -1

func _handle_wheel_action(action: int) -> void:
	match action:
		0:
			active_tab = 0 if active_tab != 0 else -1
		1:
			active_tab = 1
		2:
			active_tab = 2
		3:
			active_tab = 3 if active_tab != 3 else -1
	_update_mouse_region()
	queue_redraw()

func _tab_at(point: Vector2) -> int:
	for i in range(TAB_NAMES.size()):
		var rect := Rect2(TAB_START_X + i * (TAB_WIDTH + TAB_GAP), TAB_Y, TAB_WIDTH, 34.0)
		if rect.has_point(point):
			return i
	return -1

func _handle_status_action(point: Vector2) -> bool:
	var condition: Dictionary = monster["condition"]
	if Rect2(32, 210, 150, 28).has_point(point):
		condition["hunger"] = mini(100, int(condition["hunger"]) + 25)
		condition["mood"] = mini(100, int(condition["mood"]) + 3)
		return true
	if Rect2(194, 210, 150, 28).has_point(point):
		condition["energy"] = mini(100, int(condition["energy"]) + 30)
		return true
	return false

func _inventory_use_rect(panel: Rect2, index: int) -> Rect2:
	return Rect2(panel.position.x + panel.size.x - 58.0, panel.position.y + 124.0 + index * 32.0, 50.0, 22.0)

func _handle_inventory_click(point: Vector2) -> bool:
	var panel := _content_panel_rect()
	var items := inventory.get_items()
	for i in range(items.size()):
		if _inventory_use_rect(panel, i).has_point(point):
			var condition: Dictionary = monster["condition"]
			var result: Dictionary = inventory.use_item(str(items[i]["id"]), condition)
			inventory_feedback = str(result["message"])
			status_manager.status = condition.duplicate(true)
			if bool(result["success"]):
				_save()
			return true
	return panel.has_point(point)

func _sync_exploration_bounds(_reset_position: bool) -> void:
	# The desktop window remains stationary; only the pet's local position changes.
	pet.position.x = clampf(pet.position.x, PET_WIDTH * 0.5, float(WINDOW_SIZE.x) - PET_WIDTH * 0.5)
	pet.position.y = clampf(pet.position.y, PET_HEIGHT * 0.5, float(WINDOW_SIZE.y) - PET_HEIGHT * 0.5)

func _update_mouse_region() -> void:
	var rect := Rect2(pet.position.x - PET_WIDTH * 0.5, pet.position.y - PET_HEIGHT * 0.5, PET_WIDTH, PET_HEIGHT)
	if tabs_visible:
		for center in _visible_wheel_centers():
			rect = rect.merge(Rect2(center - Vector2(32, 32), Vector2(64, 64)))
	if active_tab >= 0:
		rect = rect.merge(_content_panel_rect())
	DisplayServer.window_set_mouse_passthrough(_rect_polygon(rect))

func _content_panel_rect() -> Rect2:
	var tabs := _wheel_centers()
	var highest_button_y := tabs[0].y
	for center in tabs:
		highest_button_y = minf(highest_button_y, center.y)
	var panel_bottom := highest_button_y - 42.0
	var desired_height := 276.0 if active_tab == 0 else 156.0
	var panel_height := minf(desired_height, maxf(96.0, panel_bottom - 12.0))
	var panel_x := clampf(pet.position.x - 125.0, 8.0, float(WINDOW_SIZE.x) - 258.0)
	return Rect2(panel_x, maxf(8.0, panel_bottom - panel_height), 250.0, panel_height)

func _load_ui_font() -> Font:
	var candidates := [
		"C:/Windows/Fonts/msjh.ttc",
		"C:/Windows/Fonts/msjhbd.ttc",
		"C:/Windows/Fonts/msyh.ttc",
		"C:/Windows/Fonts/simhei.ttf"
	]
	for path in candidates:
		if not FileAccess.file_exists(path):
			continue
		var font_file := FontFile.new()
		if font_file.load_dynamic_font(path) == OK:
			font_file.allow_system_fallback = true
			return font_file
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Microsoft JhengHei UI", "Microsoft JhengHei", "Microsoft YaHei"])
	return system_font

func _rect_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])

func _restore_monster(saved_monster: Variant) -> Dictionary:
	var monster_data := MonsterDataScript.create_default()
	if saved_monster is Dictionary:
		monster_data.merge(saved_monster, true)
	var condition: Dictionary = CONDITION_FIELDS.duplicate(true)
	var saved_condition: Variant = monster_data.get("condition", {})
	if saved_condition is Dictionary:
		for key in CONDITION_FIELDS:
			condition[key] = clampi(int(saved_condition.get(key, CONDITION_FIELDS[key])), 0, 100)
	monster_data["condition"] = condition
	return monster_data

func _pet_hit_test(point: Vector2) -> bool:
	var image := pet.pet_texture.get_image()
	if image == null:
		return false
	var bob := sin(pet.animation_time * 7.0) * 2.0
	var texture_position := pet.position + Vector2(-32.0 * PET_SCALE, -32.0 * PET_SCALE + bob * PET_SCALE)
	var local := (point - texture_position) / PET_SCALE
	if local.x < 0.0 or local.y < 0.0 or local.x >= 64.0 or local.y >= 64.0:
		return false
	return image.get_pixelv(Vector2i(local)).a > 0.1

func _save() -> void:
	var screen_position := DisplayServer.window_get_position()
	var extra := {
		"window_position": [screen_position.x, screen_position.y],
		"pet_position": [pet.position.x, pet.position.y],
		"exploration": exploration.get_state(),
		"monster": monster,
		"inventory": inventory.quantities.duplicate(true),
	}
	status_manager.status = monster.get("condition", status_manager.status).duplicate(true)
	status_manager.save_data(extra)
	SaveScript.save_game(extra)

func _draw() -> void:
	_draw_scrolling_ground()
	if tabs_visible:
		var labels := ["狀態", "背包", "技能", "設定"]
		var centers := _visible_wheel_centers()
		for i in range(centers.size()):
			var progress := clampf((wheel_open_time - i * 0.08) / 0.20, 0.0, 1.0)
			progress = 1.0 - pow(1.0 - progress, 3.0)
			var button_center := pet.position.lerp(centers[i], progress)
			var radius := 30.0 * progress
			if radius > 1.0:
				draw_circle(button_center, radius, Color("342c4c", 0.96))
				draw_arc(button_center, radius, 0.0, TAU, 36, Color("c9b7ed"), 2.0)
				if progress > 0.8:
					draw_string(ui_font, button_center + Vector2(-25, 4), labels[i], HORIZONTAL_ALIGNMENT_CENTER, 50, 10, Color.WHITE)
		if active_tab >= 0:
			var panel := _content_panel_rect()
			draw_rect(panel, Color(0.10, 0.12, 0.18, 0.96))
			draw_rect(panel, Color("c9b7ed"), false, 1.0)
			if active_tab == 0:
				_draw_inventory_page()
			elif active_tab == 1:
				_draw_simple_page("背包倉庫", "目前尚無素材、裝備或寵物蛋。")
			elif active_tab == 2:
				_draw_simple_page("技能", "技能功能尚未開放?")
			elif active_tab == 3:
				_draw_settings_page()

func _draw_scrolling_ground() -> void:
	var y := float(WINDOW_SIZE.y - 18)
	draw_rect(Rect2(0, y, WINDOW_SIZE.x, 18), Color(0.12, 0.16, 0.18, 0.75))
	draw_line(Vector2(0, y), Vector2(WINDOW_SIZE.x, y), Color(0.45, 0.72, 0.63, 0.9), 2.0)
	var offset: float = exploration.scroll_offset
	for i in range(-1, 14):
		var x := fposmod(float(i) * 64.0 - offset, float(WINDOW_SIZE.x))
		draw_rect(Rect2(x, y + 6, 24, 4), Color(0.65, 0.78, 0.62, 0.8))

func _draw_status_page() -> void:
	var condition: Dictionary = monster.get("condition", {})
	var panel := _content_panel_rect()
	draw_rect(panel, Color(0.10, 0.12, 0.18, 0.94))
	draw_string(ui_font, panel.position + Vector2(14, 26), str(monster.get("name", "星紋靈犬")), HORIZONTAL_ALIGNMENT_LEFT, 220, 14, Color("fff0c8"))
	var rows := [["飢餓", "hunger"], ["心情", "mood"], ["精力", "energy"], ["親密度", "affinity"], ["健康", "health"]]
	for i in range(rows.size()):
		var y := panel.position.y + 52 + i * 20
		var value := float(condition.get(rows[i][1], 0.0))
		draw_string(ui_font, Vector2(panel.position.x + 14, y), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 65, 11, Color.WHITE)
		draw_rect(Rect2(panel.position.x + 84, y - 9, 140, 8), Color("303547"))
		draw_rect(Rect2(panel.position.x + 84, y - 9, 1.4 * value, 8), Color("68c7bc"))

func _draw_simple_page(title: String, message: String) -> void:
	var panel := _content_panel_rect()
	draw_rect(panel, Color(0.10, 0.12, 0.18, 0.94))
	draw_string(ui_font, panel.position + Vector2(14, 28), title + "?" + message, HORIZONTAL_ALIGNMENT_LEFT, 220, 12, Color.WHITE)

func _draw_settings_page() -> void:
	var panel := _content_panel_rect()
	draw_rect(panel, Color(0.10, 0.12, 0.18, 0.96))
	draw_string(ui_font, panel.position + Vector2(14, 32), "探索?" + ("暫停" if exploration.is_exploring else "繼續"), HORIZONTAL_ALIGNMENT_LEFT, 220, 12, Color.WHITE)
	draw_string(ui_font, panel.position + Vector2(14, 70), "速度?" + exploration.get_speed_label(), HORIZONTAL_ALIGNMENT_LEFT, 220, 12, Color.WHITE)
	draw_string(ui_font, panel.position + Vector2(14, 108), "點此收合設定", HORIZONTAL_ALIGNMENT_LEFT, 220, 12, Color.WHITE)

func _draw_inventory_page() -> void:
	var panel := _content_panel_rect()
	var items := inventory.get_items()
	var condition: Dictionary = monster.get("condition", {})
	draw_string(ui_font, panel.position + Vector2(12, 16), "目前狀態", HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color("fff0c8"))
	var stat_rows := [["飢餓", "hunger"], ["心情", "mood"], ["精力", "energy"], ["親密度", "affinity"], ["健康", "health"]]
	for i in range(stat_rows.size()):
		var y := panel.position.y + 38.0 + float(i) * 16.0
		var value := float(condition.get(stat_rows[i][1], 0.0))
		draw_string(ui_font, Vector2(panel.position.x + 12, y), stat_rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 48, 10, Color.WHITE)
		draw_rect(Rect2(panel.position.x + 66, y - 8, 128, 7), Color("303547"))
		draw_rect(Rect2(panel.position.x + 66, y - 8, 1.28 * value, 7), Color("68c7bc"))
		draw_string(ui_font, Vector2(panel.position.x + 198, y), "%d" % roundi(value), HORIZONTAL_ALIGNMENT_LEFT, 34, 10, Color.WHITE)
	draw_line(panel.position + Vector2(10, 116), panel.position + Vector2(panel.size.x - 10, 116), Color("8b7cab", 0.8), 1.0)
	for i in range(items.size()):
		var row_y := panel.position.y + 124.0 + float(i) * 32.0
		var item: Dictionary = items[i]
		draw_string(ui_font, Vector2(panel.position.x + 12, row_y + 11), "%s x%d" % [item["name"], int(item["quantity"])], HORIZONTAL_ALIGNMENT_LEFT, 165, 11, Color.WHITE)
		draw_string(ui_font, Vector2(panel.position.x + 12, row_y + 25), str(item["effect"]), HORIZONTAL_ALIGNMENT_LEFT, 176, 9, Color("c9d5e6"))
		var use_rect := _inventory_use_rect(panel, i)
		draw_rect(use_rect, Color("557d69") if int(item["quantity"]) > 0 else Color("454a55"))
		draw_string(ui_font, use_rect.position + Vector2(8, 15), "使用", HORIZONTAL_ALIGNMENT_LEFT, 38, 10, Color.WHITE)
	if not inventory_feedback.is_empty():
		draw_string(ui_font, panel.position + Vector2(12, panel.size.y - 5), inventory_feedback, HORIZONTAL_ALIGNMENT_LEFT, 225, 10, Color("fff0c8"))

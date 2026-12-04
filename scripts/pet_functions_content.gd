extends Control
class_name PetFunctionsContent

signal close_requested
var monster: Dictionary = {}
var active_tab := 0
var tab_names := ["狀態", "訓練", "技能", "裝備", "探索"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()

func set_monster(value: Dictionary) -> void:
	monster = value
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(size.x - 42.0, 6.0, 32.0, 34.0).has_point(event.position):
			close_requested.emit()
			accept_event()
			return
		if event.position.y >= 54.0 and event.position.y <= 94.0:
			active_tab = clampi(int(event.position.x / 100.0), 0, tab_names.size() - 1)
			queue_redraw()
			accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("181d2b"))
	draw_string(ThemeDB.fallback_font, Vector2(20, 30), "PROJECT MONSTER", HORIZONTAL_ALIGNMENT_LEFT, 260, 14, Color("fff0c8"))
	draw_rect(Rect2(size.x - 42.0, 6.0, 32.0, 34.0), Color("8c5665"))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 33.0, 30.0), "×", HORIZONTAL_ALIGNMENT_LEFT, 22, 20, Color.WHITE)
	for i in range(tab_names.size()):
		var tab_rect := Rect2(10 + i * 100, 54, 96, 38)
		draw_rect(tab_rect, Color("7963a3") if i == active_tab else Color("303547"))
		draw_string(ThemeDB.fallback_font, Vector2(35 + i * 100, 79), tab_names[i], HORIZONTAL_ALIGNMENT_LEFT, 70, 14, Color.WHITE)
	if active_tab == 0:
		_draw_status()
	else:
		draw_string(ThemeDB.fallback_font, Vector2(32, 144), "%s功能會依開發計劃逐步加入" % tab_names[active_tab], HORIZONTAL_ALIGNMENT_LEFT, 450, 17, Color("e9e3f2"))

func _draw_status() -> void:
	var condition: Dictionary = monster.get("condition", {})
	draw_string(ThemeDB.fallback_font, Vector2(28, 126), "%s  Lv.%d" % [monster.get("name", "星紋靈犬"), int(monster.get("level", 1))], HORIZONTAL_ALIGNMENT_LEFT, 420, 18, Color("fff0c8"))
	var rows := [["飢餓", "hunger"], ["心情", "mood"], ["精力", "energy"], ["親密度", "affinity"], ["健康", "health"]]
	for i in range(rows.size()):
		var y := 164 + i * 34
		var value := int(condition.get(rows[i][1], 0))
		draw_string(ThemeDB.fallback_font, Vector2(32, y), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 90, 14, Color("f4efff"))
		draw_rect(Rect2(130, y - 13, 280, 16), Color("303547"))
		draw_rect(Rect2(130, y - 13, 2.8 * value, 16), Color("68c7bc") if value > 30 else Color("e78b92"))
		draw_string(ThemeDB.fallback_font, Vector2(425, y), "%d / 100" % value, HORIZONTAL_ALIGNMENT_LEFT, 75, 13, Color("f4efff"))

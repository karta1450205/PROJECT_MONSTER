extends Node2D

const PetScript = preload("res://scripts/pet_controller.gd")
const QueueScript = preload("res://scripts/encounter_queue.gd")
const SaveScript = preload("res://scripts/save_manager.gd")

const VIEW_W := 800.0
const GROUND_Y := 211.0
const COMMON_INTERVAL := 8.0
const RARE_INTERVAL := 42.0
const PANEL_BG := Color(0.12, 0.13, 0.19, 0.94)
const PANEL_EDGE := Color(0.82, 0.79, 0.96, 0.9)

var pet: PetController
var encounter_queue: EncounterQueue
var exp_points := 0
var level := 1
var items: Dictionary = {}
var common_timer := 2.0
var rare_timer := RARE_INTERVAL
var enemy: Dictionary = {}
var enemy_hp := 0
var enemy_timer := 0.0
var toast := "正在陪伴你，慢慢探索中……"
var toast_timer := 4.0
var queue_open := false
var battle_active := false
var battle_panel_open := false
var battle_enemy: Dictionary = {}
var battle_enemy_hp := 0
var battle_log := ""
var save_timer := 0.0
var interaction_count := 0

func _ready() -> void:
	encounter_queue = QueueScript.new()
	pet = PetScript.new()
	pet.position = Vector2(130, GROUND_Y)
	pet.world_left = 65.0
	pet.world_right = 735.0
	add_child(pet)
	var saved := SaveScript.load_game()
	if not saved.is_empty():
		exp_points = int(saved.get("exp", 0))
		level = int(saved.get("level", 1))
		items = saved.get("items", {})
		encounter_queue.restore(saved.get("encounters", []))
		battle_enemy = saved.get("active_encounter", {})
		if not battle_enemy.is_empty():
			battle_active = true
			battle_panel_open = false
			battle_enemy_hp = int(saved.get("active_encounter_hp", battle_enemy.get("hp", 1)))
	_update_level()
	queue_redraw()

func _process(delta: float) -> void:
	toast_timer = maxf(0.0, toast_timer - delta)
	common_timer -= delta
	rare_timer -= delta
	save_timer += delta
	if common_timer <= 0.0:
		common_timer = COMMON_INTERVAL + randf_range(-1.5, 2.0)
		_spawn_common_enemy()
	if rare_timer <= 0.0:
		rare_timer = RARE_INTERVAL + randf_range(0.0, 18.0)
		_spawn_rare_encounter()
	if not enemy.is_empty():
		enemy_timer -= delta
		if enemy_timer <= 0.0:
			_auto_attack_common()
	if save_timer >= 20.0:
		save_timer = 0.0
		_save()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if battle_active and battle_panel_open:
				battle_panel_open = false
				toast = "遭遇已暫時收起；點右上角可繼續。"
				toast_timer = 3.0
			elif queue_open:
				queue_open = false
			queue_redraw()
		elif event.keycode == KEY_SPACE and battle_active and battle_panel_open:
			_battle_attack()
		elif event.keycode == KEY_ENTER and battle_active and battle_panel_open and battle_enemy_hp <= 0:
			battle_active = false
			battle_enemy.clear()
			toast = "稀有遭遇完成！寵物繼續探索。"
			toast_timer = 3.0
			_save()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click(event.position)

func _handle_click(pos: Vector2) -> void:
	# Compact controls stay out of the pet's way. Queue is hidden until requested.
	if Rect2(716, 12, 72, 30).has_point(pos):
		if battle_active:
			battle_panel_open = not battle_panel_open
			queue_open = false
		else:
			queue_open = not queue_open
		queue_redraw()
		return
	if battle_active and battle_panel_open:
		if Rect2(515, 178, 105, 34).has_point(pos) and battle_enemy_hp > 0:
			_battle_attack()
		elif Rect2(635, 178, 105, 34).has_point(pos) and battle_enemy_hp <= 0:
			battle_active = false
			battle_panel_open = false
			battle_enemy.clear()
			battle_enemy_hp = 0
			toast = "遭遇完成，探索繼續。"
			toast_timer = 3.0
			_save()
		return
	if queue_open:
		for i in range(encounter_queue.size()):
			var row := Rect2(530, 68 + i * 34, 244, 29)
			if row.has_point(pos):
				_begin_battle(i)
				return
		if not Rect2(515, 38, 280, 206).has_point(pos):
			queue_open = false
		return
	if pet and Rect2(pet.position.x - 36, GROUND_Y - 65, 72, 70).has_point(pos):
		interaction_count += 1
		pet.pat()
		toast = "摸摸！牠開心地蹭了蹭你的手。"
		toast_timer = 2.6
	queue_redraw()

func _spawn_common_enemy() -> void:
	if not enemy.is_empty():
		return
	enemy = MonsterData.random_common()
	enemy_hp = int(enemy.hp)
	enemy_timer = 0.9

func _auto_attack_common() -> void:
	if enemy.is_empty():
		return
	pet.attack()
	var damage := randi_range(5, 8) + level - 1
	enemy_hp -= damage
	enemy_timer = 1.0
	if enemy_hp <= 0:
		var defeated := enemy.duplicate(true)
		enemy.clear()
		exp_points += int(defeated.exp)
		items[defeated.drop] = int(items.get(defeated.drop, 0)) + 1
		toast = "%s 已經被打敗！EXP +%d · %s +1" % [defeated.name, defeated.exp, defeated.drop]
		toast_timer = 3.2
		_update_level()
	else:
		toast = "寵物正在和 %s 互動……" % enemy.name
		toast_timer = 1.2
	pet.finish_attack()

func _spawn_rare_encounter() -> void:
	var rare := MonsterData.random_rare()
	if encounter_queue.enqueue(rare):
		toast = "發現稀有訪客：%s（已放入待處理清單）" % rare.name
	else:
		toast = "有稀有訪客經過，但清單已滿；日常探索照常進行。"
	toast_timer = 4.0
	# Intentionally do not open a panel or start a battle here.

func _begin_battle(queue_index: int = 0) -> void:
	if battle_active or queue_index < 0 or queue_index >= encounter_queue.size():
		return
	var pending := encounter_queue.to_array()
	battle_enemy = pending[queue_index].duplicate(true)
	pending.remove_at(queue_index)
	encounter_queue.restore(pending)
	battle_enemy_hp = int(battle_enemy.get("hp", 1))
	battle_active = true
	battle_panel_open = true
	queue_open = false
	battle_log = "選擇了 %s。準備好時開始挑戰。" % battle_enemy.get("name", "稀有訪客")
	_save()
	queue_redraw()

func _battle_attack() -> void:
	if not battle_active or battle_enemy_hp <= 0:
		return
	var damage := randi_range(7, 11) + level - 1
	battle_enemy_hp = maxi(0, battle_enemy_hp - damage)
	if battle_enemy_hp <= 0:
		exp_points += int(battle_enemy.get("exp", 0))
		var drop: String = str(battle_enemy.get("drop", "素材"))
		items[drop] = int(items.get(drop, 0)) + 1
		battle_log = "成功擊退 %s！EXP +%d，%s +1" % [battle_enemy.name, battle_enemy.exp, drop]
		_update_level()
	else:
		battle_log = "造成 %d 點傷害，對方還有 %d HP。" % [damage, battle_enemy_hp]
	queue_redraw()

func _update_level() -> void:
	var new_level := 1 + int(exp_points / 50)
	if new_level > level:
		level = new_level
		toast = "成長了！目前 Lv.%d" % level
		toast_timer = 3.0

func _save() -> void:
	SaveScript.save_game({"exp": exp_points, "level": level, "items": items, "encounters": encounter_queue.to_array(), "active_encounter": battle_enemy if battle_active else {}, "active_encounter_hp": battle_enemy_hp if battle_active else 0})

func _draw() -> void:
	_draw_environment()
	_draw_common_enemy()
	_draw_minimal_controls()
	_draw_toast()
	if queue_open:
		_draw_queue_panel()
	if battle_active and battle_panel_open:
		_draw_battle_panel()

func _draw_environment() -> void:
	# Transparent desktop overlay: only a small floating island and soft accents.
	draw_circle(Vector2(400, 214), 315, Color(0.55, 0.66, 0.82, 0.035))
	draw_rect(Rect2(18, GROUND_Y + 1, 764, 7), Color(0.24, 0.31, 0.31, 0.13))
	draw_rect(Rect2(35, GROUND_Y - 3, 730, 6), Color(0.56, 0.73, 0.49, 0.92))
	draw_rect(Rect2(52, GROUND_Y + 3, 695, 4), Color(0.40, 0.53, 0.43, 0.75))
	for i in range(13):
		var x := 48.0 + i * 58.0
		draw_line(Vector2(x, GROUND_Y - 3), Vector2(x - 3, GROUND_Y - 11 - (i % 3) * 2), Color(0.76, 0.86, 0.62, 0.9), 1.5)
	for flower in [Vector2(90, 202), Vector2(300, 204), Vector2(620, 202), Vector2(730, 204)]:
		draw_circle(flower, 3.0, Color(0.96, 0.78, 0.88, 0.95))
		draw_circle(flower + Vector2(0, -3), 2.0, Color(1.0, 0.91, 0.72, 1.0))

func _draw_common_enemy() -> void:
	if enemy.is_empty():
		return
	var ex := clampf(pet.position.x + 94.0, 90.0, 750.0)
	draw_circle(Vector2(ex, GROUND_Y - 12), 13, Color("79c98c"))
	draw_circle(Vector2(ex - 5, GROUND_Y - 18), 4, Color("a7e6a8"))
	draw_circle(Vector2(ex - 4, GROUND_Y - 12), 1.5, Color("263b3b"))
	draw_circle(Vector2(ex + 4, GROUND_Y - 12), 1.5, Color("263b3b"))
	draw_rect(Rect2(ex - 17, GROUND_Y - 34, 34, 3), Color(0.12, 0.15, 0.16, 0.7))
	draw_rect(Rect2(ex - 16, GROUND_Y - 33, 32.0 * maxf(float(enemy_hp) / float(enemy.hp), 0.0), 1.5), Color("e78b92"))

func _draw_minimal_controls() -> void:
	var label := "遭遇 %d/5" % encounter_queue.size()
	if battle_active:
		label = "繼續遭遇" if not battle_panel_open else "遭遇中"
	draw_rect(Rect2(716, 12, 72, 30), Color(0.15, 0.16, 0.23, 0.76))
	draw_rect(Rect2(716, 12, 72, 30), PANEL_EDGE, false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(723, 31), label, HORIZONTAL_ALIGNMENT_LEFT, 62, 10, Color("fff8ff"))

func _draw_toast() -> void:
	if toast_timer <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var width := minf(610.0, maxf(270.0, toast.length() * 13.0 + 36.0))
	var rect := Rect2((VIEW_W - width) / 2.0, 157, width, 29)
	draw_rect(rect, Color(0.13, 0.15, 0.21, 0.82))
	draw_rect(rect, Color(0.82, 0.78, 0.94, 0.55), false, 1.0)
	draw_string(font, Vector2(rect.position.x + 13, 176), toast, HORIZONTAL_ALIGNMENT_LEFT, width - 24, 11, Color("fff9ff"))

func _draw_queue_panel() -> void:
	var rect := Rect2(515, 38, 280, 206)
	_draw_panel(rect)
	draw_string(ThemeDB.fallback_font, Vector2(532, 61), "稀有訪客 · 待你決定", HORIZONTAL_ALIGNMENT_LEFT, 240, 14, Color("fff3c8"))
	if encounter_queue.size() == 0:
		draw_string(ThemeDB.fallback_font, Vector2(535, 112), "目前沒有待處理的遭遇。", HORIZONTAL_ALIGNMENT_LEFT, 230, 12, Color.WHITE)
	for i in range(encounter_queue.size()):
		var item := encounter_queue.to_array()[i]
		var row := Rect2(530, 68 + i * 34, 248, 29)
		draw_rect(row, Color(0.31, 0.30, 0.40, 0.88))
		draw_string(ThemeDB.fallback_font, Vector2(540, 87 + i * 34), "%s  ·  Lv.?" % item.get("name", "訪客"), HORIZONTAL_ALIGNMENT_LEFT, 160, 11, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(710, 87 + i * 34), "查看 ›", HORIZONTAL_ALIGNMENT_LEFT, 55, 11, Color("e9d8ff"))
	draw_string(ThemeDB.fallback_font, Vector2(535, 229), "點選一位訪客才會開始遭遇 · ESC 關閉", HORIZONTAL_ALIGNMENT_LEFT, 250, 9, Color("d9d4e4"))

func _draw_battle_panel() -> void:
	var rect := Rect2(470, 54, 310, 170)
	_draw_panel(rect)
	draw_string(ThemeDB.fallback_font, Vector2(490, 81), "稀有遭遇", HORIZONTAL_ALIGNMENT_LEFT, 250, 16, Color("fff0bf"))
	draw_string(ThemeDB.fallback_font, Vector2(490, 109), str(battle_enemy.get("name", "訪客")), HORIZONTAL_ALIGNMENT_LEFT, 250, 14, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(490, 130), "HP  %d / %d" % [battle_enemy_hp, int(battle_enemy.get("hp", 1))], HORIZONTAL_ALIGNMENT_LEFT, 250, 11, Color("f3c5ce"))
	draw_string(ThemeDB.fallback_font, Vector2(490, 151), battle_log, HORIZONTAL_ALIGNMENT_LEFT, 270, 10, Color("e8e1ee"))
	if battle_enemy_hp > 0:
		draw_rect(Rect2(515, 178, 105, 34), Color("8c6bb5"))
		draw_string(ThemeDB.fallback_font, Vector2(543, 200), "攻擊", HORIZONTAL_ALIGNMENT_LEFT, 60, 13, Color.WHITE)
	else:
		draw_rect(Rect2(635, 178, 105, 34), Color("557d69"))
		draw_string(ThemeDB.fallback_font, Vector2(663, 200), "完成", HORIZONTAL_ALIGNMENT_LEFT, 60, 13, Color.WHITE)

func _draw_panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL_BG)
	draw_rect(rect, PANEL_EDGE, false, 1.2)

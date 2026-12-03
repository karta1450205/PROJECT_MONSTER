extends Node2D
class_name PetController

@export var move_speed: float = 46.0
var facing: int = 1
var is_attacking := false
var animation_time := 0.0
var world_left := 65.0
var world_right := 735.0
var attack_flash := 0.0
var happy_time := 0.0

func _process(delta: float) -> void:
	animation_time += delta
	happy_time = maxf(0.0, happy_time - delta)
	if is_attacking:
		attack_flash -= delta
		if attack_flash <= 0.0:
			is_attacking = false
	else:
		position.x += facing * move_speed * delta
	if position.x >= world_right:
		position.x = world_right
		facing = -1
	elif position.x <= world_left:
		position.x = world_left
		facing = 1
	queue_redraw()

func attack() -> void:
	is_attacking = true
	attack_flash = 0.32
	queue_redraw()

func finish_attack() -> void:
	is_attacking = false

func pat() -> void:
	happy_time = 1.8
	queue_redraw()

func _draw() -> void:
	var bob := sin(animation_time * 7.0) * 2.0
	var flip := -1.0 if facing < 0 else 1.0
	# Temporary placeholder only. Replace with the three supplied pet designs later.
	draw_circle(Vector2(-20 * flip - 5, -17 + bob), 9, Color("aaa8c8"))
	draw_rect(Rect2(Vector2(-18, -27 + bob), Vector2(36, 25)), Color("c7c9dc"))
	draw_rect(Rect2(Vector2(-15, -43 + bob), Vector2(30, 26)), Color("e8e8f2"))
	draw_rect(Rect2(Vector2(-15, -52 + bob), Vector2(9, 15)), Color("e8e8f2"))
	draw_rect(Rect2(Vector2(6, -52 + bob), Vector2(9, 15)), Color("e8e8f2"))
	draw_rect(Rect2(Vector2(-12, -49 + bob), Vector2(5, 9)), Color("eaa9c5"))
	draw_rect(Rect2(Vector2(8, -49 + bob), Vector2(5, 9)), Color("eaa9c5"))
	var eye_left := -7.0 * flip
	var eye_right := 7.0 * flip
	draw_circle(Vector2(eye_left, -34 + bob), 2.5, Color("26364c"))
	draw_circle(Vector2(eye_right, -34 + bob), 2.5, Color("26364c"))
	draw_rect(Rect2(Vector2(-2, -25 + bob), Vector2(5, 3)), Color("d58e9d"))
	draw_rect(Rect2(Vector2(-13, -21 + bob), Vector2(26, 5)), Color("9476bd"))
	draw_rect(Rect2(Vector2(8 * flip, -18 + bob), Vector2(8, 10)), Color("8061aa"))
	draw_rect(Rect2(Vector2(-14, -4 + bob), Vector2(10, 7)), Color("f2eaf2"))
	draw_rect(Rect2(Vector2(5, -4 + bob), Vector2(10, 7)), Color("f2eaf2"))
	if is_attacking:
		draw_line(Vector2(20 * flip, -29 + bob), Vector2(37 * flip, -42 + bob), Color("fff0a6"), 4.0)
		draw_line(Vector2(25 * flip, -18 + bob), Vector2(43 * flip, -18 + bob), Color("fff0a6"), 3.0)
	if happy_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-5, -61 + bob - sin(animation_time * 12.0) * 3.0), "♥", HORIZONTAL_ALIGNMENT_LEFT, 20, 14, Color("f4a8c9"))

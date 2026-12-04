extends Node2D
class_name PetController

@export var move_speed: float = 46.0
var animation_time := 0.0
var happy_time := 0.0
var display_scale := 1.25
var pet_texture: Texture2D = preload("res://assets/monsters/MON-001/pet.png")

func _process(delta: float) -> void:
	animation_time += delta
	happy_time = maxf(0.0, happy_time - delta)
	queue_redraw()

func pat() -> void:
	happy_time = 1.8
	queue_redraw()

func _draw() -> void:
	if pet_texture == null:
		return
	var bob := sin(animation_time * 7.0) * 2.0
	var size := pet_texture.get_size() * display_scale
	draw_texture_rect(pet_texture, Rect2(Vector2(-size.x * 0.5, -size.y * 0.5) + Vector2(0, bob * display_scale), size), false)
	if happy_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-5, -61 + bob - sin(animation_time * 12.0) * 3.0), "♥", HORIZONTAL_ALIGNMENT_LEFT, 20, 14, Color("f4a8c9"))


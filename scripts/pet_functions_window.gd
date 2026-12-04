extends Window
class_name PetFunctionsWindow

const ContentScript = preload("res://scripts/pet_functions_content.gd")
var content: Control

func _ready() -> void:
	title = "PROJECT MONSTER"
	size = Vector2i(520, 360)
	borderless = false
	always_on_top = true
	content = ContentScript.new() as Control
	add_child(content)
	content.close_requested.connect(_close_window)
	close_requested.connect(_close_window)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_window()

func set_monster(value: Dictionary) -> void:
	content.set_monster(value)

func _close_window() -> void:
	hide()

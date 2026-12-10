extends Node2D
## Replaces the system cursor with a pixel crosshair.

const COLOR := Color(1, 1, 1)
const OUTLINE := Color(0, 0, 0, 0.8)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(_delta: float) -> void:
	position = get_viewport().get_mouse_position().floor()


func _draw() -> void:
	for pass_color in [OUTLINE, COLOR]:
		var w := 3.0 if pass_color == OUTLINE else 1.0
		var o := -1.0 if pass_color == OUTLINE else 0.0
		draw_rect(Rect2(-6 + o, o, 4 - 2 * o, w), pass_color)
		draw_rect(Rect2(2 + o, o, 4 - 2 * o, w), pass_color)
		draw_rect(Rect2(o, -6 + o, w, 4 - 2 * o), pass_color)
		draw_rect(Rect2(o, 2 + o, w, 4 - 2 * o), pass_color)

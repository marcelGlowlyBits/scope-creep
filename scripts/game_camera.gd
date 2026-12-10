extends Camera2D
## Follows the local player and leans toward the mouse, so you see further where you aim.
## The local player calls `follow()` (via the "game_camera" group) once it spawns.

@export var look_ahead := 0.3
@export var max_look_ahead := 70.0
@export var follow_speed := 10.0
## Centre on the character's body instead of its feet.
@export var target_offset := Vector2(0, -8)

var _target: Node2D


func _enter_tree() -> void:
	add_to_group("game_camera")


func follow(target: Node2D) -> void:
	_target = target
	global_position = target.global_position + target_offset


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var viewport := get_viewport()
	var from_center := viewport.get_mouse_position() - viewport.get_visible_rect().size / 2.0
	var desired := _target.global_position + target_offset + (from_center * look_ahead).limit_length(max_look_ahead)
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))

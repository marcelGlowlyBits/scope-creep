extends Camera2D
## Follows the local player and leans toward the mouse, so you see further where you aim.
## The local player calls `follow()` (via the "game_camera" group) once it spawns.
## After the local player dies, `spectate()` makes it follow a living teammate instead.
## `shake()` adds a short screen shake, e.g. when the local player is hit.

@export var look_ahead := 0.3
@export var max_look_ahead := 70.0
@export var follow_speed := 10.0
## Centre on the character's body instead of its feet.
@export var target_offset := Vector2(0, -8)
## Seconds a shake lasts. Its strength fades to 0 over this time.
@export var shake_duration := 0.2

var _target: Node2D
## True after the local player died: follow any living player in the `players` group.
var _spectating := false
var _shake_strength := 0.0
var _shake_left := 0.0


func _enter_tree() -> void:
	add_to_group("game_camera")


func follow(target: Node2D) -> void:
	_target = target
	_spectating = false
	global_position = target.global_position + target_offset


## Follow a living teammate. Switches to another one when that one dies too.
func spectate() -> void:
	_target = null
	_spectating = true


## Shakes the view by up to `strength` pixels, fading out over `shake_duration`.
func shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength if _shake_left > 0.0 else 0.0, strength)
	_shake_left = shake_duration


func _process(delta: float) -> void:
	_update_shake(delta)
	if _spectating and not _is_following_living_player():
		var players := get_tree().get_nodes_in_group("players")
		_target = players[0] if not players.is_empty() else null
	if not is_instance_valid(_target):
		return
	var viewport := get_viewport()
	var from_center := viewport.get_mouse_position() - viewport.get_visible_rect().size / 2.0
	var desired := _target.global_position + target_offset + (from_center * look_ahead).limit_length(max_look_ahead)
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))


func _is_following_living_player() -> bool:
	return is_instance_valid(_target) and _target.is_in_group("players")


func _update_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		offset = Vector2.ZERO
		return
	_shake_left -= delta
	var strength := _shake_strength * maxf(_shake_left / shake_duration, 0.0)
	offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()

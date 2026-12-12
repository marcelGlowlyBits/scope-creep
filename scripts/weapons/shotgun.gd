class_name Shotgun
extends Weapon
## Semi-auto close-range weapon: 6 pellets spread across a wide cone. Thick barrel.

## Random offset per pellet, as a fraction of the gap between two pellets.
const JITTER := 0.25


func _init() -> void:
	display_name = "Shotgun"
	fire_mode = FireMode.SEMI
	fire_interval = 0.7
	damage = 1
	pellet_count = 6
	spread_degrees = 20.0
	max_range = 90.0
	bullet_speed = 260.0
	barrel_length = 10.0
	barrel_width = 5.0
	color = Color(0.45, 0.3, 0.2)


## Spaces the pellets evenly across ±spread_degrees with a little jitter,
## so they cover the cone instead of clumping.
func get_shot_directions(aim: Vector2) -> Array[Vector2]:
	var base := aim.normalized()
	var directions: Array[Vector2] = []
	if pellet_count <= 1:
		directions.append(base)
		return directions
	var gap := spread_degrees * 2.0 / (pellet_count - 1)
	for i in pellet_count:
		var angle := -spread_degrees + gap * i + randf_range(-JITTER, JITTER) * gap
		angle = clampf(angle, -spread_degrees, spread_degrees)
		directions.append(base.rotated(deg_to_rad(angle)))
	return directions

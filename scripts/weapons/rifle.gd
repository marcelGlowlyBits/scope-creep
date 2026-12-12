class_name Rifle
extends Weapon
## Full-auto long-range weapon: hold to fire. Long barrel.


func _init() -> void:
	display_name = "Rifle"
	fire_mode = FireMode.AUTO
	fire_interval = 0.1
	damage = 1
	pellet_count = 1
	spread_degrees = 4.0
	max_range = 320.0
	bullet_speed = 260.0
	barrel_length = 14.0
	barrel_width = 3.0
	color = Color(0.3, 0.35, 0.25)

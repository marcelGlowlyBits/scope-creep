class_name Handgun
extends Weapon
## Semi-auto sidearm: accurate single shots at medium range. Short barrel.


func _init() -> void:
	display_name = "Handgun"
	fire_mode = FireMode.SEMI
	fire_interval = 0.25
	damage = 2
	pellet_count = 1
	spread_degrees = 2.0
	max_range = 180.0
	bullet_speed = 260.0
	barrel_length = 7.0
	barrel_width = 3.0
	color = Color(0.25, 0.25, 0.3)

class_name Weapon
extends Resource
## Base class for every player weapon: stats, fire pattern and simple visual values.
## A subclass sets its values in `_init()`, so `Handgun.new()` is ready to use.
## A new weapon type is one new file that extends Weapon.

enum FireMode {
	## Fires once per click.
	SEMI,
	## Keeps firing while the button is held.
	AUTO,
}

## Name shown in the inventory HUD.
@export var display_name := "Weapon"
## SEMI fires once per click, AUTO fires while held.
@export var fire_mode := FireMode.SEMI
## Minimum time between shots, in seconds.
@export var fire_interval := 0.25
## Damage per bullet (per pellet for multi-pellet weapons).
@export var damage := 1
## Bullets fired per shot.
@export var pellet_count := 1
## Maximum deviation from the aim direction, in degrees (applied as ±).
@export var spread_degrees := 2.0
## Distance a bullet travels before it disappears, in pixels.
@export var max_range := 180.0
## Bullet speed, in pixels per second.
@export var bullet_speed := 260.0

@export_group("Visual")
## Length of the drawn barrel, in pixels.
@export var barrel_length := 8.0
## Thickness of the drawn barrel, in pixels.
@export var barrel_width := 3.0
## Colour of the drawn gun.
@export var color := Color(0.2, 0.2, 0.25)


## Returns one normalized direction per bullet. By default each pellet is rotated
## by a random angle within ±spread_degrees. Subclasses can override this.
func get_shot_directions(aim: Vector2) -> Array[Vector2]:
	var base := aim.normalized()
	var directions: Array[Vector2] = []
	for i in pellet_count:
		directions.append(base.rotated(deg_to_rad(randf_range(-spread_degrees, spread_degrees))))
	return directions

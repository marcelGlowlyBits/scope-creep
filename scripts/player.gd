extends CharacterBody2D
## Top-down 3/4 player: moves with WASD/arrows, aims at the mouse, shoots with left click.
## The node origin is at the feet; everything visual is drawn above it so Y-sorting works.

const BULLET_SCENE := preload("res://scenes/bullet.tscn")

@export var speed := 90.0
@export var acceleration := 900.0
@export var fire_interval := 0.14
@export var bullet_speed := 260.0
@export var spread_degrees := 4.0

@onready var body: Node2D = $Body
@onready var eyes: Node2D = $Body/Eyes
@onready var gun: Node2D = $Gun
@onready var muzzle: Marker2D = $Gun/Muzzle

var _cooldown := 0.0
var _gun_in_front := true


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = velocity.move_toward(input * speed, acceleration * delta)
	move_and_slide()

	var aim := get_global_mouse_position() - gun.global_position
	_update_aim(aim)

	_cooldown -= delta
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_shoot(aim)
		_cooldown = fire_interval


func _update_aim(aim: Vector2) -> void:
	if aim.length_squared() < 1.0:
		return
	gun.rotation = aim.angle()
	var facing_left := aim.x < 0.0
	gun.scale.y = -1.0 if facing_left else 1.0
	body.scale.x = -1.0 if facing_left else 1.0

	# Aiming away from the camera: the character shows its back and the gun goes behind it.
	var aiming_up := aim.y < -absf(aim.x) * 0.5
	eyes.visible = not aiming_up
	if aiming_up == _gun_in_front:
		_gun_in_front = not aiming_up
		move_child(gun, get_child_count() - 1 if _gun_in_front else body.get_index())


func _shoot(aim: Vector2) -> void:
	var bullet := BULLET_SCENE.instantiate()
	var height := -gun.position.y
	# Bullets travel on the ground plane and draw themselves `height` pixels up,
	# so they collide with wall footprints, not with what the wall looks like.
	bullet.height = height
	bullet.position = muzzle.global_position + Vector2(0.0, height)
	var direction := aim.normalized().rotated(deg_to_rad(randf_range(-spread_degrees, spread_degrees)))
	bullet.velocity = direction * bullet_speed
	get_parent().add_child(bullet)

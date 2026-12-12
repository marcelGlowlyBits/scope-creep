extends CharacterBody2D
## Top-down 3/4 player: moves with WASD/arrows, aims at the mouse, shoots with left click.
## The node origin is at the feet; everything visual is drawn above it so Y-sorting works.
##
## Multiplayer: the node is named after the peer id that controls it. That peer is the
## multiplayer authority: it reads input and moves the player. The MultiplayerSynchronizer
## sends `position` and `aim` to the other peers, which only display this player.

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const COLORS: Array[Color] = [Color(0.3, 0.55, 0.95), Color(0.95, 0.55, 0.25), Color(0.4, 0.85, 0.45), Color(0.85, 0.4, 0.8)]

@export var speed := 90.0
@export var acceleration := 900.0
@export var fire_interval := 0.14
@export var bullet_speed := 260.0
@export var spread_degrees := 4.0
## Temporary bullet reach in px, until the weapon holder takes over shooting.
@export var bullet_range := 260.0

@export_group("Dash")
## Speed during the dash, in pixels per second.
@export var dash_speed := 280.0
## How long the dash lasts, in seconds. Distance is roughly dash_speed * dash_duration.
@export var dash_duration := 0.16
## Time after a dash ends before the next one is allowed, in seconds.
@export var dash_cooldown := 0.35

## Aim vector from the gun pivot to the crosshair. Synced, so others see where you aim.
var aim := Vector2.RIGHT
## Index in COLORS; comes with the spawn data from main.gd.
var color_index := 0
## True while dashing. Synced so other peers see the dash, and meant for later:
## damage code can skip hits while this is true.
var is_dashing := false

@onready var body: Node2D = $Body
@onready var eyes: Node2D = $Body/Eyes
@onready var gun: Node2D = $Gun
@onready var muzzle: Marker2D = $Gun/Muzzle

var _cooldown := 0.0
var _dash_time_left := 0.0
var _dash_cooldown_left := 0.0
var _dash_direction := Vector2.ZERO
var _gun_in_front := true


func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())
	add_to_group("players")


func _ready() -> void:
	_apply_color()
	if is_multiplayer_authority():
		get_tree().call_group("game_camera", "follow", self)


func _apply_color() -> void:
	var color := COLORS[color_index % COLORS.size()]
	$Body/Fill.color = color
	$Body/Highlight.color = color.lightened(0.35)


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_control(delta)
	_update_aim()
	_update_dash_visual()


func _control(delta: float) -> void:
	var mouse_aim := get_global_mouse_position() - gun.global_position
	if mouse_aim.length_squared() >= 1.0:
		aim = mouse_aim

	_dash_cooldown_left -= delta
	if Input.is_action_just_pressed("dash") and not is_dashing and _dash_cooldown_left <= 0.0:
		_start_dash()

	if is_dashing:
		_dash_time_left -= delta
		velocity = _dash_direction * dash_speed
		if _dash_time_left <= 0.0:
			is_dashing = false
			_dash_cooldown_left = dash_cooldown
			# Carry a bit of momentum out of the dash instead of stopping dead.
			velocity = _dash_direction * speed
	else:
		var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = velocity.move_toward(input * speed, acceleration * delta)
	move_and_slide()

	_cooldown -= delta
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0 and not is_dashing:
		_cooldown = fire_interval
		var direction := aim.normalized().rotated(deg_to_rad(randf_range(-spread_degrees, spread_degrees)))
		var height := -gun.position.y
		# Bullets travel on the ground plane and draw themselves `height` pixels up,
		# so they collide with wall footprints, not with what the wall looks like.
		_spawn_bullet.rpc(muzzle.global_position + Vector2(0.0, height), direction * bullet_speed, height)


## Dash toward the cursor. The direction is fixed for the whole dash.
func _start_dash() -> void:
	is_dashing = true
	_dash_time_left = dash_duration
	_dash_direction = aim.normalized()


## Squash and fade the body while dashing, on every peer.
func _update_dash_visual() -> void:
	body.modulate.a = 0.6 if is_dashing else 1.0
	body.scale.y = 0.8 if is_dashing else 1.0


func _update_aim() -> void:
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


## Runs on every peer, so each one simulates the same bullet locally.
@rpc("authority", "call_local", "reliable")
func _spawn_bullet(ground_position: Vector2, bullet_velocity: Vector2, height: float) -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.position = ground_position
	bullet.velocity = bullet_velocity
	bullet.height = height
	bullet.max_range = bullet_range
	get_parent().add_child(bullet)

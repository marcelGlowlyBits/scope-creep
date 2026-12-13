class_name Player
extends CharacterBody2D
## Top-down 3/4 player: moves with WASD/arrows and aims at the mouse.
## Weapons, switching and shooting live in the WeaponHolder child (`weapon_holder`).
## The node origin is at the feet; everything visual is drawn above it so Y-sorting works.
##
## Multiplayer: the node is named after the peer id that controls it. That peer is the
## multiplayer authority: it reads input and moves the player. The MultiplayerSynchronizer
## sends `position`, `aim`, `is_dashing` and the active weapon slot to the other peers,
## which only display this player.
##
## Health: the `Health` child keeps it; the host owns it (see Health). Anything that hurts
## the player calls `take_damage`. While dashing, the player takes no damage. On a hit the
## body flashes red on every peer, the local player's camera shakes, and the body blinks
## while the player is invulnerable. When health reaches 0 the player is hidden and
## disabled on every peer and `died` fires; main.gd removes the node on the host.

## Emitted on every peer when the player's health reaches 0.
signal died

const COLORS: Array[Color] = [Color(0.3, 0.55, 0.95), Color(0.95, 0.55, 0.25), Color(0.4, 0.85, 0.45), Color(0.85, 0.4, 0.8)]

@export var speed := 90.0
@export var acceleration := 900.0

@export_group("Hit feedback")
## Camera shake strength for the local player on a hit, in pixels.
@export var hit_shake := 3.0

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
@onready var barrel: Polygon2D = $Gun/Barrel
@onready var muzzle: Marker2D = $Gun/Muzzle
## Inventory and firing. The HUD reads weapons and the active slot from here.
@onready var weapon_holder: WeaponHolder = $WeaponHolder
@onready var health: Health = $Health
@onready var health_bar: HealthBar = $HealthBar

var _dash_time_left := 0.0
var _dash_cooldown_left := 0.0
var _dash_direction := Vector2.ZERO
var _gun_in_front := true
var _flash_time := 0.0


func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())
	add_to_group("players")


func _ready() -> void:
	_apply_color()
	show_weapon(weapon_holder.get_active_weapon())
	weapon_holder.active_slot_changed.connect(
		func(_index: int) -> void: show_weapon(weapon_holder.get_active_weapon()))
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if is_multiplayer_authority():
		get_tree().call_group("game_camera", "follow", self)


func _apply_color() -> void:
	var color := COLORS[color_index % COLORS.size()]
	$Body/Fill.color = color
	$Body/Highlight.color = color.lightened(0.35)


## Redraws the barrel from the weapon's visual values and moves the muzzle to its tip.
func show_weapon(weapon: Weapon) -> void:
	if weapon == null:
		return
	var start := 3.0
	var tip := start + weapon.barrel_length
	var half := weapon.barrel_width * 0.5
	barrel.polygon = PackedVector2Array([
		Vector2(start, -half), Vector2(tip, -half), Vector2(tip, half), Vector2(start, half),
	])
	barrel.color = weapon.color
	muzzle.position = Vector2(tip, 0.0)


## Height of the gun above the feet, in pixels. Bullets are drawn this far up.
func get_gun_height() -> float:
	return -gun.position.y


## Muzzle position projected onto the ground plane, where bullets travel.
func get_muzzle_ground_position() -> Vector2:
	return muzzle.global_position + Vector2(0.0, get_gun_height())


## Host only. Called by anything that damages this player, such as enemy bullets and
## enemy contact. Ignored while dashing.
func take_damage(amount: int) -> void:
	if is_dashing:
		return
	health.take_damage(amount)


## Bullets fly through the player while this is true. See bullet.gd.
func dodges_bullets() -> bool:
	return is_dashing


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_control(delta)
	_update_aim()


func _process(delta: float) -> void:
	_flash_time -= delta
	_update_body_visual()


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


## Dash toward the cursor. The direction is fixed for the whole dash.
func _start_dash() -> void:
	is_dashing = true
	_dash_time_left = dash_duration
	_dash_direction = aim.normalized()


## Runs on every peer: red flash on a hit, blink while invulnerable, squash and fade
## while dashing.
func _update_body_visual() -> void:
	var color := Color(3, 0.7, 0.7) if _flash_time > 0.0 else Color.WHITE
	if is_dashing:
		color.a = 0.6
	elif _flash_time <= 0.0 and health.is_invulnerable() and Time.get_ticks_msec() / 60 % 2 == 0:
		color.a = 0.3
	body.modulate = color
	body.scale.y = 0.8 if is_dashing else 1.0


## Runs on every peer.
func _on_damaged(_amount: int) -> void:
	_flash_time = 0.1
	health_bar.show_health(health.current, health.max_health)
	if is_multiplayer_authority():
		get_tree().call_group("game_camera", "shake", hit_shake)


## Runs on every peer: takes the player out of the game right away. Enemies stop
## targeting it because it leaves the `players` group. main.gd frees it on the host.
func _on_died() -> void:
	remove_from_group("players")
	hide()
	set_deferred("collision_layer", 0)
	process_mode = Node.PROCESS_MODE_DISABLED
	died.emit()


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

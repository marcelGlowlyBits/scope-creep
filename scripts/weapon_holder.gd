class_name WeaponHolder
extends Node
## Child of the player. Owns the 3-slot inventory, the active slot, weapon input,
## per-weapon cooldowns and firing. The player draws the gun of the active weapon
## (it listens to `active_slot_changed`).
##
## Multiplayer: the holder has the same authority as its player. Only the authority
## reads input and fires. Every peer builds the same loadout locally, so only
## `active_slot` is synced (by the player's MultiplayerSynchronizer).
##
## HUD API: read `weapons` and `active_slot`, or call `get_weapon()` /
## `get_active_weapon()`, and listen to `active_slot_changed`.

## Emitted on every peer when the active slot changes (local switch or sync).
signal active_slot_changed(index: int)

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
## Number of inventory slots. Slot i is selected with the input action "weapon_<i + 1>".
const SLOT_COUNT := 3

## Inventory, one weapon per slot. The same on every peer (deterministic loadout).
## Treat as read-only from outside.
var weapons: Array[Weapon] = [Handgun.new(), Shotgun.new(), Rifle.new()]
## Index into `weapons` of the weapon in hand. Synced to other peers.
var active_slot := 0:
	set = _set_active_slot

## Seconds until each slot may fire again. Every weapon keeps its own cooldown,
## so switching cannot skip one.
var _cooldowns: Array[float] = []

@onready var _player: Player = get_parent()


func _ready() -> void:
	_cooldowns.resize(weapons.size())
	_cooldowns.fill(0.0)


## Returns the weapon in `slot`, or null if the slot is empty or out of range.
func get_weapon(slot: int) -> Weapon:
	if slot < 0 or slot >= weapons.size():
		return null
	return weapons[slot]


## Returns the weapon in hand.
func get_active_weapon() -> Weapon:
	return get_weapon(active_slot)


func _set_active_slot(value: int) -> void:
	value = clampi(value, 0, weapons.size() - 1)
	if value == active_slot:
		return
	active_slot = value
	active_slot_changed.emit(active_slot)


func _physics_process(delta: float) -> void:
	for i in _cooldowns.size():
		_cooldowns[i] -= delta
	if not is_multiplayer_authority():
		return

	for i in SLOT_COUNT:
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			active_slot = i

	var weapon := get_active_weapon()
	if weapon == null or _player.is_dashing or _cooldowns[active_slot] > 0.0:
		return
	var wants_fire := false
	match weapon.fire_mode:
		Weapon.FireMode.SEMI:
			# Only a fresh press: holding the button through a switch does not fire.
			wants_fire = Input.is_action_just_pressed("shoot")
		Weapon.FireMode.AUTO:
			wants_fire = Input.is_action_pressed("shoot")
	if wants_fire:
		_fire(weapon)


func _fire(weapon: Weapon) -> void:
	_cooldowns[active_slot] = weapon.fire_interval
	var directions := PackedVector2Array(weapon.get_shot_directions(_player.aim))
	var height := _player.get_gun_height()
	# Bullets travel on the ground plane and draw themselves `height` pixels up,
	# so they collide with wall footprints, not with what the wall looks like.
	_spawn_bullets.rpc(_player.get_muzzle_ground_position(), directions, height, active_slot)


## Runs on every peer, so each one simulates the same bullets locally.
## All pellets of one shot come in a single call; stats come from the local copy of `slot`.
@rpc("authority", "call_local", "reliable")
func _spawn_bullets(ground_position: Vector2, directions: PackedVector2Array, height: float, slot: int) -> void:
	var weapon := get_weapon(slot)
	if weapon == null:
		return
	for direction in directions:
		var bullet := BULLET_SCENE.instantiate()
		bullet.position = ground_position
		bullet.velocity = direction * weapon.bullet_speed
		bullet.height = height
		bullet.damage = weapon.damage
		bullet.max_range = weapon.max_range
		_player.get_parent().add_child(bullet)


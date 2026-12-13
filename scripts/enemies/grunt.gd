class_name Grunt
extends Enemy
## Basic enemy: walks toward the nearest player and shoots at it when it has a clear line.
## The node origin is at the feet, like the player, so Y-sorting works.
##
## Multiplayer: the host runs the AI. The MultiplayerSynchronizer sends `position` and
## `aim` to clients. Health and dying are in the Enemy base class.

const BULLET_SCENE := preload("res://scenes/enemy_bullet.tscn")

@export var speed := 45.0
@export var acceleration := 400.0
## Only chases players that are at most this many tiles away by path.
@export var aggro_range := 22
## Stops walking when a player is this close (in pixels) and in sight, and just shoots.
@export var stop_distance := 70.0

@export_group("Shooting")
## Only shoots at players closer than this, in pixels.
@export var shoot_range := 160.0
@export var fire_interval := 1.1
@export var bullet_speed := 130.0
## Damage each bullet does to a player.
@export var bullet_damage := 1
@export var spread_degrees := 6.0
## Distance an enemy bullet travels before it disappears, in pixels.
@export var bullet_range := 260.0

## Aim vector toward the target. Synced, so clients see where the enemy aims.
var aim := Vector2.RIGHT

@onready var gun: Node2D = $Gun
@onready var muzzle: Marker2D = $Gun/Muzzle
@onready var level: Node = get_parent()

var _cooldown := 0.0


func _ready() -> void:
	super()
	# Don't let a whole group fire on the same frame.
	_cooldown = randf_range(0.3, fire_interval)


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		_think(delta)
	_update_aim()


func _think(delta: float) -> void:
	var target := _nearest_player()
	var distance_steps: int = level.path_distance(global_position)
	var chasing := target != null and distance_steps >= 0 and distance_steps <= aggro_range

	var to_target := Vector2.ZERO
	var in_sight := false
	if chasing:
		to_target = target.global_position - global_position
		in_sight = _has_line_of_sight(target.global_position)
		if to_target.length_squared() >= 1.0:
			aim = to_target

	var desired := Vector2.ZERO
	if chasing and not (in_sight and to_target.length() <= stop_distance):
		var step: Vector2 = level.next_step(global_position)
		# Next to the player's cell the flow field has nothing better: walk straight at it.
		if step == global_position:
			step = target.global_position
		desired = (step - global_position).limit_length(1.0) * speed
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()

	_cooldown -= delta
	if chasing and in_sight and to_target.length() <= shoot_range and _cooldown <= 0.0:
		_cooldown = fire_interval
		var direction := aim.normalized().rotated(deg_to_rad(randf_range(-spread_degrees, spread_degrees)))
		var height := -gun.position.y
		_spawn_bullet.rpc(muzzle.global_position + Vector2(0.0, height), direction * bullet_speed, height)


func _nearest_player() -> Node2D:
	var nearest: Node2D = null
	var best := INF
	for player in get_tree().get_nodes_in_group("players"):
		var d := global_position.distance_squared_to(player.global_position)
		if d < best:
			best = d
			nearest = player
	return nearest


## Ray on the ground plane against walls only, the same plane bullets travel on.
func _has_line_of_sight(point: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -3), point + Vector2(0, -3), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _update_aim() -> void:
	gun.rotation = aim.angle()
	var facing_left := aim.x < 0.0
	gun.scale.y = -1.0 if facing_left else 1.0
	body.scale.x = -1.0 if facing_left else 1.0


## Runs on every peer, so each one simulates the same bullet locally.
@rpc("authority", "call_local", "reliable")
func _spawn_bullet(ground_position: Vector2, bullet_velocity: Vector2, height: float) -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.position = ground_position
	bullet.velocity = bullet_velocity
	bullet.height = height
	bullet.max_range = bullet_range
	bullet.damage = bullet_damage
	get_parent().add_child(bullet)

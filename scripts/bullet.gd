extends Area2D
## Simple projectile. Position is on the ground plane; the visual floats `height` px above it.
## Every peer simulates its own copy. Only the host applies damage, so a hit counts once.
## What a bullet hits is set by the collision mask in its scene (player or enemy bullet).
## Whoever spawns a bullet sets `max_range` before `add_child`. `damage` defaults to 1;
## the weapon holder sets it per weapon, enemies keep the default.
## Keep the scene's `monitorable` at its default (true): with it off, the area does not
## detect StaticBody2D walls, and bullets fly through them.

const IMPACT := preload("res://scripts/bullet_impact.gd")

## Damage applied to the body it hits.
@export var damage := 1
## Distance in px the bullet travels before it frees itself.
@export var max_range := 260.0
@export var core_color := Color("ffd34d")
@export var rim_color := Color("3a2408")

var velocity := Vector2.ZERO
var height := 6.0
## Distance in px covered so far.
var _travelled := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var step := velocity * delta
	var remaining := max_range - _travelled
	if step.length() >= remaining:
		# Stop exactly at the range instead of overshooting by part of a frame.
		position += velocity.normalized() * remaining
		queue_free()
		return
	position += step
	_travelled += step.length()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and multiplayer.is_server():
		body.take_damage(damage)
	if body is StaticBody2D:
		_spawn_impact()
	queue_free()


## Small spark burst for walls and other static obstacles.
func _spawn_impact() -> void:
	var impact := IMPACT.new()
	impact.position = position
	impact.height = height
	impact.color = core_color
	impact.direction = velocity
	# Deferred: this runs inside a physics callback.
	get_parent().add_child.call_deferred(impact)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 2.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(0, -height), 3.0, rim_color)
	draw_circle(Vector2(0, -height), 2.0, core_color)

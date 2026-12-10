extends Area2D
## Simple projectile. Position is on the ground plane; the visual floats `height` px above it.
## Every peer simulates its own copy. Only the host applies damage, so a hit counts once.
## What a bullet hits is set by the collision mask in its scene (player or enemy bullet).

@export var damage := 1
@export var core_color := Color("ffd34d")
@export var rim_color := Color("3a2408")

var velocity := Vector2.ZERO
var height := 6.0
var lifetime := 1.5


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and multiplayer.is_server():
		body.take_damage(damage)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 2.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(0, -height), 3.0, rim_color)
	draw_circle(Vector2(0, -height), 2.0, core_color)

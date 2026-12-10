extends Area2D
## Simple projectile. Position is on the ground plane; the visual floats `height` px above it.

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


func _on_body_entered(_body: Node2D) -> void:
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 2.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(0, -height), 3.0, Color("3a2408"))
	draw_circle(Vector2(0, -height), 2.0, Color("ffd34d"))

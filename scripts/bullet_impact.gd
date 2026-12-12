extends Node2D
## Short spark burst where a bullet hits a wall or other obstacle. Purely visual.
## Every peer spawns its own copy, because every peer simulates its own bullets.
## Like the bullet, the origin is on the ground plane and the burst is drawn `height` px up.

const DURATION := 0.18
const SPARK_COUNT := 5
## How far the sparks fly out, in pixels.
const SPREAD := 6.0

var color := Color("ffd34d")
var height := 6.0
## Direction the bullet was flying; sparks bounce back against it.
var direction := Vector2.RIGHT

var _age := 0.0
var _spark_directions: Array[Vector2] = []


func _ready() -> void:
	var back := -direction.normalized()
	for i in SPARK_COUNT:
		_spark_directions.append(back.rotated(randf_range(-PI * 0.45, PI * 0.45)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / DURATION
	var center := Vector2(0, -height)
	# A flash that shrinks, plus sparks that fly out and fade.
	draw_circle(center, lerpf(3.0, 0.5, t), Color(1, 1, 1, 1.0 - t))
	var spark_color := Color(color, 1.0 - t)
	for spark in _spark_directions:
		var tip := center + spark * SPREAD * t
		draw_line(tip - spark * 1.5, tip, spark_color, 1.0)

extends StaticBody2D
## One wall tile in 3/4 perspective.
## Footprint (collision) is the tile itself: local rect (0, -TILE) .. (TILE, 0).
## Visual: a front face on the footprint and a top face one tile higher.

const TILE := 16
const HEIGHT := 16

const TOP := Color("6d6484")
const TOP_EDGE := Color("948ab0")
const TOP_SIDE := Color("4f4763")
const FRONT := Color("413a55")
const FRONT_LINE := Color("2f293f")
const BASE_SHADOW := Color("1c1826")

var open_north := true
var open_south := true
var open_west := true
var open_east := true


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, TILE)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(TILE / 2.0, -TILE / 2.0)
	add_child(collision)


func _draw() -> void:
	if open_south:
		draw_rect(Rect2(0, -HEIGHT, TILE, HEIGHT), FRONT)
		draw_rect(Rect2(0, -HEIGHT / 2.0, TILE, 1), FRONT_LINE)
		draw_rect(Rect2(TILE / 2.0, -HEIGHT, 1, HEIGHT / 2.0), FRONT_LINE)
		draw_rect(Rect2(0, -2, TILE, 2), BASE_SHADOW)

	var top := Rect2(0, -TILE - HEIGHT, TILE, TILE)
	draw_rect(top, TOP)
	if open_north:
		draw_rect(Rect2(top.position, Vector2(TILE, 1)), TOP_EDGE)
	if open_south:
		draw_rect(Rect2(top.position + Vector2(0, TILE - 1), Vector2(TILE, 1)), TOP_EDGE)
	if open_west:
		draw_rect(Rect2(top.position, Vector2(1, TILE)), TOP_SIDE)
	if open_east:
		draw_rect(Rect2(top.position + Vector2(TILE - 1, 0), Vector2(1, TILE)), TOP_SIDE)

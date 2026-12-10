extends Node2D
## Builds a test level from an ASCII map.
##   #  wall    .  floor    P  player spawn point (floor)    space  nothing
## This node has Y-sort enabled: walls, player and bullets are sorted by their feet,
## which gives the 3/4 top-down overlap (walk behind a pillar and it hides you).

const WallBlock := preload("res://scripts/wall_block.gd")

const TILE := 16

const MAP: Array[String] = [
	"###################     ################",
	"#.................#     #..............#",
	"#.................#     #..............#",
	"#...##......##....#     #...#......#...#",
	"#...##......##....#     #...#......#...#",
	"#.................#     #..............#",
	"#.................#     #......##......#",
	"#.......P.P.......#     #......##......#",
	"#.................#######..............#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#.................#######..............#",
	"#.................#     #..............#",
	"#...##......##....#     #...#......#...#",
	"#...##......##....#     #...#......#...#",
	"#.................#     #..............#",
	"#.................#     #..............#",
	"###################     ################",
]

const FLOOR_A := Color("3a3347")
const FLOOR_B := Color("352f41")
const FLOOR_LINE := Color("2b2636")

var _floor_cells: Array[Vector2i] = []
var _spawn_points: Array[Vector2] = []


func _ready() -> void:
	for y in MAP.size():
		var row := MAP[y]
		for x in row.length():
			var cell := Vector2i(x, y)
			match row[x]:
				"#":
					_add_wall(cell)
				".", "P":
					_floor_cells.append(cell)
					if row[x] == "P":
						_spawn_points.append(Vector2(cell) * TILE + Vector2(TILE / 2.0, TILE * 0.75))
	queue_redraw()


## Spawn position for the n-th player; wraps around when there are more players than points.
func get_spawn_point(index: int) -> Vector2:
	return _spawn_points[index % _spawn_points.size()]


func _is_wall(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= MAP.size():
		return false
	var row := MAP[cell.y]
	return cell.x >= 0 and cell.x < row.length() and row[cell.x] == "#"


func _add_wall(cell: Vector2i) -> void:
	var wall := WallBlock.new()
	# Origin at the bottom-left of the footprint so Y-sort uses the wall's front edge.
	wall.position = Vector2(cell.x * TILE, (cell.y + 1) * TILE)
	wall.open_north = not _is_wall(cell + Vector2i.UP)
	wall.open_south = not _is_wall(cell + Vector2i.DOWN)
	wall.open_west = not _is_wall(cell + Vector2i.LEFT)
	wall.open_east = not _is_wall(cell + Vector2i.RIGHT)
	add_child(wall)


func _draw() -> void:
	for cell in _floor_cells:
		var rect := Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))
		draw_rect(rect, FLOOR_A if (cell.x + cell.y) % 2 == 0 else FLOOR_B)
		draw_rect(Rect2(rect.position, Vector2(TILE, 1)), FLOOR_LINE)
		draw_rect(Rect2(rect.position, Vector2(1, TILE)), FLOOR_LINE)

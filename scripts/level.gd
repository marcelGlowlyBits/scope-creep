extends Node2D
## Builds a test level from an ASCII map.
##   #  wall    .  floor    P  player spawn point (floor)    E  enemy spawn point (floor)
##   space  nothing
## This node has Y-sort enabled: walls, player and bullets are sorted by their feet,
## which gives the 3/4 top-down overlap (walk behind a pillar and it hides you).
##
## On the host the level also keeps a flow field: for every floor cell, the number of
## steps to the nearest player. Enemies walk downhill on it, so they go around walls.

const WallBlock := preload("res://scripts/wall_block.gd")

const TILE := 16

const MAP: Array[String] = [
	"####################    ################################    ####################",
	"#..................#    #..............................#    #..................#",
	"#..................#    #..............................#    #..................#",
	"#...#.........#....#    #..........E.........E.........#    #.....E............#",
	"#..................#    #.....##................##.....######...#..........#...#",
	"#..................######......................................................#",
	"#......................................##......................................#",
	"#...........................E..................................................#",
	"#.......P.P............................................######........##........#",
	"#..................######.....##................##.....#    #........##........#",
	"#..................#    #.................E............#    #............E.....#",
	"#..................#    #..............................#    #..................#",
	"#..................#    #..............................#    #..................#",
	"#...#.........#....#    ##############....##############    #...#..........#...#",
	"#..................#                 #....#                 #.....E............#",
	"#..................#                 #....#                 #..................#",
	"#..................#                 #....#                 #..................#",
	"########...#########        ##########....##########        ########...#########",
	"       #...#                #......................#               #...#        ",
	"       #...#                #......................#               #...#        ",
	"       #...#                #...E..............E...#               #...#        ",
	"########...#############    #......................#    ############...#########",
	"#......................#    #....#............#....#    #......................#",
	"#......................#    #......................#    #......................#",
	"#...........E..........#    #......................#    #...E..................#",
	"#......................#    #......................######....#............#....#",
	"#....##..........##....#    #..........##......................................#",
	"#......................######..........##......................................#",
	"#..............................................................................#",
	"#..................................................######..........##..........#",
	"#...E..............................................#    #...................E..#",
	"#......................######......................#    #......................#",
	"#....##..........##....#    #....#............#....#    #......................#",
	"#......................#    #......................#    #....#............#....#",
	"#..................E...#    #......E.........E.....#    #......................#",
	"#......................#    #......................#    #........E.............#",
	"#......................#    #......................#    #......................#",
	"########################    ########################    ########################",
]

const FLOOR_A := Color("3a3347")
const FLOOR_B := Color("352f41")
const FLOOR_LINE := Color("2b2636")

var _floor_cells: Array[Vector2i] = []
var _spawn_points: Array[Vector2] = []
var _enemy_spawn_points: Array[Vector2] = []
var _floor_set := {}
## Steps from each floor cell to the nearest player. Cells not in it can't reach a player.
var _distance := {}
var _flow_timer := 0.0

const FLOW_INTERVAL := 0.25
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]


func _ready() -> void:
	for y in MAP.size():
		var row := MAP[y]
		for x in row.length():
			var cell := Vector2i(x, y)
			match row[x]:
				"#":
					_add_wall(cell)
				".", "P", "E":
					_floor_cells.append(cell)
					_floor_set[cell] = true
					var spawn := Vector2(cell) * TILE + Vector2(TILE / 2.0, TILE * 0.75)
					if row[x] == "P":
						_spawn_points.append(spawn)
					elif row[x] == "E":
						_enemy_spawn_points.append(spawn)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	_flow_timer -= delta
	if _flow_timer <= 0.0:
		_flow_timer = FLOW_INTERVAL
		_update_flow_field()


## Spawn position for the n-th player; wraps around when there are more players than points.
func get_spawn_point(index: int) -> Vector2:
	return _spawn_points[index % _spawn_points.size()]


func get_enemy_spawn_points() -> Array[Vector2]:
	return _enemy_spawn_points


func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i((world_position / TILE).floor())


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + Vector2(TILE / 2.0, TILE / 2.0)


## Steps from this position to the nearest player, or -1 if no player can be reached.
func path_distance(world_position: Vector2) -> int:
	return _distance.get(world_to_cell(world_position), -1)


## The next point to walk to on the way to the nearest player, or `from` itself if there is none.
func next_step(from: Vector2) -> Vector2:
	var cell := world_to_cell(from)
	var best: int = _distance.get(cell, -1)
	if best < 0:
		return from
	var best_cell := cell
	for offset in NEIGHBORS:
		var next := cell + offset
		if not _can_step(cell, offset):
			continue
		var d: int = _distance.get(next, -1)
		if d >= 0 and d < best:
			best = d
			best_cell = next
	return cell_center(best_cell) if best_cell != cell else from


## Multi-source breadth-first search from every player's cell. Host only.
func _update_flow_field() -> void:
	_distance.clear()
	var queue: Array[Vector2i] = []
	for player in get_tree().get_nodes_in_group("players"):
		var cell := world_to_cell(player.global_position)
		if _floor_set.has(cell) and not _distance.has(cell):
			_distance[cell] = 0
			queue.append(cell)
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		for offset in NEIGHBORS:
			var next := cell + offset
			if _distance.has(next) or not _can_step(cell, offset):
				continue
			_distance[next] = _distance[cell] + 1
			queue.append(next)


## A diagonal step needs both side cells free, so enemies don't cut wall corners.
func _can_step(cell: Vector2i, offset: Vector2i) -> bool:
	if not _floor_set.has(cell + offset):
		return false
	if offset.x != 0 and offset.y != 0:
		return _floor_set.has(cell + Vector2i(offset.x, 0)) and _floor_set.has(cell + Vector2i(0, offset.y))
	return true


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

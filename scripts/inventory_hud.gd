extends Control
## Inventory bar at the bottom left: one box per weapon slot with its key number and
## weapon name. The active slot is highlighted.
##
## Shows only the local player's inventory. It watches `level` for players and binds to
## the one whose name is this peer's id (the player's authority). It unbinds when that
## player is freed. main.gd shows it when the game starts, together with the crosshair.

const SLOT_SIZE := Vector2(58, 14)
const MARGIN := 4.0
const FONT_SIZE := 8
const BG := Color(0, 0, 0, 0.6)
const BG_ACTIVE := Color(0.25, 0.25, 0.25, 0.85)
const BORDER := Color(0.4, 0.4, 0.4)
const BORDER_ACTIVE := Color(1, 0.85, 0.3)
const TEXT := Color(0.7, 0.7, 0.7)
const TEXT_ACTIVE := Color(1, 1, 1)

## Node the players are spawned under.
@export var level: Node

var _holder: WeaponHolder
## The player `_holder` belongs to, so its `tree_exiting` can be disconnected on rebind.
var _player: Player
## Per slot: the border ColorRect.
var _borders: Array[ColorRect] = []
## Per slot: the background ColorRect inside the border.
var _backgrounds: Array[ColorRect] = []
## Per slot: the label with key number and weapon name.
var _labels: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for i in WeaponHolder.SLOT_COUNT:
		var border := ColorRect.new()
		border.custom_minimum_size = SLOT_SIZE
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := ColorRect.new()
		bg.position = Vector2.ONE
		bg.size = SLOT_SIZE - Vector2(2, 2)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.add_child(bg)
		var label := Label.new()
		label.position = Vector2(3, 0)
		label.size = bg.size - Vector2(3, 0)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 2)
		bg.add_child(label)
		row.add_child(border)
		_borders.append(border)
		_backgrounds.append(bg)
		_labels.append(label)
	row.position = Vector2(MARGIN, -SLOT_SIZE.y - MARGIN)

	if level:
		level.child_entered_tree.connect(_on_level_child_entered)
		for child in level.get_children():
			_on_level_child_entered(child)
	_refresh()


func _on_level_child_entered(node: Node) -> void:
	if not node is Player or node.name != str(multiplayer.get_unique_id()):
		return
	# `weapon_holder` is an @onready var, so wait for the player to be ready.
	if node.is_node_ready():
		_bind(node)
	else:
		node.ready.connect(_bind.bind(node), CONNECT_ONE_SHOT)


func _bind(player: Player) -> void:
	_unbind()
	_player = player
	_holder = player.weapon_holder
	_holder.active_slot_changed.connect(_on_active_slot_changed)
	_player.tree_exiting.connect(_unbind, CONNECT_ONE_SHOT)
	_refresh()


func _unbind() -> void:
	if _holder and _holder.active_slot_changed.is_connected(_on_active_slot_changed):
		_holder.active_slot_changed.disconnect(_on_active_slot_changed)
	if is_instance_valid(_player) and _player.tree_exiting.is_connected(_unbind):
		_player.tree_exiting.disconnect(_unbind)
	_player = null
	_holder = null
	_refresh()


func _on_active_slot_changed(_index: int) -> void:
	_refresh()


## Redraws every slot from the bound holder, or shows empty slots when not bound.
func _refresh() -> void:
	for i in _borders.size():
		var weapon: Weapon = _holder.get_weapon(i) if _holder else null
		var active := _holder != null and i == _holder.active_slot
		var label := _labels[i]
		_borders[i].color = BORDER_ACTIVE if active else BORDER
		_backgrounds[i].color = BG_ACTIVE if active else BG
		label.text = "%d %s" % [i + 1, weapon.display_name if weapon else "-"]
		label.add_theme_color_override("font_color", TEXT_ACTIVE if active else TEXT)

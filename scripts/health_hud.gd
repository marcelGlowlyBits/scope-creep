extends Control
## HUD health bar at the bottom left, right next to the inventory bar: a bar with the
## local player's health and the text "HP current/max". Same box style as the inventory.
##
## Shows only the local player's health. Like the inventory HUD it watches `level` for
## players, binds to the one whose name is this peer's id, and unbinds when that player
## is freed (it then shows "HP -"). main.gd shows it when the game starts.

const INVENTORY_HUD := preload("res://scripts/inventory_hud.gd")
const BAR_SIZE := Vector2(80, 14)
## Space between the inventory bar and this bar, in pixels.
const GAP := 4.0
const FONT_SIZE := 8
const BORDER := Color(0.4, 0.4, 0.4)
const BG := Color(0, 0, 0, 0.6)
const FILL := Color(0.8, 0.15, 0.2, 0.9)
const TEXT := Color(1, 1, 1)

## Node the players are spawned under.
@export var level: Node

var _player: Player
var _fill: ColorRect
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	var slots := WeaponHolder.SLOT_COUNT
	var inventory_width := slots * INVENTORY_HUD.SLOT_SIZE.x + (slots - 1) * 2.0

	var border := ColorRect.new()
	border.color = BORDER
	border.size = BAR_SIZE
	border.position = Vector2(INVENTORY_HUD.MARGIN + inventory_width + GAP, -BAR_SIZE.y - INVENTORY_HUD.MARGIN)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(border)
	var bg := ColorRect.new()
	bg.color = BG
	bg.position = Vector2.ONE
	bg.size = BAR_SIZE - Vector2(2, 2)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.add_child(bg)
	_fill = ColorRect.new()
	_fill.color = FILL
	_fill.size = bg.size
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(_fill)
	_label = Label.new()
	_label.size = bg.size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", TEXT)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 2)
	bg.add_child(_label)

	if level:
		level.child_entered_tree.connect(_on_level_child_entered)
		for child in level.get_children():
			_on_level_child_entered(child)
	_refresh()


func _on_level_child_entered(node: Node) -> void:
	if not node is Player or node.name != str(multiplayer.get_unique_id()):
		return
	# `health` is an @onready var, so wait for the player to be ready.
	if node.is_node_ready():
		_bind(node)
	else:
		node.ready.connect(_bind.bind(node), CONNECT_ONE_SHOT)


func _bind(player: Player) -> void:
	_unbind()
	_player = player
	_player.health.damaged.connect(_on_damaged)
	_player.tree_exiting.connect(_unbind, CONNECT_ONE_SHOT)
	_refresh()


func _unbind() -> void:
	if is_instance_valid(_player):
		if _player.health.damaged.is_connected(_on_damaged):
			_player.health.damaged.disconnect(_on_damaged)
		if _player.tree_exiting.is_connected(_unbind):
			_player.tree_exiting.disconnect(_unbind)
	_player = null
	_refresh()


func _on_damaged(_amount: int) -> void:
	_refresh()


func _refresh() -> void:
	if _player == null:
		_fill.size.x = 0.0
		_label.text = "HP -"
		return
	var health := _player.health
	var ratio := clampf(float(health.current) / float(health.max_health), 0.0, 1.0) if health.max_health > 0 else 0.0
	_fill.size.x = roundf((BAR_SIZE.x - 2.0) * ratio)
	_label.text = "HP %d/%d" % [health.current, health.max_health]

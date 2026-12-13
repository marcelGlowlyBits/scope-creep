extends Control
## Death and game over UI. main.gd drives it:
## - `show_dead()`: the local player died but a teammate still plays. A banner at the
##   top says so while the camera follows the teammate. No buttons.
## - `show_game_over(solo, is_host)`: every player is dead. Dims the screen and shows
##   the buttons. Only the host gets "New game"; clients wait for the host. Everyone
##   gets "Back to lobby".
## - `hide_screen()`: hides everything, e.g. when a new game starts.

signal new_game_requested
signal lobby_requested

const FONT_SIZE_TITLE := 16
const FONT_SIZE_TEXT := 10
const FONT_SIZE_BANNER := 8

var _dead_banner: Label
var _game_over: Control
var _subtitle: Label
var _new_game_button: Button
var _waiting_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_dead_banner = Label.new()
	_dead_banner.text = "You died. Your teammate plays on."
	_dead_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_dead_banner.position.y = 8
	_dead_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_style_label(_dead_banner, FONT_SIZE_BANNER)
	add_child(_dead_banner)

	_game_over = ColorRect.new()
	(_game_over as ColorRect).color = Color(0, 0, 0, 0.6)
	_game_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_game_over)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game_over.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	center.add_child(column)

	var title := Label.new()
	title.text = "Game over"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, FONT_SIZE_TITLE)
	column.add_child(title)
	_subtitle = Label.new()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_subtitle, FONT_SIZE_TEXT)
	column.add_child(_subtitle)
	_new_game_button = _add_button(column, "New game", new_game_requested.emit)
	_waiting_label = Label.new()
	_waiting_label.text = "Waiting for the host..."
	_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_waiting_label, FONT_SIZE_TEXT)
	column.add_child(_waiting_label)
	_add_button(column, "Back to lobby", lobby_requested.emit)

	hide_screen()


func show_dead() -> void:
	_dead_banner.show()
	_game_over.hide()


func show_game_over(solo: bool, is_host: bool) -> void:
	_dead_banner.hide()
	_subtitle.text = "You died." if solo else "Everyone died."
	_new_game_button.visible = is_host
	_waiting_label.visible = not is_host
	_game_over.show()
	if is_host:
		_new_game_button.grab_focus()


func hide_screen() -> void:
	_dead_banner.hide()
	_game_over.hide()


func _add_button(parent: Control, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", FONT_SIZE_TEXT)
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	return button


func _style_label(label: Label, font_size: int) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)

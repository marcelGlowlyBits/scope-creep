class_name HealthBar
extends Node2D
## Small bar that floats above a character's head after it takes damage.
## Hidden until `show_health` is called. Stays fully visible for `hold_time` after the
## last call, then fades out over `fade_time`. Each new call shows it fully again.
##
## The look is placeholder art: every visual value is an export, so each scene can tune it.
## A later version can draw textures instead, as long as `show_health` keeps its signature.
## Centered on the node origin. Place the node where the bar should be (above the head).
## The default `z_index` keeps the bar on top of walls and other characters.

@export_group("Size")
## Width of the bar inside the border, in pixels.
@export var bar_width := 14.0
## Height of the bar inside the border, in pixels.
@export var bar_height := 2.0
## Border thickness around the bar, in pixels. 0 draws no border.
@export var border_width := 1.0

@export_group("Colors")
## Color of the remaining health.
@export var fill_color := Color(0.9, 0.15, 0.2)
## Color of the empty part of the bar (lost health).
@export var background_color := Color(0.15, 0.05, 0.07)
@export var border_color := Color(0.05, 0.02, 0.03)

@export_group("Timing")
## Seconds the bar stays fully visible after the last hit.
@export var hold_time := 1.5
## Seconds the bar takes to fade out after `hold_time`.
@export var fade_time := 0.25

var _ratio := 1.0
## Seconds since the last `show_health` call.
var _since_shown := INF


func _init() -> void:
	z_index = 100


func _ready() -> void:
	visible = false


## Shows the bar at full opacity and restarts the hold timer.
func show_health(current: int, max_health: int) -> void:
	_ratio = clampf(float(current) / float(max_health), 0.0, 1.0) if max_health > 0 else 0.0
	_since_shown = 0.0
	modulate.a = 1.0
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_since_shown += delta
	var fade_progress := (_since_shown - hold_time) / fade_time if fade_time > 0.0 else 1.0
	if _since_shown <= hold_time:
		modulate.a = 1.0
	elif fade_progress >= 1.0:
		visible = false
	else:
		modulate.a = 1.0 - fade_progress


func _draw() -> void:
	var inner := Rect2(-bar_width / 2.0, -bar_height / 2.0, bar_width, bar_height)
	if border_width > 0.0:
		draw_rect(inner.grow(border_width), border_color)
	draw_rect(inner, background_color)
	# Round to whole pixels, but keep at least 1 px while there is health left.
	var fill_width := roundf(bar_width * _ratio)
	if _ratio > 0.0:
		fill_width = maxf(fill_width, 1.0)
	if fill_width > 0.0:
		draw_rect(Rect2(inner.position, Vector2(fill_width, bar_height)), fill_color)

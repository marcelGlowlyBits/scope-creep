class_name Enemy
extends CharacterBody2D
## Base class for every enemy type: health, taking damage, the hit flash, the health bar
## and dying. Each enemy type is its own script that extends Enemy (AI, movement, attacks)
## and its own scene in `scenes/enemies/`.
##
## A type scene must have these children:
## - `Body`: Node2D with the visuals. It flashes white on a hit.
## - `HealthBar`: a HealthBar node, placed above the head.
## A subclass that overrides `_ready` must call `super()`.
##
## Multiplayer: the host owns every enemy. It keeps the health and decides when the enemy
## dies. Every hit is sent to all peers with `_on_hit`, so every player sees the flash and
## the health bar.

## How many hits the enemy takes before it dies (player bullets do 1 damage each).
@export var max_health := 5

## The host changes it in `take_damage`; clients get each new value in `_on_hit`.
var health := 0

@onready var body: Node2D = $Body
@onready var health_bar: HealthBar = $HealthBar

var _flash_time := 0.0


func _ready() -> void:
	health = max_health


func _process(delta: float) -> void:
	_flash_time -= delta
	body.modulate = Color(3, 3, 3) if _flash_time > 0.0 else Color.WHITE


## Host only. Called by anything that damages this enemy, such as bullets.
func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	_on_hit.rpc(health)
	if health <= 0:
		# The EnemySpawner removes it on the clients too.
		queue_free()


## Runs on every peer: flashes the body and shows the health bar with the new health.
@rpc("authority", "call_local", "reliable")
func _on_hit(new_health: int) -> void:
	health = new_health
	_flash_time = 0.08
	health_bar.show_health(health, max_health)

class_name Enemy
extends CharacterBody2D
## Base class for every enemy type: health, taking damage, contact damage, the hit flash,
## the health bar and dying. Each enemy type is its own script that extends Enemy (AI,
## movement, attacks) and its own scene in `scenes/enemies/`.
##
## A type scene must have these children:
## - `Body`: Node2D with the visuals. It flashes white on a hit.
## - `HealthBar`: a HealthBar node, placed above the head.
## - `Health`: a Health node. Its `max_health` is how many hits the enemy takes.
## - `ContactHitbox`: an Area2D that detects players (collision mask: player layer).
##   Players that overlap it take `contact_damage`.
## A subclass that overrides `_ready` or `_process` must call `super()`.
##
## Damage values live on the enemy type, one export per attack (such as `contact_damage`
## here, or a bullet damage on the type). Everything that hurts a player goes through
## `Player.take_damage`.
##
## Multiplayer: the host owns every enemy. Its Health component keeps the health and
## syncs each hit, so every player sees the flash and the health bar. Only the host
## applies contact damage and decides when the enemy dies.

## Damage to a player that touches this enemy. Repeats while the player stays in contact,
## each time the player's invulnerability ends. 0 means no contact damage.
@export var contact_damage := 1

@onready var body: Node2D = $Body
@onready var health_bar: HealthBar = $HealthBar
@onready var health: Health = $Health
@onready var contact_hitbox: Area2D = $ContactHitbox

var _flash_time := 0.0


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _process(delta: float) -> void:
	_flash_time -= delta
	body.modulate = Color(3, 3, 3) if _flash_time > 0.0 else Color.WHITE
	if multiplayer.is_server():
		_apply_contact_damage()


## Host only. Called by anything that damages this enemy, such as bullets.
func take_damage(amount: int) -> void:
	health.take_damage(amount)


## Host only.
func _apply_contact_damage() -> void:
	if contact_damage <= 0 or not health.is_alive():
		return
	for overlapping in contact_hitbox.get_overlapping_bodies():
		if overlapping is Player:
			overlapping.take_damage(contact_damage)


## Runs on every peer: flashes the body and shows the health bar with the new health.
func _on_damaged(_amount: int) -> void:
	_flash_time = 0.08
	health_bar.show_health(health.current, health.max_health)


## Runs on every peer. The host frees the enemy; the EnemySpawner removes it on clients too.
func _on_died() -> void:
	if multiplayer.is_server():
		queue_free()

class_name Health
extends Node
## Health component: current health, taking damage, invulnerability after a hit, and
## syncing every hit to all peers. Players and enemies both have one as a child named
## `Health`. The owner reacts to the signals (flash, health bar, dying).
##
## Multiplayer: the host owns health. Only the host's `take_damage` does anything; it
## sends the new value to every peer with `_apply_damage`, so `damaged` and `died` fire
## on every peer. The RPC is `any_peer` because a player's nodes have that player's peer
## as authority, not the host. `_apply_damage` checks that the sender is the host.

## Emitted on every peer after a hit, with the damage taken. `current` is already updated.
signal damaged(amount: int)
## Emitted on every peer when health reaches 0. After this, further damage is ignored.
signal died

@export var max_health := 10
## Seconds after a hit during which further damage is ignored. 0 means no invulnerability.
@export var invulnerability_time := 0.0

## The host changes it in `take_damage`; every peer gets each new value in `_apply_damage`.
var current := 0

var _invulnerable_left := 0.0


func _ready() -> void:
	current = max_health


func is_alive() -> bool:
	return current > 0


## True during the invulnerability window after a hit. Known on every peer, so it can
## drive visuals such as blinking.
func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


## Host only; does nothing on clients. Ignored while dead or invulnerable.
func take_damage(amount: int) -> void:
	if not multiplayer.is_server() or amount <= 0 or not is_alive() or is_invulnerable():
		return
	_apply_damage.rpc(maxi(current - amount, 0), amount)


func _process(delta: float) -> void:
	if _invulnerable_left > 0.0:
		_invulnerable_left -= delta


## Runs on every peer. `call_local` runs it at once on the host, so a second hit in the
## same frame already sees the new health and the invulnerability.
@rpc("any_peer", "call_local", "reliable")
func _apply_damage(new_health: int, amount: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	current = new_health
	_invulnerable_left = invulnerability_time
	damaged.emit(amount)
	if current <= 0:
		died.emit()

# 1. Host-owned Health component for players and enemies

Date: 2026-12-13

## Status

Accepted

## Context

Enemies had health, damage and dying built into the `Enemy` base class. Players now need health too, with invulnerability after a hit, and later enemy types will have more attacks with their own damage values.

Each player's nodes have that player's peer as multiplayer authority: the player moves itself. Enemies and bullets are decided by the host, and every peer simulates its own copy of each bullet.

## Decision

- One `Health` node component (`scripts/health.gd`) is a child of every player and every enemy. It keeps `current` and `max_health` and the invulnerability window, and it emits `damaged` and `died`. The owner only reacts to those signals: flash, health bar, removal and HUD.
- The host owns all health, for players too. Only the host's `take_damage` changes health. It sends the new value to all peers with an RPC, so `damaged` and `died` fire on every peer.
- The RPC is `any_peer`, because a player's Health node has the player's peer as authority. The handler only accepts calls from the host (peer 1).
- Everything that hurts something calls `take_damage(amount)` on the player or the enemy. Damage values live on the enemy type, one export per attack (`contact_damage` on `Enemy`, `bullet_damage` on Grunt).

## Consequences

- A hit counts once, even though every peer simulates its own bullets, and a client cannot change its own health.
- A hit reaches the owning client one network trip later, so on a client the hit feedback lags a little behind the bullet.
- A player who joins later sees other characters at full health until their next hit, because health is not part of the spawn data.
- A new enemy type or attack only needs its own damage export and a call to `take_damage`.

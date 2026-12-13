# Glossary

**Enemy**: A hostile character the players fight. Every enemy type extends the `Enemy` base class, which handles taking damage, contact damage, dying and the health bar. Its health lives in a Health component. The host owns every enemy.

**Enemy type**: One kind of enemy with its own behavior and look. Each type has its own script in `scripts/enemies/` and its own scene in `scenes/enemies/`.

**Grunt**: The basic enemy type. It walks toward the nearest player and shoots when it has a clear line of sight. It spawns on every `E` in the level map.

**Health bar**: A small bar that floats above the head of an enemy or a player. It appears when that character takes damage, stays visible for a short time after the last hit, then fades out. All players see it. Not the same as the HUD health bar.

**Health component**: The `Health` node that every player and enemy has as a child. It keeps current and max health and the invulnerability after a hit, and it syncs every hit to all peers. The host owns it: only the host applies damage. See ADR 0001.

**Player health**: A player's health, kept in the player's Health component. A player starts every game with full health. Health does not regenerate and is not restored between waves.

**HUD health bar**: The bar at the bottom left of the screen, right next to the inventory bar. It shows the local player's health as a bar and as "HP current/max". Each player sees only their own.

**Invulnerability**: A short time after a hit during which a player takes no damage from any source. The player blinks during it. Enemies have none.

**Contact damage**: Damage a player takes from touching an enemy. Each enemy type sets its own amount. A player who stays in contact takes it again each time their invulnerability ends. A dashing player takes no damage and dodges bullets.

**Dead (spectating)**: A player whose health reached 0 while a teammate is still alive. The player leaves the play field, and their camera follows a living teammate until game over.

**Game over**: The state when no player is alive. Solo is the case with one player. The host can start a new game; clients wait for the host. Anyone can go back to the lobby.

**New game**: The host's restart after game over. It happens in place: enemies and bullets are cleared, the waves restart and every connected player spawns again with full health. The connection stays.

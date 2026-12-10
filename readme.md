# Scope creep (working name)

Top-down twin-stick shooter prototype in Godot 4.7, with a 3/4 pixel-art perspective.

## Run

Open the folder in Godot 4.7 and press F5, or run `godot --path .` from this folder.

## LAN co-op

1. One player clicks **Host game**. The lobby shows their LAN IP.
2. The other player types that IP and clicks **Join game**.
3. Both machines must be on the same network. UDP port `7777` must be open on the host; allow it when macOS asks about incoming connections.

Press Esc to leave the game.

Testing on one machine: run `godot --path . -- --host` and `godot --path . -- --join=127.0.0.1`, or set *Debug > Customize Run Instances* to 2 in the editor.

## Controls

- WASD or arrow keys: move
- Mouse: aim
- Left mouse button (hold): shoot

## Structure

- `scenes/main.tscn`: level, player spawner, camera, crosshair and lobby
- `scenes/lobby.tscn`: Host/Join menu
- `scripts/main.gd`: LAN connection (ENet) and spawning players
- `scenes/player.tscn`: the player
- `scenes/bullet.tscn`: player projectile
- `scenes/enemy.tscn` + `scripts/enemy.gd`: enemy that chases the nearest player and shoots (host runs the AI and health)
- `scenes/enemy_bullet.tscn`: enemy projectile (same script as the player bullet)
- `scripts/level.gd`: builds the level from an ASCII map (`E` = enemy spawn) and keeps the flow field enemies follow
- `scripts/wall_block.gd`: a wall tile drawn in 3/4 perspective
- `scripts/game_camera.gd`: follows the player and leans toward the mouse

# Scope creep (working name)

Top-down twin-stick shooter prototype in Godot 4.7, with a 3/4 pixel-art perspective.

## Run

Open the folder in Godot 4.7 and press F5, or run `godot --path .` from this folder.

## Controls

- WASD or arrow keys: move
- Mouse: aim
- Left mouse button (hold): shoot

## Structure

- `scenes/main.tscn`: level, player, camera and crosshair
- `scenes/player.tscn`: the player
- `scenes/bullet.tscn`: projectile
- `scripts/level.gd`: builds the level from an ASCII map
- `scripts/wall_block.gd`: a wall tile drawn in 3/4 perspective
- `scripts/game_camera.gd`: follows the player and leans toward the mouse

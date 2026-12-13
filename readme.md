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
- Left mouse button: shoot (handgun and shotgun: one shot per click; rifle: hold to fire)
- 1 / 2 / 3: switch weapon (handgun, shotgun, rifle)

## Structure

- `scenes/main.tscn`: level, player spawner, camera, crosshair, inventory HUD and lobby
- `scenes/lobby.tscn`: Host/Join menu
- `scripts/main.gd`: LAN connection (ENet) and spawning players
- `scenes/player.tscn`: the player
- `scripts/weapon_holder.gd`: node on the player: 3-slot inventory, weapon switching, per-weapon cooldowns and firing
- `scripts/weapons/`: one file per weapon type; `weapon.gd` is the `Weapon` base class, `handgun.gd`, `shotgun.gd` and `rifle.gd` extend it
- `scripts/inventory_hud.gd`: inventory bar at the bottom left that highlights the active slot
- `scenes/bullet.tscn`: player projectile
- `scripts/enemies/`: one file per enemy type; `enemy.gd` is the `Enemy` base class (health, taking damage, hit flash, health bar, dying), `grunt.gd` extends it
- `scenes/enemies/`: one scene per enemy type; `grunt.tscn` chases the nearest player and shoots (host runs the AI and health)
- `scripts/health_bar.gd`: small bar above a character's head that shows after a hit and fades out; its look is set with exports
- `scenes/enemy_bullet.tscn`: enemy projectile (same script as the player bullet)
- `scripts/level.gd`: builds the level from an ASCII map (`E` = enemy spawn) and keeps the flow field enemies follow
- `scripts/wall_block.gd`: a wall tile drawn in 3/4 perspective
- `scripts/game_camera.gd`: follows the player and leans toward the mouse

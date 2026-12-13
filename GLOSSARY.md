# Glossary

**Enemy**: A hostile character the players fight. Every enemy type extends the `Enemy` base class, which owns health, taking damage, dying and the health bar. The host owns every enemy.

**Enemy type**: One kind of enemy with its own behavior and look. Each type has its own script in `scripts/enemies/` and its own scene in `scenes/enemies/`.

**Grunt**: The basic enemy type. It walks toward the nearest player and shoots when it has a clear line of sight. It spawns on every `E` in the level map.

**Health bar**: A small bar that floats above an enemy's head. It appears when the enemy takes damage, stays visible for a short time after the last hit, then fades out. All players see it.

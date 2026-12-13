extends Node2D
## Game entry point: shows the lobby, sets up the LAN connection and spawns players.
##
## The host is the server and also plays (peer id 1). It spawns one player per peer;
## the PlayerSpawner replicates those players to every client. The host also spawns
## an enemy on every `E` in the map; the EnemySpawner replicates those. When all enemies
## are dead, a new wave spawns after `WAVE_DELAY` seconds.
##
## Death: when a player dies, the host frees it (the PlayerSpawner removes it on the
## clients too). Its peer stays connected and spectates a living teammate. When no player
## is alive, the host starts game over on every peer. The host's "New game" restarts in
## place: enemies and bullets go, the waves restart and every connected peer gets a new
## player with full health. A peer that joins during game over gets its player then.
##
## Command line shortcuts (after `--`): `--host` or `--join=<ip>`, e.g.
##   godot --path . -- --join=192.168.1.20

const PORT := 7777
const MAX_CLIENTS := 3
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/grunt.tscn")
const WAVE_DELAY := 3.0
## Seconds between a player's death and the host freeing it. The dead player is already
## hidden and disabled; the wait lets its owner hear about the death and stop syncing
## first, so no sync packets arrive for a node the host already freed.
const DEAD_PLAYER_FREE_DELAY := 0.5

@onready var level: Node2D = $Level
@onready var lobby: Control = $UI/Lobby
@onready var crosshair: Node2D = $HUD/Crosshair
@onready var inventory_hud: Control = $HUD/InventoryHud
@onready var health_hud: Control = $HUD/HealthHud
@onready var game_over_screen: Control = $UI/GameOverScreen
@onready var camera: Camera2D = $Camera
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var enemy_spawner: MultiplayerSpawner = $EnemySpawner

## Host only. Peer id to color index; a peer keeps its color (and spawn point) after a new game.
var _player_colors := {}
var _players_joined := 0
## True on every peer between game over and the next new game.
var _is_game_over := false
var _enemies_spawned := 0
var _enemies_alive := 0
var _wave_timer := Timer.new()
## Static, so it survives the scene reload in `_leave`.
static var _used_cmdline_args := false


func _ready() -> void:
	# Spawn data (id, position, colour) goes with the spawn itself. The synchronizer can't
	# send it, because each player's synchronizer belongs to that player's peer, not the host.
	player_spawner.spawn_function = _create_player
	enemy_spawner.spawn_function = _create_enemy
	# A Timer node, not a SceneTreeTimer, so it dies with the scene when you leave the game.
	_wave_timer.one_shot = true
	_wave_timer.timeout.connect(_spawn_wave)
	add_child(_wave_timer)
	lobby.host_requested.connect(host)
	lobby.join_requested.connect(join)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	game_over_screen.new_game_requested.connect(_new_game)
	game_over_screen.lobby_requested.connect(_leave)

	# Only on the first load: leaving the game reloads this scene, and that must show the lobby.
	if _used_cmdline_args:
		return
	_used_cmdline_args = true
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			host.call_deferred()
		elif arg.begins_with("--join"):
			join.call_deferred(arg.get_slice("=", 1) if "=" in arg else "127.0.0.1")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and multiplayer.has_multiplayer_peer():
		_leave()


func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_CLIENTS)
	if error != OK:
		lobby.set_status("Could not host on port %d: %s" % [PORT, error_string(error)])
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_add_player)
	multiplayer.peer_disconnected.connect(_remove_player)
	print("[net] hosting on port %d, LAN IP: %s" % [PORT, ", ".join(lobby.lan_addresses())])
	_add_player(1)
	_start_game()
	_spawn_wave()


func join(address: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)
	if error != OK:
		lobby.set_status("Could not connect: %s" % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	lobby.set_busy(true)
	lobby.set_status("Connecting to %s:%d..." % [address, PORT])
	print("[net] connecting to %s:%d" % [address, PORT])


func _on_connected_to_server() -> void:
	print("[net] connected as peer %d" % multiplayer.get_unique_id())
	_start_game()


func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = null
	lobby.set_busy(false)
	lobby.set_status("Connection failed. Check the IP and that the host is running.")


func _on_server_disconnected() -> void:
	print("[net] host left")
	_leave()


func _start_game() -> void:
	lobby.hide()
	inventory_hud.show()
	health_hud.show()
	# A client can join during game over; the game over RPC may arrive before this.
	crosshair.visible = not _is_game_over
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _is_game_over else Input.MOUSE_MODE_HIDDEN


## Host only. During game over the peer gets its player at the next new game.
func _add_player(peer_id: int) -> void:
	if not _player_colors.has(peer_id):
		_player_colors[peer_id] = _players_joined
		_players_joined += 1
	print("[net] player %d joined" % peer_id)
	if _is_game_over:
		if peer_id != multiplayer.get_unique_id():
			_show_game_over.rpc_id(peer_id, false)
		return
	_spawn_player(peer_id)


## Host only. The spawner calls _create_player here and on every client.
func _spawn_player(peer_id: int) -> void:
	var color: int = _player_colors[peer_id]
	player_spawner.spawn({
		"id": peer_id,
		"position": level.get_spawn_point(color),
		"color": color,
	})


## Runs on host and clients. The node name is the peer id; player.gd uses it to set the authority.
func _create_player(data: Dictionary) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data.id)
	player.position = data.position
	player.color_index = data.color
	player.died.connect(_on_player_died.bind(player))
	return player


## Runs on every peer, from the player's Health sync.
func _on_player_died(player: Player) -> void:
	if player.name == str(multiplayer.get_unique_id()) and not _is_game_over:
		crosshair.hide()
		camera.spectate()
		game_over_screen.show_dead()
	if multiplayer.is_server():
		print("[game] player %s died" % player.name)
		# Connected to the player itself, so it disconnects if the player is freed earlier.
		get_tree().create_timer(DEAD_PLAYER_FREE_DELAY).timeout.connect(player.queue_free)
		_check_game_over()


## Host only. Starts game over when no player is alive. `leaving` is a player that is
## about to be freed but is still in the tree.
func _check_game_over(leaving: Node = null) -> void:
	if _is_game_over:
		return
	for player in get_tree().get_nodes_in_group("players"):
		if player != leaving:
			return
	print("[game] game over")
	_show_game_over.rpc(multiplayer.get_peers().is_empty())


## Runs on every peer. `solo` only changes the text.
@rpc("authority", "call_local", "reliable")
func _show_game_over(solo: bool) -> void:
	_is_game_over = true
	crosshair.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game_over_screen.show_game_over(solo, multiplayer.is_server())


## Host only, from the "New game" button. Restarts in place; the connection stays.
func _new_game() -> void:
	if not multiplayer.is_server() or not _is_game_over:
		return
	_wave_timer.stop()
	for child in level.get_children():
		if child is Enemy:
			# Not a kill: it must not count toward starting the next wave.
			if child.tree_exited.is_connected(_on_enemy_died):
				child.tree_exited.disconnect(_on_enemy_died)
			child.queue_free()
		elif child is Player:
			# A dead player still waiting to be freed. Remove it now so its name is free
			# for the new player.
			level.remove_child(child)
			child.queue_free()
	_enemies_alive = 0
	_start_new_game.rpc()
	_spawn_player(1)
	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)
	_spawn_wave()


## Runs on every peer: clears the local bullets and the game over UI.
@rpc("authority", "call_local", "reliable")
func _start_new_game() -> void:
	_is_game_over = false
	for bullet in get_tree().get_nodes_in_group("bullets"):
		bullet.queue_free()
	game_over_screen.hide_screen()
	crosshair.show()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Host only. One enemy on every enemy spawn point of the level.
func _spawn_wave() -> void:
	for spawn_point in level.get_enemy_spawn_points():
		var enemy := enemy_spawner.spawn({"name": "Enemy%d" % _enemies_spawned, "position": spawn_point})
		_enemies_spawned += 1
		_enemies_alive += 1
		enemy.tree_exited.connect(_on_enemy_died)


## Host only.
func _on_enemy_died() -> void:
	_enemies_alive -= 1
	if _enemies_alive == 0 and _wave_timer.is_inside_tree():
		_wave_timer.start(WAVE_DELAY)


## Runs on host and clients, like _create_player.
func _create_enemy(data: Dictionary) -> Node:
	var enemy := ENEMY_SCENE.instantiate()
	enemy.name = data.name
	enemy.position = data.position
	return enemy


## Host only. The spawner removes the player on the clients too.
func _remove_player(peer_id: int) -> void:
	var player := level.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
	print("[net] player %d left" % peer_id)
	_check_game_over(player)


func _leave() -> void:
	multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

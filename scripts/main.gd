extends Node2D
## Game entry point: shows the lobby, sets up the LAN connection and spawns players.
##
## The host is the server and also plays (peer id 1). It spawns one player per peer;
## the PlayerSpawner replicates those players to every client.
##
## Command line shortcuts (after `--`): `--host` or `--join=<ip>`, e.g.
##   godot --path . -- --join=192.168.1.20

const PORT := 7777
const MAX_CLIENTS := 3
const PLAYER_SCENE := preload("res://scenes/player.tscn")

@onready var level: Node2D = $Level
@onready var lobby: Control = $UI/Lobby
@onready var crosshair: Node2D = $HUD/Crosshair
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

var _players_spawned := 0


func _ready() -> void:
	# Spawn data (id, position, colour) goes with the spawn itself. The synchronizer can't
	# send it, because each player's synchronizer belongs to that player's peer, not the host.
	player_spawner.spawn_function = _create_player
	lobby.host_requested.connect(host)
	lobby.join_requested.connect(join)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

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
	crosshair.show()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Host only. The spawner calls _create_player here and on every client.
func _add_player(peer_id: int) -> void:
	player_spawner.spawn({
		"id": peer_id,
		"position": level.get_spawn_point(_players_spawned),
		"color": _players_spawned,
	})
	_players_spawned += 1
	print("[net] player %d joined" % peer_id)


## Runs on host and clients. The node name is the peer id; player.gd uses it to set the authority.
func _create_player(data: Dictionary) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data.id)
	player.position = data.position
	player.color_index = data.color
	return player


## Host only. The spawner removes the player on the clients too.
func _remove_player(peer_id: int) -> void:
	var player := level.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
	print("[net] player %d left" % peer_id)


func _leave() -> void:
	multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

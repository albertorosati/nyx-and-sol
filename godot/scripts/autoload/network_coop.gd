extends Node

## Co-op a 2 Giocatori Nativo Godot 4 (Autoload: NetworkCoop)
## Usa ENetMultiplayerPeer: Host = Sol (1956, autorevole sugli enigmi), Guest = Nyx (2056).

const DEFAULT_PORT: int = 24565

signal connection_status_changed(status: String, detail: String)
signal remote_pose_received(cat_id: String, pos: Vector3, rot_y: float, speed: float, grounded: bool)
signal remote_meow_received(cat_id: String, pos: Vector3)

var is_connected_coop: bool = false
var peer_id: int = 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_game(port: int = DEFAULT_PORT, room_id: String = "room1") -> Error:
	leave_game()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 1)
	if err != OK:
		connection_status_changed.emit("error", "Impossibile aprire la porta %d" % port)
		return err
	multiplayer.multiplayer_peer = peer
	is_connected_coop = false
	GameState.start_coop_room(GameState.RunMode.COOP_HOST, room_id)
	connection_status_changed.emit("waiting", "In attesa di Nyx sulla porta %d..." % port)
	return OK


func join_game(address: String = "127.0.0.1", port: int = DEFAULT_PORT) -> Error:
	leave_game()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), port)
	if err != OK:
		connection_status_changed.emit("error", "Indirizzo non valido: %s" % address)
		return err
	multiplayer.multiplayer_peer = peer
	connection_status_changed.emit("connecting", "Connessione a %s:%d..." % [address, port])
	return OK


func leave_game() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_connected_coop = false
	peer_id = 0
	connection_status_changed.emit("idle", "")


func send_pose(cat_id: String, pos: Vector3, rot_y: float, speed: float, grounded: bool) -> void:
	if not is_connected_coop:
		return
	_rpc_pose.rpc(cat_id, pos, rot_y, speed, grounded)


func send_meow(cat_id: String, pos: Vector3) -> void:
	if not is_connected_coop:
		return
	_rpc_meow.rpc(cat_id, pos)


func request_interaction(cat_id: String, target_id: String) -> void:
	if GameState.run_mode == GameState.RunMode.LOCAL:
		GameState.apply_interaction(cat_id, target_id)
		return
	if multiplayer.is_server():
		if GameState.apply_interaction(cat_id, target_id):
			_rpc_sync_room_state.rpc(GameState.room_state)
	else:
		_rpc_request_interaction.rpc_id(1, cat_id, target_id)


func sync_room_advance() -> void:
	if is_connected_coop and multiplayer.is_server():
		_rpc_sync_room_state.rpc(GameState.room_state)


func _on_peer_connected(id: int) -> void:
	peer_id = id
	is_connected_coop = true
	connection_status_changed.emit("connected", "Partner connesso!")
	if multiplayer.is_server():
		_rpc_sync_room_state.rpc_id(id, GameState.room_state)


func _on_peer_disconnected(_id: int) -> void:
	is_connected_coop = false
	peer_id = 0
	connection_status_changed.emit("disconnected", "Il partner si è disconnesso.")


func _on_connected_to_server() -> void:
	is_connected_coop = true
	GameState.start_coop_room(GameState.RunMode.COOP_GUEST, GameState.get_room_id())
	connection_status_changed.emit("connected", "Connesso come Nyx (2056)!")


func _on_connection_failed() -> void:
	leave_game()
	connection_status_changed.emit("error", "Connessione fallita. Controlla IP e porta.")


func _on_server_disconnected() -> void:
	leave_game()
	connection_status_changed.emit("disconnected", "Connessione con l'host interrotta.")


@rpc("any_peer", "unreliable_ordered")
func _rpc_pose(cat_id: String, pos: Vector3, rot_y: float, speed: float, grounded: bool) -> void:
	remote_pose_received.emit(cat_id, pos, rot_y, speed, grounded)


@rpc("any_peer", "reliable")
func _rpc_meow(cat_id: String, pos: Vector3) -> void:
	remote_meow_received.emit(cat_id, pos)


@rpc("any_peer", "reliable")
func _rpc_request_interaction(cat_id: String, target_id: String) -> void:
	if not multiplayer.is_server():
		return
	if GameState.apply_interaction(cat_id, target_id):
		_rpc_sync_room_state.rpc(GameState.room_state)


@rpc("authority", "reliable")
func _rpc_sync_room_state(new_state: Dictionary) -> void:
	GameState.load_remote_state(new_state)

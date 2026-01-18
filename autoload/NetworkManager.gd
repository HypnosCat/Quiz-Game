extends Node

signal auth_completed(success: bool, data: Dictionary)
signal game_server_connected()
signal connection_failed(reason: String)

signal room_list_received(rooms: Array)
signal room_created(room_id: String)
signal room_joined(room_id)

signal set_flag_player(flag:bool)
signal player_are_ready(can_start: bool)
signal card_played_by_remote(player_id: String, card_value: String, sum_tracker: String)

signal players_updated(players: Array) 
signal sum_tracker_update(sum_tracker: String)

signal personal_deck_updated(players: Array)

const SERVER_IP: String = "127.0.0.1"#172.232.219.162"
const AUTH_PORT: int = 8080
const GAME_PORT: int = 8090

var auth_client: StreamPeerTCP
var game_client: StreamPeerTCP
var is_authenticating: bool = false
var is_game_connected: bool = false

func _ready() -> void:
	print("[NetworkManager] Initializing...")
	auth_client = StreamPeerTCP.new()
	game_client = StreamPeerTCP.new()

func _process(_delta: float) -> void:
	if is_authenticating:
		_check_auth_messages()
	if is_game_connected:
		_check_game_messages()

func authenticate() -> void:
	if is_authenticating:
		print("[NetworkManager] Already authenticating...")
		return
	
	print("[NetworkManager] Starting authentication...")
	print("[NetworkManager] Player ID: ", PlayerData.player_id)
	is_authenticating = true
	
	var error = auth_client.connect_to_host(SERVER_IP, AUTH_PORT)
	print("[NetworkManager] Connect attempt result: ", error)
	
	if error != OK:
		var msg = "Failed to connect to auth server: " + str(error)
		print("[NetworkManager] ", msg)
		connection_failed.emit(msg)
		is_authenticating = false
		return
	
	print("[NetworkManager] Waiting for connection...")
	await _wait_for_connection(auth_client, 5.0)
	
	var status = auth_client.get_status()
	print("[NetworkManager] Connection status after wait: ", status)
	
	if status == StreamPeerTCP.STATUS_CONNECTED:
		print("[NetworkManager] ✓ Connected to auth server")
		_send_auth_request()
	else:
		print("[NetworkManager] ✗ Auth connection timeout (status: ", status, ")")
		connection_failed.emit("Auth connection timeout")
		is_authenticating = false

func _send_auth_request() -> void:
	var auth_data: Dictionary = {
		"id": PlayerData.player_id
	}
	
	var json_string: String = JSON.stringify(auth_data) + "\n"
	print("[NetworkManager] Preparing to send: ", json_string)
	
	var data_to_send: PackedByteArray = json_string.to_utf8_buffer()
	print("[NetworkManager] Data size: ", data_to_send.size(), " bytes")
	
	var error: int = auth_client.put_data(data_to_send)
	
	if error != OK:
		print("[NetworkManager] ✗ Failed to send auth request: ", error)
		connection_failed.emit("Failed to send auth request")
		is_authenticating = false
	else:
		print("[NetworkManager] ✓ Auth request sent successfully")

func _check_auth_messages() -> void:
	var status = auth_client.get_status()
	
	if status != StreamPeerTCP.STATUS_CONNECTED:
		if is_authenticating and status == StreamPeerTCP.STATUS_NONE:
			print("[NetworkManager] Lost connection during auth (status: ", status, ")")
			is_authenticating = false
			connection_failed.emit("Connection lost")
		return
	
	var available = auth_client.get_available_bytes()
	
	if available > 0:
		print("[NetworkManager] Receiving ", available, " bytes...")
		var data = auth_client.get_utf8_string(available)
		print("[NetworkManager] Raw response: '", data, "'")
		
		# Очищаємо дані від зайвих символів
		data = data.strip_edges()
		
		var json = JSON.new()
		var parse_result = json.parse(data)
		
		if parse_result == OK:
			var response = json.data
			print("[NetworkManager] ✓ Parsed JSON: ", response)
			_handle_auth_response(response)
		else:
			print("[NetworkManager] ✗ JSON parse error: ", json.get_error_message())
			print("[NetworkManager] ✗ Failed at line: ", json.get_error_line())
			connection_failed.emit("Invalid JSON response")
		
		#is_authenticating = false
		#uth_client.disconnect_from_host()

func _handle_auth_response(response: Dictionary) -> void:
	print("[NetworkManager] Handling auth response: ", response)
	
	# 1. Обробка запиту на реєстрацію (новий гравець)
	if response.get("status") == "id_failed":
		print("[NetworkManager] Server requested name registration.")
		auth_completed.emit(false, response) 
		return
		
	# 2. Обробка успішного входу (існуючий або щойно створений гравець)
	if response.get("status") == "success":
		print("[NetworkManager] ✓ Authentication successful!")
		
		# Отримуємо вкладений словник 'data'
		var user_data = response.get("data", {})
		
		PlayerData.set_player_data(
			user_data.get("id", PlayerData.player_id),
			user_data.get("name", "Unknown"),
			user_data.get("bullets", 0),
			user_data.get("friends", [])
		)
		
		auth_completed.emit(true, response)
		
		print("[NetworkManager] Connecting to game server (8090)...")
		await get_tree().create_timer(0.5).timeout
		connect_to_game_server()
	else:
		# 3. Обробка помилок
		print("[NetworkManager] ✗ Authentication failed")
		auth_completed.emit(false, response)
		connection_failed.emit(response.get("error", "Unknown server error"))

func send_player_registration(player_name: String) -> void:
	var data = {
		"action": "register",
		"name": player_name,
		"id": "XXXXX" # додаємо для валідації на сервері
	}
	
	var json_string = JSON.stringify(data) + "\n"
	auth_client.put_data(json_string.to_utf8_buffer())
	print("[NetworkManager] Registration sent on existing connection")


func connect_to_game_server() -> void:
	print("[NetworkManager] Connecting to game server...")
	
	var error = game_client.connect_to_host(SERVER_IP, GAME_PORT)
	if error != OK:
		print("[NetworkManager] ✗ Failed to connect to game server: ", error)
		connection_failed.emit("Failed to connect to game server")
		return
	
	await _wait_for_connection(game_client, 5.0)
	
	if game_client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		is_game_connected = true
		print("[NetworkManager] ✓ Connected to game server")
		game_server_connected.emit()
	else:
		print("[NetworkManager] ✗ Game server connection timeout")
		connection_failed.emit("Game server connection timeout")

func _check_game_messages() -> void:
	var status = game_client.get_status()
	
	if status != StreamPeerTCP.STATUS_CONNECTED:
		if is_game_connected:
			print("[NetworkManager] Lost game server connection")
		is_game_connected = false
		return
		
	var available = game_client.get_available_bytes()
	if available > 0:
		var raw_data = game_client.get_utf8_string(available)
		var messages = raw_data.split("\n", false) # Розділяємо пакети
		print("[NetworkManager] Game server message: ", raw_data)
		
		for msg in messages:
			var trimmed = msg.strip_edges()
			if trimmed.is_empty(): continue
			
			var json = JSON.new()
			
			if json.parse(trimmed) == OK:
				var response = json.data
				if response.get("action") == "room_list":
					room_list_received.emit(response.get("rooms", []))
				elif response.get("action") == "room_created":
					room_created.emit(response.get("room_id", ""))
				elif response.get("action") == "room_joined":
					room_joined.emit(response.get("room_id", ""))
				elif response.get("action") == "players_updated":
					var players_list = response.get("players", [])
					print("[NetworkManager] Players in room updated: ", players_list)
					players_updated.emit(players_list)
				elif response.get("action") == "set_ready":
					var player_id = response.get("player_id", "")
					print("[NetworkManager] readiness confirmed: " + player_id)
				elif response.get("action") == "set_not_ready":
					var player_id = response.get("player_id", "")
					print("[NetworkManager] unreadiness confirmed: " + player_id)
				elif response.get("action") == "set_hand_deck":
					sum_tracker_update.emit("")
					var data = response.get("data", {})
					var player_deck = data.get("cards", [])
					personal_deck_updated.emit(player_deck)
					var player_id = data.get("player_id", "")
					print("[NetworkManager] received cards for:", player_id )
				elif response.get("action","") == "players_ready":
					player_are_ready.emit(true)
					print("[NetworkManager] received players are ready to start")
				elif response.get("action","") == "players_not_ready":
					player_are_ready.emit(false)
					print("[NetworkManager] received players are not ready to start")
				elif response.get("action","") == "flag_player":
					print("[NetworkManager] Flaged ")
					set_flag_player.emit(true)
				elif response.get("action","") == "passive_player":
					print("[NetworkManager] move is over ")
					set_flag_player.emit(false)
				elif response.get("action","") == "played_cards":
					var card = response.get("card" , "")
					var sum_tracker = response.get("sum_tracker" , "")
					var p_id = response.get("player_played" , "")
					
					print("[NetworkManager] sum tracker update ")
					card_played_by_remote.emit(p_id, card, sum_tracker)
			else:
				print("[NetworkManager] ✗ Glued or broken package: ", trimmed)
	

func send_game_message(data: Dictionary) -> void:
	if not is_game_connected:
		print("[NetworkManager] Not connected to game server")
		return
		
	var json_string = JSON.stringify(data) + "\n"
	var bytes = json_string.to_utf8_buffer()
	game_client.put_data(bytes)
	print("[NetworkManager] Sent to game server: ", json_string)

func _wait_for_connection(client: StreamPeerTCP, timeout: float) -> void:
	var time_passed: float = 0.0
	while time_passed < timeout:
		client.poll()
		var current_status = client.get_status()
		
		if current_status == StreamPeerTCP.STATUS_CONNECTED:
			print("[NetworkManager] Connection established!")
			return
		
		if current_status == StreamPeerTCP.STATUS_ERROR or current_status == StreamPeerTCP.STATUS_NONE:
			print("[NetworkManager] Connection failed with status: ", current_status)
			return
		
		await get_tree().create_timer(0.1).timeout
		time_passed += 0.1
		print("[NetworkManager] Waiting... ", time_passed, "s / ", timeout, "s")
	
	print("[NetworkManager] Wait completed. Final status: ", client.get_status())

func disconnect_all() -> void:
	print("[NetworkManager] Disconnecting all...")
	if auth_client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		auth_client.disconnect_from_host()
	if game_client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		game_client.disconnect_from_host()
	is_authenticating = false
	is_game_connected = false
	

#connection completion
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Викликається, коли користувач натискає "X" або Alt+F4
		_handle_exit()

func _handle_exit() -> void:
	print("[NetworkManager] Game closing, informing server...")
	
	# Надсилаємо прощальне повідомлення
	var disconnect_msg = {
		"action": "disconnect",
		"player_id": PlayerData.player_id
	}
	
	# Використовуємо пряму відправку, щоб встигнути до закриття сокета
	if game_client.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		send_game_message(disconnect_msg)
		# Даємо мікро-паузу, щоб пакети встигли вилетіти в мережу
		game_client.poll() 
	
	disconnect_all()
	# Дозволяємо грі закритися
	get_tree().quit()

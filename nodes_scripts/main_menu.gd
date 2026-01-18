extends Control

#@onready var button_lobby = $Button_Lobby
@onready var lable_name_debug = $PanelContainer/Label_Name

@onready var room_list_container = $PanelContainer_rooms/Plane_VBoxContainer/Main_VBoxContainer/ScrollContainer/VBoxContainer
@onready var create_room_button = $VBoxContainer/Button_Create_Room

@onready var canva_room_layer = $CanvasLayer_create_room
@onready var line_room_edit = $CanvasLayer_create_room/VBoxContainer_room_name/LineEdit_room_name
@onready var confirm_room_create = $CanvasLayer_create_room/VBoxContainer_room_name/Button_confirm


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	canva_room_layer.visible = false
	
	print_debug("[Main Menu] Start!")
	
	var scene_name = get_tree().current_scene.name
	print("You are currently on stage: ", scene_name)
	
	#button_lobby.pressed.connect(_on_lobby_button_pressed)
	lable_name_debug.text = PlayerData.player_name
	
	create_room_button.pressed.connect(_on_create_room_button_pressed)
	confirm_room_create.pressed.connect(_on_confirm_room_button_pressed)
	
	if not NetworkManager.room_list_received.is_connected(_on_room_list_resceived):
		NetworkManager.room_list_received.connect(_on_room_list_resceived)
	
	NetworkManager.room_created.connect(_on_room_created)
	NetworkManager.room_joined.connect(_on_room_joined)
	
	print_debug("[Lobby] Requesting room list...")
	NetworkManager.send_game_message({
		"action":"get_rooms",
		"player_id": PlayerData.player_id
	})

func _on_room_list_resceived(rooms: Array):
	print("[Lobby] UI received rooms count: ", rooms.size()) # Дебаг
	for child in room_list_container.get_children():
		child.free()
	
	for room in rooms:
		var btn = Button.new()
		var r_name = room.get("name", "Unknown")
		var r_players:int = room.get("players", 0)
		var r_id = room.get("id", "")
		
		btn.text = r_name + " (" + str(r_players) + "/4)"
		btn.name = "Room_" + str(r_id) # Даємо унікальне ім'я вузлу
		
		btn.pressed.connect(func(): _join_room(r_id))
		room_list_container.add_child(btn)
		print("[Lobby] Added button for room: ", r_name)

func _on_room_joined(room_id: String) -> void:
	print("[Lobby] Successfully joined the room: ", room_id)
	get_tree().change_scene_to_file("res://nodes/node_3d.tscn")

func _join_room(room_id: String):
	NetworkManager.send_game_message({
		"action" : "join_room",
		"room_id":room_id,
	})

func _on_create_room_button_pressed() -> void:
	canva_room_layer.visible = true
	line_room_edit.text = ""
	line_room_edit.grab_focus()
	
	

func _on_confirm_room_button_pressed():
	var room_name = line_room_edit.text.strip_edges()
	
	if room_name == "":
		return
	NetworkManager.send_game_message({
		"action":"create_room",
		"owner": PlayerData.player_id,
		"name":room_name
	})
	canva_room_layer.visible = false
	

func _on_room_created(room_id: String) -> void:
	print("The room is created! Let's move on to the waiting...")
	get_tree().change_scene_to_file("res://nodes/node_3d.tscn")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

# res://scenes/SplashScreen.gd
extends Node

@onready var status_label = $StatusLabel  # Додай Label до сцениї
@onready var registration_gui = $RegistrationGui
@onready var loading_anim = $CanvasLayer/Control/CenterContainer/load

func _ready() -> void:
	loading_anim.play("default")
	# Підключаємося до сигналів NetworkManager
	NetworkManager.auth_completed.connect(_on_auth_completed)
	NetworkManager.game_server_connected.connect(_on_game_connected)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	
	# ПІДКУЛЮЧАЄМО СИГНАЛ ВІД ВАШОГО UI
	registration_gui.name_submitted.connect(_on_name_submitted)
	_prepare_debug_id()
	# Починаємо автентифікацію
	status_label.text = "Connecting to server..."
	NetworkManager.authenticate()


func stop_loading():
	# Коли сцена завантажена
	var tween = create_tween()
	# Плавно ховаємо значок
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free) # Видаляємо вузол після зникнення

func _prepare_debug_id() -> void:
	# OS.has_feature("editor") повертає true, тільки якщо ви запустили гру з Godot Editor
	if OS.has_feature("editor"):
	# Отримуємо ID процесу (він завжди унікальний для кожного вікна)
		var pid = OS.get_process_id()
	# Якщо ID вже завантажений з файлу, додаємо до нього суфікс PID
		if PlayerData.player_id != "":
			PlayerData.player_id += "_" + str(pid)
			print("[Debug] Modified ID for multi-instance: ", PlayerData.player_id)


func _on_auth_completed(success: bool, data: Dictionary) -> void:
	if success:
		status_label.text = "Authenticated! Connecting to game..."
		print("Player data: ", PlayerData.get_player_data())
	else:
		if data.get("status") == "id_failed" and data.get("action") == "request_name":
			status_label.text = "New player detected"
			registration_gui.show_registration()
		else:
			status_label.text = "Authentication failed!"
			await get_tree().create_timer(2.0).timeout
			get_tree().quit()

func _on_name_submitted(player_name: String) -> void:
	status_label.text = "Registering: " + player_name
	NetworkManager.send_player_registration(player_name)

func _on_game_connected() -> void:
	status_label.text = "Connected! Loading game..."
	await get_tree().create_timer(1.0).timeout
	# Переходимо до головного меню або гри
	get_tree().change_scene_to_file("res://nodes/main_menu.tscn")

func _on_connection_failed(reason: String) -> void:
	status_label.text = "Connection failed: " + reason
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()

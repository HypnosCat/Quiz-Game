extends Node

# === Singleton для зберігання даних гравця ===
# Цей скрипт існує протягом усього життя застосунку

var player_id: String = ""
var player_name: String = ""
var bullets: int = 0
var friends_list: Array[String] = []

const DEFAULT_ID: String = "XXXXX"
const FILE_PATH: String = "user://player_data/player_id.txt"


func _ready() -> void:
	load_player_id()

func load_player_id() -> void:
	if FileAccess.file_exists(FILE_PATH):
		var file = FileAccess.open(FILE_PATH, FileAccess.READ)
		if file:
			player_id = file.get_as_text().strip_edges()
			file.close()
			
			if player_id.is_empty():
				player_id = DEFAULT_ID
	else:
		player_id = DEFAULT_ID
		save_player_id()

func save_player_id() -> void:
	# Отримуємо шлях до папки з шляху до файлу
	var directory = FILE_PATH.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory):
		DirAccess.make_dir_recursive_absolute(directory)
	var file = FileAccess.open(FILE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(player_id)
		file.close()

func set_player_data(id: String, p_name: String, bullets_count: int, friends: Array) -> void:
	player_id = id
	player_name = p_name
	bullets = bullets_count
	friends_list.assign(friends)
	save_player_id()
	
func get_player_data() -> Dictionary:
	return {
		"id": player_id,
		"name": player_name,
		"bullets": bullets,
		"friends": friends_list
	}

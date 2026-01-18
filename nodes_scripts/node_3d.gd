extends Node3D

@onready var exit_button = $CanvasLayer/Button_Exit_Room
@onready var ready_button = $CanvasLayer/Button_Ready
@onready var hand_container = $CanvasLayer/HandContainer
@onready var sum_tracker_lable = $table/Node3D/Sum_Tracker_Lable

@export var local_player_scene: PackedScene = preload("res://nodes/LocalPlayer.tscn")
@export var remote_player_scene: PackedScene = preload("res://nodes/RemotePlayer.tscn")
@export var card_scene: PackedScene = preload("res://nodes/Card.tscn")


@export var circle_radius: float = 3
@export var local_offset: float = 0.1


var card_back_texture = preload("res://assets/skins/card_back.png")

var skin_textures = {
	"1": preload("res://assets/skins/character_1.png"),
	"2": preload("res://assets/skins/character_2.png"),
	"3": preload("res://assets/skins/character_3.png"),
	"4": preload("res://assets/skins/character_4.png"),
	"default": preload("res://assets/skins/default.png")
}

var hand_textures = {
	"1": preload("res://assets/skins/hands/hands_1.png"),#res://assets/skins/hands/hands_1.png
	"2": preload("res://assets/skins/hands/hands_1.png"),#
	"3": preload("res://assets/skins/hands/hands_1.png"),#s
	"4": preload("res://assets/skins/hands/hands_1.png"),#
	"default": preload("res://assets/skins/hands/hands_1.png")
}

var players_nodes = {}
var personal_deck: Array = []
var camera_initialized: bool = false

var is_player_ready: bool = false
var can_start_game: bool = false
var flag_player:bool = false

var sum_tween: Tween

var last_button_text:String = ""

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sum_tracker_lable.visible = false
	exit_button.pressed.connect(_on_exit_button_pressed)
	
	ready_button.pressed.connect(_on_ready_toggled)
	
	if not NetworkManager.players_updated.is_connected(_on_players_updated):
		NetworkManager.players_updated.connect(_on_players_updated)
	# Запит списку при вході
	NetworkManager.personal_deck_updated.connect(_on_personal_deck_updated)
	NetworkManager.player_are_ready.connect(_on_players_ready)
	NetworkManager.set_flag_player.connect(_on_player_flaged)
	NetworkManager.sum_tracker_update.connect(_on_sum_tracker_update)
	NetworkManager.card_played_by_remote.connect(_on_remote_card_played)
	
	_request_initial_list.call_deferred()

func _request_initial_list():
	print("[Room] Requesting initial players list...")
	NetworkManager.send_game_message({
		"action": "room_action",
		"game_action": "get_room_players"
	})

func _on_sum_tracker_update(sum_tracker:String):
	if sum_tween and sum_tween.is_running():
		sum_tween.kill()
	sum_tracker_lable.text = sum_tracker
	# 3. Створюємо новий Tween
	sum_tween = create_tween()
	# Скидаємо стан до видимого
	sum_tracker_lable.modulate.a = 1.0
	sum_tracker_lable.visible = true
	# Налаштовуємо логіку зникнення
	sum_tween.tween_interval(2.0) # Чекаємо 3 секунди
	sum_tween.tween_property(sum_tracker_lable, "modulate:a", 0.0, 0.5) # Зникаємо
	sum_tween.tween_callback(func(): sum_tracker_lable.visible = false)

func _on_exit_button_pressed():
	print("[Game] Leaving room...")
	NetworkManager.send_game_message({
		"action": "leave_room",
		"player_id": PlayerData.player_id
	})
	get_tree().change_scene_to_file("res://nodes/main_menu.tscn")

func  _on_ready_toggled():
	is_player_ready = !is_player_ready
	
	if !can_start_game:
		if is_player_ready:
			print("[Game] set ready...")
			NetworkManager.send_game_message({
				"action": "room_action",
				"game_action":"set_ready",
				"player_id": PlayerData.player_id
			})
			ready_button.text = "Not ready"
			last_button_text = ready_button.text
		else :
			print("[Game] set not ready...")
			NetworkManager.send_game_message({
				"action": "room_action",
				"game_action":"set_not_ready",
				"player_id": PlayerData.player_id
			})
			ready_button.text = "Ready"
			last_button_text = ready_button.text
	else :
		print("[Game] start_game")
		NetworkManager.send_game_message({
				"action": "room_action",
				"game_action":"init_game",
				"player_id": PlayerData.player_id
			})

func  _on_player_flaged(flag:bool):
	flag_player = flag 

func  _on_players_ready(can_start:bool):
	can_start_game = can_start
	print("[Room] Can start?asd: ", can_start_game)
	if can_start_game:
		ready_button.text = "Start"
	else :
		ready_button.text = last_button_text

func _on_players_updated(players_list: Array):
	print("[Room] RECEIVED UPDATE. Current list on server: ", players_list)
	print("[Room] Processing list: ", players_list)
	
	var current_ids = []
	for p in players_list:
		current_ids.append(str(p["id"]))
	
	# 1. ВИДАЛЕННЯ (хто вийшов)
	var ids_to_remove = []
	for id in players_nodes.keys():
		if id not in current_ids:
			if is_instance_valid(players_nodes[id]):
				players_nodes[id].queue_free()
			ids_to_remove.append(id)
	
	for id in ids_to_remove:
		players_nodes.erase(id)
		print("[Room] Cleanup player node: ", id)
	
	# 2. ОНОВЛЕННЯ ТА ДОДАВАННЯ
	var total = current_ids.size()
	
	var my_idx = 0
	for i in range(total):
		if str(players_list[i]["id"]) == str(PlayerData.player_id):
			my_idx = i
			break
	
	for i in range(total):
		var p_data = players_list[i]
		var p_id = str(p_data["id"])
		var p_name = str(p_data["name"])
		var p_skin_id = str(p_data.get("skin", "default"))
		
		var is_me = (p_id == str(PlayerData.player_id))
		var target_pos = _calculate_pos(i, total , is_me , my_idx)
		
		if is_me:
			target_pos += target_pos.normalized() * local_offset
		
		if players_nodes.has(p_id):
			# Просто рухаємо
			var node = players_nodes[p_id]
			node.position = target_pos
			var look_target = Vector3.ZERO
			look_target.y = node.position.y
			node.look_at(look_target, Vector3.UP)
		else:
			# Створюємо нового
			var p_node = local_player_scene.instantiate() if is_me else remote_player_scene.instantiate()
			add_child(p_node)
			p_node.position = target_pos
			var look_target = Vector3.ZERO
			look_target.y = p_node.position.y
			p_node.look_at(look_target, Vector3.UP)
			players_nodes[p_id] = p_node
			
			if is_me:
				_setup_camera.call_deferred(p_node) # Викликаємо після ініціалізації
			
			if not is_me:
				_set_player_visuals(p_node, p_skin_id, p_name)
				


func _set_player_visuals(node: Node3D, skin_id: String, player_name: String):
	# 1. Шукаємо спрайт і ставимо текстуру
	var sprite = node.find_child("CharacterSprite", true, false)
	if sprite and sprite is Sprite3D:
		if skin_textures.has(skin_id):
			sprite.texture = skin_textures[skin_id]
		else:
			sprite.texture = skin_textures["default"]
	
	var hands_sprite = node.find_child("HandsSprite", true, false)
	if hands_sprite and hands_sprite is Sprite3D:
		hands_sprite.texture = hand_textures.get(skin_id, hand_textures["default"])
		hands_sprite.visible = false
	
	# 2. Оновлюємо ім'я (ви вже маєте схожу функцію)
	var label = node.find_child("Top_Name_Label", true, false)
	if label:
		if label is Label3D: label.text = player_name
		elif label is Label: label.text = player_name

func _calculate_pos(index: int, total: int, is_me: bool, my_index: int) -> Vector3:
	# 1. Обчислюємо кут локального гравця (твоя позиція)
	var my_angle = my_index * (2.0 * PI / total)
	
	# 2. Базовий кут поточного об'єкта (гравця, якого малюємо)
	var angle = index * (2.0 * PI / total)
	
	if not is_me:
		# Центр опозиції — це кут РІВНО НАВПРОТИ тебе
		var target_center = my_angle + PI 
		
		# Коефіцієнт стиснення (чим менше, тим ближче вороги один до одного)
		# 0.625 стисне 72 градуси до 45 градусів
		var compression_factor = 0.625 
		
		# Обчислюємо найкоротшу різницю кутів між поточною позицією та центром опозиції
		var diff = wrapf(angle - target_center, -PI, PI)
		
		# Зміщуємо кут ближче до центру опозиції
		angle = target_center + (diff * compression_factor)
	
	return Vector3(cos(angle) * circle_radius, 1.0, sin(angle) * circle_radius)

func _setup_camera(node: Node3D):
	# Чекаємо один кадр, щоб Camera3D встигла "прокинутись" всередині instantiate
	await get_tree().process_frame
	var cam = node.find_child("Camera3D", true, false)
	if cam and cam is Camera3D:
		cam.make_current()
		camera_initialized = true
		print("[Room] Local camera FIXED and ACTIVE")

func _on_personal_deck_updated(deck_data: Array):
	personal_deck = deck_data
	var h_box = $CanvasLayer/HandContainer/HandContainer_H
	
	# 1. Очищуємо старі карти
	for child in h_box.get_children():
		child.queue_free()
	
	var placeholders = []
	for val in deck_data:
		var slot = Control.new()
		# Важливо: задаємо той самий розмір, що і у карти
		slot.custom_minimum_size = Vector2(150, 220) # Вкажіть ваші розміри
		h_box.add_child(slot)
		placeholders.append(slot)
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	# 2. Додаємо нові карти по одній з анімацією
	for i in range(deck_data.size()):
		var val = deck_data[i]
		var target_slot = placeholders[i]
		
		var card = card_scene.instantiate()
		# Додаємо карту НЕ в HBoxContainer, а як дитину Room або HandContainer,
		# щоб вона могла вільно рухатися глобально
		$CanvasLayer/HandContainer.add_child(card) 
		card.setup(str(val))
		
		# Запускаємо анімацію, передаючи їй слот-ціль
		_animate_card_to_slot(card, target_slot)
		
		await get_tree().create_timer(0.1).timeout
				
	for id in players_nodes:
		if id != str(PlayerData.player_id):
			# 1. Створюємо візуальні карти (наприклад, по 4 штуки)
			update_remote_player_hands(id, 4) 
			# 2. Робимо руки видимими
			var p_node = players_nodes[id]
			if is_instance_valid(p_node):
				var hands = p_node.find_child("HandsSprite", true, false)
				if hands:
					hands.visible = true

func update_remote_player_hands(player_id: String, cards_count: int):
	var p_node = players_nodes.get(str(player_id))
	if not is_instance_valid(p_node): return
	
	# Шукаємо якір всередині HandsSprite
	var anchor = p_node.find_child("CardsAnchor", true, false)
	
	# Якщо ще не створили якір в редакторі, можна створити його кодом:
	if not anchor:
		var hands = p_node.find_child("HandsSprite", true, false)
		if not hands: return
		anchor = Node3D.new()
		anchor.name = "CardsAnchor"
		hands.add_child(anchor)
		# Зміщуємо якір трохи вперед (Z), щоб карти були перед руками
		anchor.position = Vector3(0, 0, 0.1)

	# Очищення старих карт
	for child in anchor.get_children():
		child.queue_free()

	# ПАРАМЕТРИ ДУГИ
	var arc_radius: float = 2.0       # Радіус вигину
	var total_arc_angle: float = 55.0  # Загальний кут віяла
	var card_scale: float = 0.5       # Розмір карт
	
	for i in range(cards_count):
		var card_visual = Sprite3D.new()
		card_visual.texture = card_back_texture
		
		# ВИМИКАЄМО Billboard на самій карті
		# Карта буде нахилена локально, а HandsSprite розверне все віяло до камери
		card_visual.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		anchor.add_child(card_visual)
		
		var t = 0.5
		if cards_count > 1:
			t = float(i) / (cards_count - 1)
			
		var current_angle = lerp(-total_arc_angle / 2.0, total_arc_angle / 2.0, t)
		var rad = deg_to_rad(current_angle)
		
		# 1. Позиція по колу (X та Y)
		var x = sin(rad) * arc_radius
		var y = cos(rad) * arc_radius - arc_radius
		# 2. Невеликий відступ по Z для кожної карти, щоб не було мерехтіння
		var z = i * 0.001 
		
		card_visual.position = Vector3(x, y, z)
		
		# 3. Нахил карти (rotation.z) — тепер він БУДЕ працювати
		card_visual.rotation.z = -rad 
		
		card_visual.scale = Vector3(card_scale, card_scale, card_scale)
		
		# Опціонально: робимо верхні карти пріоритетнішими в рендері
		#card_visual.render_priority = i

func play_shoot_animation(player_id: String):
	var target_node = players_nodes.get(player_id)
	if target_node and is_instance_valid(target_node):
 		# Припустимо, у вас в сцені гравця є AnimationPlayer
		var anim = target_node.get_node("AnimationPlayer")
		anim.play("shoot")

func _on_remote_card_played(p_id: String, val: String, s_track: String):
	# 1. Оновлюємо текст суми (твій існуючий метод з Tween)
	_on_sum_tracker_update(s_track)
	# 2. Якщо походив не я (бо мої карти обробляються локально)
	if p_id != str(PlayerData.player_id):
	# Запускаємо анімацію видалення карти з рук опонента
		animate_remote_card_toss(p_id)
		print("Гравець ", p_id, " поклав карту: ", val)

func animate_remote_card_toss(player_id: String):
	var p_node = players_nodes.get(str(player_id))
	if not is_instance_valid(p_node): return
	
	# Тепер шукаємо карти саме в CardsAnchor
	var anchor = p_node.find_child("CardsAnchor", true, false)
	if not anchor or anchor.get_child_count() == 0: return
	
	# Беремо останню карту (це Sprite3D)
	var card_to_toss = anchor.get_child(anchor.get_child_count() - 1)
	
	# Важливо: зберігаємо глобальну позицію перед зміною ієрархії
	var start_pos = card_to_toss.global_position
	# Переносимо карту в корінь сцени, щоб вона не залежала від повороту гравця
	card_to_toss.top_level = true 
	card_to_toss.global_position = start_pos
	
	var tween = create_tween().set_parallel(true)
	
	# Анімація польоту до столу
	tween.tween_property(card_to_toss, "global_position", Vector3(0, 1.2, 0), 0.5)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		
	# Анімація зменшення
	tween.tween_property(card_to_toss, "scale", Vector3(0.1, 0.1, 0.1), 0.5)
	
	# ВИПРАВЛЕННЯ: Анімуємо modulate саме у Sprite3D
	if card_to_toss is Sprite3D:
		tween.tween_property(card_to_toss, "modulate:a", 0.0, 0.4)
	
	# Видаляємо після завершення
	tween.chain().tween_callback(card_to_toss.queue_free)

func _animate_card_to_slot(card: Control, slot: Control):
	# Вмикаємо top_level, щоб карта не залежала від позиції батька під час анімації
	card.top_level = true
	
	# Початкова позиція: нижче екрана, але по горизонталі там, де і слот
	var final_pos = slot.global_position
	var start_pos = final_pos + Vector2(0, 400)
	var peak_pos = final_pos + Vector2(0, -30)
	
	card.global_position = start_pos
	card.modulate.a = 0.0
	
	var tween = create_tween().set_parallel(true)
	
	# Прозорість
	tween.tween_property(card, "modulate:a", 1.0, 0.3)
	
	# Рух з підскоком
	var move_tween = create_tween()
	move_tween.tween_property(card, "global_position:y", peak_pos.y, 0.4)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(card, "global_position:y", final_pos.y, 0.2)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# По горизонталі рухаємо плавно до слота (на випадок зсувів)
	tween.tween_property(card, "global_position:x", final_pos.x, 0.4)

	# ПІСЛЯ завершення анімації:
	await move_tween.finished
	
	# Робимо карту частиною слота, щоб вона рухалася разом з ним надалі
	card.top_level = false
	# Переносимо карту всередину слота
	card.get_parent().remove_child(card)
	slot.add_child(card)
	card.position = Vector2.ZERO # Скидаємо локальну позицію

# Допоміжна функція: опускає всі карти, крім вибраної
func deselect_all_cards():
	for card in hand_container.get_children():
		card.deselect()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

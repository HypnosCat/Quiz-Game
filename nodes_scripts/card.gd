extends Control

@onready var texture_button = $TextureButton

var card_value: String = ""
var dragging: bool = false
var drag_start_pos: Vector2
var original_parent: Node

# Створюємо порожній вузол, який триматиме місце в HBoxContainer
var placeholder: Control 

func setup(value: String):
	card_value = value
	var path = "res://assets/cards/card_" + value + ".png"
	texture_button.texture_normal = load(path)

func _ready():
	texture_button.gui_input.connect(_on_gui_input)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _on_gui_input(event):
	if event is InputEventScreenTouch:
		var room_node = get_tree().current_scene 
		# Перевіряємо, чи є у вузла змінна flag_player і чи вона true
		if "flag_player" in room_node:
			if not room_node.flag_player:
				print("Зараз не твій хід (flag_player = false)")
				return # Перериваємо функцію, драг не почнеться
		if event.pressed:
			_start_drag()
		else:
			_stop_drag()
			
	if event is InputEventScreenDrag and dragging:
		global_position += event.relative

func _start_drag():
	dragging = true
	var current_global_pos = global_position
	top_level = true
	global_position = current_global_pos
	z_index = 100
	#modulate.a = 0.7

func _stop_drag():
	dragging = false
	if global_position.y < get_viewport_rect().size.y / 2:
		_play_card()
	else:
		_return_to_hand()

func _return_to_hand():
	var slot = get_parent()
	var tween = create_tween()
	# Повертаємося до глобальної позиції нашого слота
	tween.tween_property(self, "global_position", slot.global_position, 0.2)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	tween.finished.connect(func():
		top_level = false
		z_index = 0
		modulate.a = 1.0
		position = Vector2.ZERO # Скидаємо в нуль всередині слота
	)

func _play_card():
	print_debug("The card is played.: ", card_value)
	
	var slot = get_parent()
	
	if slot and slot is Control and slot != get_tree().current_scene:
		var tween = create_tween()
		
		tween.tween_property(slot, "custom_minimum_size:x", 0, 0.3)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		
		#tween.tween_property(self, "global_position:y", global_position.y - 200, 0.3)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
		
		tween.finished.connect(slot.queue_free)
	else:
		queue_free() # На випадок, якщо анімація ще не закінчилася
	
	NetworkManager.send_game_message({
		"action": "room_action",
		"game_action":"play_card",
		"played_card": card_value
	})

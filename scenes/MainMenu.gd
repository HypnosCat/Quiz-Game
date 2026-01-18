extends Node

@onready var button_lobby = $Bu

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print_debug("[Main menu] start!")
	# Можна також виводити значення змінних
	var scene_name = get_tree().current_scene.name
	print("You are currently on stage: ", scene_name)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

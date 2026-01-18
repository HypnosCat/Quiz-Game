extends CanvasLayer

signal name_submitted(player_name: String)

@onready var name_input = $Control/NameInput
@onready var submit_button = $Control/SubmitButton

func _ready():
	 # Приховуємо вікно при запуску
	hide()
	submit_button.pressed.connect(_on_submit_pressed)

func show_registration():
	show()
	name_input.grab_focus() # Ставимо курсор у поле

func _on_submit_pressed():
	var new_name = name_input.text.strip_edges()
	if new_name != "":
		name_submitted.emit(new_name)
		hide() # Приховуємо після відправки

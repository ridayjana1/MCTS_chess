extends CanvasLayer

func _ready() -> void:
	# Ensure the menu is visible and the game is unpaused
	show()
	get_tree().paused = false


func _on_return_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

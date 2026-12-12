extends Control

func _ready() -> void:
	# Quitting does nothing in a browser tab, so hide Exit in web builds.
	if OS.has_feature("web"):
		$MarginContainer/ExitBtn.hide()

func _on_new_game_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/GameScene.tscn")



func _on_continue_btn_pressed() -> void:
	pass # Replace with function body.



func _on_stats_btn_pressed() -> void:
	pass # Replace with function body.



func _on_options_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/OptionsScene.tscn")



func _on_exit_btn_pressed() -> void:
	get_tree().quit()
	

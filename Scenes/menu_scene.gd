extends Control

const FONT := preload("res://assets/fonts/PixelifySans-Bold.ttf")
var credits: Control = null

func _ready() -> void:
	# Quitting does nothing in a browser tab, so hide Exit in web builds.
	if OS.has_feature("web"):
		$MarginContainer/ExitBtn.hide()
	# No save system yet, so there is nothing to continue
	$Menu/ContinueBtn.hide()
	$Menu/StatsBtn.text = "Credits"
	$Menu/NewGameBtn.grab_focus()

func _on_new_game_btn_pressed() -> void:
	Globals.reset_run()
	get_tree().change_scene_to_file("res://Scenes/StorybookIntro.tscn")

func _on_continue_btn_pressed() -> void:
	pass

func _on_stats_btn_pressed() -> void:
	_toggle_credits()

func _on_options_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/OptionsScene.tscn")

func _on_exit_btn_pressed() -> void:
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if credits and event.is_pressed() and not event.is_echo():
		_toggle_credits()
		get_viewport().set_input_as_handled()

func _toggle_credits() -> void:
	if credits:
		credits.queue_free()
		credits = null
		return
	credits = ColorRect.new()
	credits.color = Color(1, 1, 1, 0.97)
	credits.set_anchors_preset(Control.PRESET_FULL_RECT)
	var l := Label.new()
	l.text = """ROGUE BISON
by Pixelated Intellects

Kamryn Tate: procedural generation, map design, assets, production
Xavier Njoku: database and systems
Yordanos Tessema: intro scene and Bison companion
Brandon Choi

Bison companion art by Kamryn Tate
Additional art from third-party asset packs (see assets/License.txt)
Music and sound effects: original chiptune made for this build

Made with Godot 4 at Howard University

Click or press any key to go back"""
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0, 0.227, 0.388))
	credits.add_child(l)
	credits.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _toggle_credits())
	add_child(credits)

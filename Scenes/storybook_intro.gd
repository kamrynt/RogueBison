extends Control  # The script is attached to the StorybookIntro (Control) node
## Story pages before the run. Any key / click advances, ESC skips, then the game starts.

const GAME_SCENE := "res://Scenes/GameScene.tscn"
const PAGE_TIME := 4.0

var pages = []
var current_index = 0
var timer := 0.0
var leaving := false

func _ready():
	pages = $PageContainer.get_children()
	for p in pages:
		p.modulate.a = 0
	var hint := Label.new()
	hint.text = "Any key: next page     ESC: skip"
	hint.add_theme_font_override("font", preload("res://assets/fonts/PixelifySans-Bold.ttf"))
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 6)
	hint.position = Vector2(20, 686)
	add_child(hint)
	show_next_page()

func _process(delta):
	timer += delta
	if timer >= PAGE_TIME:
		show_next_page()

func _input(event):
	if leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		_start_game()
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		show_next_page()

func show_next_page():
	timer = 0.0
	if current_index >= pages.size():
		_start_game()
		return
	if current_index > 0:
		create_tween().tween_property(pages[current_index - 1], "modulate:a", 0.0, 0.4)
	create_tween().tween_property(pages[current_index], "modulate:a", 1.0, 0.8)
	current_index += 1

func _start_game():
	if leaving:
		return
	leaving = true
	get_tree().change_scene_to_file(GAME_SCENE)

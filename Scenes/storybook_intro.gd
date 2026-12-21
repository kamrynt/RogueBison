extends Control  # The script is attached to the StorybookIntro (Control) node
## Story pages before the run, captioned from the design doc's "Real HU Showdown" plot.
## A key press finishes the line or turns the page, ESC skips, then the game starts.

const GAME_SCENE := "res://Scenes/GameScene.tscn"
const FONT := preload("res://assets/fonts/game_font.tres")
const CAPTIONS := [
	"Howard University. Peri got in, and her first semester starts now.",
	"Saying goodbye at home. \"Make us proud, and remember where you come from.\"",
	"Bison 101 orientation. The whole crowd is chanting: \"Welcome to the Real HU!\"",
	"Then Hampton crashes the party. \"Y'all can't be serious claiming to be the Real HU!\"",
	"They grab the MEAC trophy. \"If you're the real HU, come get it back!\"",
	"Nobody wants to go after them. \"That's the whole conference, Peri.\"",
	"Grandma doesn't hesitate. \"Then you go, baby. Start on the Yard.\"",
]
const TYPE_SPEED := 45.0  # characters per second
const HOLD_TIME := 3.5    # seconds a finished line stays before the page turns

var pages = []
var current_index = 0
var timer := 0.0
var leaving := false
var caption: Label

func _ready():
	pages = $PageContainer.get_children()
	for p in pages:
		p.modulate.a = 0
		# Every sketch sits on the paper panel, same size and place
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.position = Vector2(330, 48)
		p.size = Vector2(528, 506)
	caption = Label.new()
	caption.add_theme_font_override("font", FONT)
	caption.add_theme_font_size_override("font_size", 24)
	caption.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.position = Vector2(110, 604)
	caption.size = Vector2(980, 90)
	add_child(caption)
	var hint := Label.new()
	hint.text = "Any key: continue     ESC: skip"
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.7, 0.75, 0.9))
	hint.position = Vector2(930, 702)
	add_child(hint)
	show_next_page()

func _process(delta):
	if leaving or caption == null:
		return
	timer += delta
	var total := caption.text.length()
	caption.visible_characters = mini(total, int(timer * TYPE_SPEED))
	if timer >= total / TYPE_SPEED + HOLD_TIME:
		show_next_page()

func _input(event):
	if leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		_start_game()
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		if caption.visible_characters < caption.text.length() and caption.visible_characters >= 0:
			timer = caption.text.length() / TYPE_SPEED  # finish the line first
		else:
			show_next_page()

func show_next_page():
	timer = 0.0
	if current_index >= pages.size():
		_start_game()
		return
	if current_index > 0:
		create_tween().tween_property(pages[current_index - 1], "modulate:a", 0.0, 0.4)
	create_tween().tween_property(pages[current_index], "modulate:a", 1.0, 0.8)
	caption.text = CAPTIONS[current_index] if current_index < CAPTIONS.size() else ""
	caption.visible_characters = 0
	current_index += 1

func _start_game():
	if leaving:
		return
	leaving = true
	get_tree().change_scene_to_file(GAME_SCENE)

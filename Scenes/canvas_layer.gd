extends CanvasLayer
## In-game HUD: health bar, room status and controls hint.

@onready var player = %Character
@onready var health: HealthComponent = player.get_node("HealthComponent")
const FONT := preload("res://assets/fonts/PixelifySans-Bold.ttf")

var bar: ProgressBar
var hp_label: Label
var status: Label
var item_label: Label
var boss_bar: ProgressBar
var boss_name: Label

func _ready() -> void:
	# Old debug labels (movement/attack/health state) stay hidden
	for n in ["Label", "Label2", "Label3", "Label4"]:
		var l = get_node_or_null(n)
		if l: l.hide()

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0.1, 0.2, 0.75)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(16, 12)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var name_l := _label("PERI", 20)
	row.add_child(name_l)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(220, 22)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.15, 0.2)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.898, 0.098, 0.216)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	hp_label = _label("", 18)
	row.add_child(hp_label)

	status = _label("", 20)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.position = Vector2(400, 18)
	status.size = Vector2(780, 30)
	add_child(status)

	item_label = _label("", 18)
	item_label.position = Vector2(16, 60)
	add_child(item_label)

	var hint := _label("WASD move   ARROWS shoot   Q Bison   E door/item   ESC pause", 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 690)
	hint.size = Vector2(1200, 24)
	hint.modulate = Color(1, 1, 1, 0.75)
	add_child(hint)

	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.position = Vector2(300, 640)
	boss_bar.size = Vector2(600, 18)
	var bfill := fill.duplicate()
	bfill.bg_color = Color(0.55, 0.2, 0.75)
	boss_bar.add_theme_stylebox_override("background", bg)
	boss_bar.add_theme_stylebox_override("fill", bfill)
	boss_bar.hide()
	add_child(boss_bar)
	boss_name = _label("THE HAMPTON PIRATE", 18)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.position = Vector2(300, 612)
	boss_name.size = Vector2(600, 24)
	boss_name.hide()
	add_child(boss_name)

	Globals.room_status.connect(func(t): status.text = t)
	Globals.hoverItem.connect(_on_hover_item)

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0.1, 0.2))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _process(_delta: float) -> void:
	bar.max_value = health.MAX_HEALTH
	bar.value = max(health.health, 0)
	hp_label.text = "%d / %d" % [max(health.health, 0), health.MAX_HEALTH]
	var boss = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_boss and e.health > 0:
			boss = e
	boss_bar.visible = boss != null
	boss_name.visible = boss != null
	if boss:
		boss_name.text = boss.boss_name.to_upper()
		boss_bar.max_value = boss.max_health
		boss_bar.value = boss.health

func _on_hover_item(item) -> void:
	item_label.text = "" if item == null else "Press E to pick up: %s" % item.itemName

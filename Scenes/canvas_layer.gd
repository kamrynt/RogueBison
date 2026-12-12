extends CanvasLayer
## In-game HUD: heart health, boss bar, minimap, room status and controls hint.

@onready var player = %Character
@onready var health: HealthComponent = player.get_node("HealthComponent")
const FONT := preload("res://assets/fonts/PixelifySans-Bold.ttf")
const HEARTS := preload("res://assets/hud/health.png")          # full, full, half (44px each)
const BOSS_FRAME := preload("res://assets/hud/bosshealthbar.png") # 724x87 gold frame
const HP_PER_HEART := 20.0
const GOLD := Color(1, 0.84, 0.35)

var heart_box: HBoxContainer
var hearts: Array[TextureRect] = []
var status: Label
var item_label: Label
var stage_label: Label
var boss_root: Control
var boss_fill: ColorRect
var boss_name: Label
var minimap: Control

func _ready() -> void:
	for n in ["Label", "Label2", "Label3", "Label4"]:
		var l = get_node_or_null(n)
		if l: l.hide()

	# Dark plates so HUD stays readable over busy back walls
	for rect in [Rect2(8, 6, 248, 72), Rect2(1032, 6, 160, 122)]:
		var plate := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.04, 0.1, 0.72)
		sb.set_corner_radius_all(8)
		plate.add_theme_stylebox_override("panel", sb)
		plate.position = rect.position
		plate.size = rect.size
		add_child(plate)
	# Hearts (top left)
	heart_box = HBoxContainer.new()
	heart_box.position = Vector2(18, 14)
	heart_box.add_theme_constant_override("separation", 2)
	add_child(heart_box)
	for i in int(ceil(health.MAX_HEALTH / HP_PER_HEART)):
		var t := TextureRect.new()
		t.texture = _heart_frame(0)
		t.custom_minimum_size = Vector2(44, 36)
		t.stretch_mode = TextureRect.STRETCH_KEEP
		heart_box.add_child(t)
		hearts.append(t)
	stage_label = _label("Stage %d · %s" % [Globals.stage, Globals.current_stage()["title"]], 16)
	stage_label.position = Vector2(20, 54)
	stage_label.add_theme_color_override("font_color", GOLD)
	add_child(stage_label)

	status = _label("", 20)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.position = Vector2(300, 100)
	status.size = Vector2(600, 30)
	add_child(status)

	item_label = _label("", 18)
	item_label.position = Vector2(20, 78)
	add_child(item_label)

	var hint := _label("WASD move   ARROWS shoot   Q Bison   E door/item   ESC pause", 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 694)
	hint.size = Vector2(1200, 24)
	hint.modulate = Color(1, 1, 1, 0.7)
	add_child(hint)

	# Ornate boss bar (top centre)
	boss_root = Control.new()
	boss_root.position = Vector2(310, 8)
	boss_root.scale = Vector2(0.8, 0.8)
	add_child(boss_root)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.05, 0.08, 0.9)
	bg.position = Vector2(70, 33)
	bg.size = Vector2(584, 23)
	boss_root.add_child(bg)
	boss_fill = ColorRect.new()
	boss_fill.color = Color(0.86, 0.12, 0.22)
	boss_fill.position = bg.position
	boss_fill.size = bg.size
	boss_root.add_child(boss_fill)
	var frame := TextureRect.new()
	frame.texture = BOSS_FRAME
	boss_root.add_child(frame)
	boss_name = _label("", 22)
	boss_name.add_theme_color_override("font_color", GOLD)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.position = Vector2(0, 76)
	boss_name.size = Vector2(724, 30)
	boss_root.add_child(boss_name)
	boss_root.hide()

	# Minimap (top right)
	minimap = Control.new()
	minimap.position = Vector2(1040, 12)
	minimap.size = Vector2(144, 110)
	minimap.draw.connect(_draw_minimap)
	add_child(minimap)

	Globals.room_status.connect(_on_status)
	Globals.hoverItem.connect(_on_hover_item)

func _heart_frame(i: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = HEARTS
	a.region = Rect2(i * 44, 0, 44, 36)
	return a

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0.1, 0.2))
	l.add_theme_constant_override("outline_size", 6)
	return l

var _status_tween: Tween
func _on_status(t: String) -> void:
	status.text = t
	status.modulate.a = 1.0
	if _status_tween: _status_tween.kill()
	_status_tween = create_tween()
	_status_tween.tween_interval(3.5)
	_status_tween.tween_property(status, "modulate:a", 0.0, 0.6)

func _process(_delta: float) -> void:
	var need := int(ceil(health.MAX_HEALTH / HP_PER_HEART))
	while hearts.size() < need:
		var t := TextureRect.new()
		t.custom_minimum_size = Vector2(44, 36)
		t.stretch_mode = TextureRect.STRETCH_KEEP
		heart_box.add_child(t)
		hearts.append(t)
	var hp: float = max(health.health, 0.0)
	for i in hearts.size():
		var amount := clampf(hp - i * HP_PER_HEART, 0.0, HP_PER_HEART)
		var h := hearts[i]
		if amount >= HP_PER_HEART * 0.75:
			h.texture = _heart_frame(0); h.modulate = Color.WHITE
		elif amount > 0.0:
			h.texture = _heart_frame(2); h.modulate = Color.WHITE
		else:
			h.texture = _heart_frame(0); h.modulate = Color(0.15, 0.15, 0.2, 0.8)

	var boss = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_boss and is_instance_valid(e) and e.is_inside_tree():
			boss = e
	boss_root.visible = boss != null and boss.health > 0
	if boss_root.visible:
		boss_name.text = boss.boss_name
		boss_fill.size.x = 584.0 * clampf(boss.health / boss.max_health, 0.0, 1.0)
	minimap.queue_redraw()

func _draw_minimap() -> void:
	var game = get_parent()
	if game == null or not ("mapGenerator" in game):
		return
	var sm = game.mapGenerator
	if sm.rooms.is_empty() or sm.currentRoom == null:
		return
	var cell := Vector2(16, 12)
	var cur: Vector2 = sm.currentRoom.coordinate
	var center := minimap.size / 2
	minimap.draw_rect(Rect2(Vector2.ZERO, minimap.size), Color(0.05, 0.07, 0.15, 0.7))
	for key in sm.rooms:
		var r = sm.rooms[key]
		var known: bool = r.visited
		if not known:
			# show unvisited rooms next to visited ones as outlines
			for d in Globals.DIRECTIONS:
				var n = sm.rooms.get(str(r.coordinate.x - Globals.DX[d]) + "," + str(r.coordinate.y - Globals.DY[d]))
				if n and n.visited and (n.value & d) != 0:
					known = true
		if not known:
			continue
		var pos: Vector2 = center + (r.coordinate - cur) * (cell + Vector2(3, 3)) - cell / 2
		if not Rect2(Vector2.ZERO, minimap.size).encloses(Rect2(pos, cell)):
			continue
		var col := Color(0.35, 0.37, 0.45)
		if r == sm.currentRoom:
			col = Color(1, 1, 1)
		elif r.visited:
			col = Color(0.65, 0.68, 0.78)
		minimap.draw_rect(Rect2(pos, cell), col)
		if not r.visited:
			minimap.draw_rect(Rect2(pos, cell), Color(0.1, 0.1, 0.15), true)
			minimap.draw_rect(Rect2(pos, cell), Color(0.6, 0.6, 0.7), false, 1.0)
		if r.kind == "boss":
			minimap.draw_rect(Rect2(pos + Vector2(5, 3), Vector2(6, 6)), Color(0.9, 0.15, 0.2))
		elif r.kind == "reward":
			minimap.draw_rect(Rect2(pos + Vector2(6, 4), Vector2(4, 4)), GOLD)

var popup: PanelContainer
func _on_hover_item(item) -> void:
	if popup and is_instance_valid(popup):
		popup.queue_free()
		popup = null
	if item == null:
		return
	popup = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.16, 0.92)
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	popup.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	popup.add_child(box)
	var t := _label(item.itemName, 26)
	t.add_theme_color_override("font_color", GOLD)
	box.add_child(t)
	var desc: String = item.get("description") if item.get("description") else ""
	if desc != "":
		var dl := _label(desc, 18)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(420, 0)
		box.add_child(dl)
	var k := _label("Press E to take it", 16)
	k.modulate = Color(1, 1, 1, 0.75)
	box.add_child(k)
	popup.position = Vector2(370, 500)
	add_child(popup)

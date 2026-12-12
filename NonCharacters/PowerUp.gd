extends Area2D
class_name PowerUp
## A pickup that shows what it does before you take it. Press E (interact) to take it.

const KINDS := {
	"pencils": {"name": "Rapid-Fire Pencils", "description": "Shoot much faster. Each shot does a little less damage.",
		"icon": preload("res://assets/Items/16x16 RPG Item Pack/Item__32.png"), "scale": 3.0},
	"hornet_bow": {"name": "Hornet Bow", "description": "Golden arrows that hit twice as hard. Fires a bit slower.",
		"icon": preload("res://assets/hud/hornetingame.png"), "scale": 0.6},
	"plate": {"name": "Grandma's Plate", "description": "A home-cooked meal from Grandma. Refills all your hearts.",
		"icon": preload("res://assets/hud/Hornet.png"), "scale": 0.0},
	"pride": {"name": "Bison Pride", "description": "Adds one extra heart to your max health (and fills it).",
		"icon": preload("res://assets/hud/health.png"), "scale": 1.4},
}

var kind := "pencils"
var itemName := ""
var description := ""
var player_near := false

func _ready() -> void:
	var cfg: Dictionary = KINDS[kind]
	itemName = cfg["name"]
	description = cfg["description"]
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 46
	shape.shape = c
	add_child(shape)
	# Pedestal glow
	var glow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2.from_angle(TAU * i / 20) * Vector2(34, 14) + Vector2(0, 22))
	glow.polygon = pts
	glow.color = Color(1, 0.85, 0.3, 0.45)
	add_child(glow)
	var icon := Sprite2D.new()
	if kind == "plate":
		icon.texture = _plate_texture()
		icon.scale = Vector2(3, 3)
	elif kind == "pride":
		var at := AtlasTexture.new()
		at.atlas = cfg["icon"]
		at.region = Rect2(0, 0, 44, 36)
		icon.texture = at
		icon.scale = Vector2(1.2, 1.2)
	else:
		icon.texture = cfg["icon"]
		icon.scale = Vector2.ONE * cfg["scale"]
	add_child(icon)
	var t := icon.create_tween().set_loops()
	t.tween_property(icon, "position:y", -8.0, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(icon, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(b: Node) -> void:
	if b.is_in_group("player"):
		player_near = true
		get_node("/root/Globals").hoverItem.emit(self)

func _on_exit(b: Node) -> void:
	if b.is_in_group("player"):
		player_near = false
		get_node("/root/Globals").hoverItem.emit(null)

func _plate_texture() -> ImageTexture:
	# small original pixel plate of food
	var img := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 16:
			var d := Vector2(x - 7.5, (y - 6.0) * 1.35).length()
			if d < 7.5:
				img.set_pixel(x, y, Color(0.95, 0.95, 0.95) if d > 5.5 else (Color(0.85, 0.55, 0.2) if x < 8 else Color(0.3, 0.7, 0.25)))
	return ImageTexture.create_from_image(img)

func _process(_delta: float) -> void:
	if player_near and Input.is_action_just_pressed("interact"):
		var p = get_tree().get_first_node_in_group("player")
		if p and p.has_method("apply_powerup"):
			p.apply_powerup(kind)
			get_node("/root/Globals").hoverItem.emit(null)
			get_node("/root/Globals").room_status.emit("%s: %s" % [itemName, description])
			get_node("/root/Sfx").play("summon")
			queue_free()

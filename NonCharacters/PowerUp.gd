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
	"jacket": {"name": "Homecoming Jacket", "description": "Peri moves 12% faster. Stacks.",
		"icon": preload("res://assets/items/jacket.png"), "scale": 2.6},
	"hoodie": {"name": "Mecca Hoodie", "description": "+1 heart, and you blink longer after a hit. Stacks.",
		"icon": preload("res://assets/items/hoodie.png"), "scale": 2.6},
	"speaker": {"name": "Yardfest Speaker", "description": "Your shots hit 25% harder. Stacks.",
		"icon": preload("res://assets/items/speaker.png"), "scale": 2.6},
	"coffee": {"name": "Library Coffee", "description": "Shoot 20% faster. Stacks.",
		"icon": preload("res://assets/items/coffee.png"), "scale": 2.6},
	"lanyard": {"name": "Bison Lanyard", "description": "Enemies drop coins more often, and bosses pay more. Stacks.",
		"icon": preload("res://assets/items/lanyard.png"), "scale": 2.6},
	"bison_fighter": {"name": "Bison: Fighter Training", "description": "Your Bison becomes a fighter: harder horn and kick hits, and Q sends it straight into the fight.",
		"icon": preload("res://assets/items/bison_fighter.png"), "scale": 2.6},
	"bison_healer": {"name": "Bison: Healer Training", "description": "Your Bison becomes a healer: it heals more and comes on its own when your health is low.",
		"icon": preload("res://assets/items/bison_healer.png"), "scale": 2.6},
	"bison_train": {"name": "Bison Training", "description": "Level up your Bison's specialty.",
		"icon": preload("res://assets/items/bison_fighter.png"), "scale": 2.6},
}
## Items that stack (Isaac-style passives); the shop and reward rooms pick from these
const PASSIVES := ["jacket", "hoodie", "speaker", "coffee", "lanyard", "pride"]

var kind := "pencils"
var itemName := ""
var description := ""
var player_near := false
## Coins needed to take it (0 = free). Shop items show a price tag.
var price := 0

func _ready() -> void:
	var cfg: Dictionary = KINDS[kind]
	itemName = cfg["name"]
	description = cfg["description"]
	if kind == "bison_train":
		var G = get_node("/root/Globals")
		itemName = "Bison %s Training Lv %d" % [G.bison_path.capitalize(), G.bison_level + 1]
		description = "Your Bison gets stronger at its specialty. Level %d of 3." % (G.bison_level + 1)
		cfg = cfg.duplicate()
		cfg["icon"] = preload("res://assets/items/bison_healer.png") if G.bison_path == "healer" else cfg["icon"]
	if price > 0:
		var tag := Label.new()
		tag.text = "%d" % price
		tag.add_theme_font_override("font", preload("res://assets/fonts/game_font.tres"))
		tag.add_theme_font_size_override("font_size", 20)
		tag.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		tag.add_theme_color_override("font_outline_color", Color.BLACK)
		tag.add_theme_constant_override("outline_size", 6)
		tag.position = Vector2(-4, 30)
		add_child(tag)
		var coin := Sprite2D.new()
		coin.texture = preload("res://assets/items/coin.png")
		coin.position = Vector2(-16, 44)
		add_child(coin)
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
		var G = get_node("/root/Globals")
		if price > 0 and G.coins < price:
			G.room_status.emit("Not enough coins (%d needed, you have %d)" % [price, G.coins])
			return
		var p = get_tree().get_first_node_in_group("player")
		if p and p.has_method("apply_powerup"):
			if price > 0:
				G.add_coins(-price)
				get_node("/root/Sfx").play("buy")
			if kind.begins_with("bison_"):
				for other in get_tree().get_nodes_in_group("bison_offer"):
					if other != self: other.queue_free()
			p.apply_powerup(kind)
			get_node("/root/Globals").hoverItem.emit(null)
			get_node("/root/Globals").room_status.emit("%s: %s" % [itemName, description])
			get_node("/root/Sfx").play("summon")
			queue_free()

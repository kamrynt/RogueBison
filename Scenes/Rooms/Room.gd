extends Node2D
class_name Room

#@onready var enemy = load("res://Characters/enemies/robot.tscn")
@onready var main = get_tree().get_root().get_node("Main2D")

enum DoorEnum {NoDoor, NormalDoor, BossDoor, HiddenDoor}
var value: int
var coordinate: Vector2 = Vector2(0,0)

var entered: bool = false
var lastDir
var monsters = []
var cleared : bool = false
var kind := "normal"  # "spawn", "normal", "reward", "boss" (set by StageManager)

const ENEMY_SCENE := preload("res://Characters/enemies/enemy.tscn")
const BOSSES := {
	"bison": {"name": "The Howard Bison", "sheet": preload("res://assets/boss/bison_run.png"),
		"frame": Vector2(248, 161), "frames": 8, "fps": 12, "scale": 0.75, "style": "stampede",
		"health": 700.0, "speed": 85.0, "cooldown": 2.4, "faces_left": true,
		"taunts": ["Prove you belong on the Yard.", "Not bad, freshman!", "Okay, okay... you've got heart."]},
	"bulldog": {"name": "The SC State Bulldog", "texture": preload("res://assets/boss/sc_bulldog.png"),
		"scale": 0.38, "style": "bulldog", "health": 1400.0, "speed": 95.0, "cooldown": 1.8, "faces_left": true,
		"taunts": ["This is MY court.", "Full-court press!", "Grrr... you're not leaving!"]},
	"spartan": {"name": "The Norfolk State Spartan", "texture": preload("res://assets/boss/norfolk_spartan.png"),
		"scale": 0.55, "style": "spartan", "health": 1700.0, "speed": 80.0, "cooldown": 1.6, "faces_left": true,
		"taunts": ["This field is a battlefield.", "Shields up!", "Spartans never kneel... almost."]},
	"pirate": {"name": "The Hampton Pirate", "sheet": preload("res://assets/boss/hampton_pirate_walk.png"),
		"frame": Vector2(229, 182), "frames": 15, "fps": 12, "scale": 0.9, "style": "spread",
		"health": 900.0, "speed": 70.0, "cooldown": 1.4, "faces_left": true,
		"taunts": ["Real HU? Y'all still living off old stories.", "Crew! All hands!", "Alright, alright... you earned it."]},
	"bear": {"name": "The Morgan State Bear", "sheet": preload("res://assets/boss/morgan_bear_run.png"),
		"frame": Vector2(215, 196), "frames": 12, "fps": 14, "scale": 0.8, "style": "charge",
		"health": 1100.0, "speed": 80.0, "cooldown": 2.2, "faces_left": true,
		"taunts": ["Morgan doesn't back down.", "Here comes the charge!", "One more round..."]},
	"eagle": {"name": "The NC Central Eagle", "sheet": preload("res://assets/boss/eagle_fly.png"),
		"frame": Vector2(202, 182), "frames": 8, "fps": 10, "scale": 0.8, "style": "ring",
		"health": 1300.0, "speed": 110.0, "cooldown": 1.6, "faces_left": false, "flying": true, "projectile": "feather",
		"taunts": ["Up here, freshman!", "Feathers everywhere!", "The Eagle doesn't fall..."]},
	"hornet": {"name": "The Yellow Hornet", "sheet": preload("res://assets/boss/yellow_hornet_fly.png"),
		"frame": Vector2(194, 217), "frames": 16, "fps": 20, "scale": 0.7, "style": "hornet",
		"health": 1500.0, "speed": 130.0, "cooldown": 1.1, "faces_left": true,
		"taunts": ["Buzz off, Bison.", "Swarm!", "Still stinging!"]},
}
# Mascot minions for each stage (art reused from the boss sheets, drawn smaller)
const MINIONS := {
	"pigeon": {"sheet": preload("res://assets/boss/eagle_fly.png"), "frame": Vector2(202, 182), "frames": 8, "scale": 0.26,
		"health": 25.0, "speed": 110.0, "projectile": "", "melee": true, "cooldown": 1.0, "faces_left": false, "flying": true,
		"tint": Color(2.4, 2.4, 2.6)},
	"pup": {"texture": preload("res://assets/boss/sc_bulldog.png"), "scale": 0.13,
		"health": 60.0, "speed": 175.0, "projectile": "", "melee": true, "cooldown": 1.0, "faces_left": true},
	"hoplite": {"texture": preload("res://assets/boss/norfolk_spartan.png"), "scale": 0.17,
		"health": 75.0, "speed": 90.0, "projectile": "spear", "melee": false, "cooldown": 2.0, "faces_left": true},
	"crow": {"sheet": preload("res://assets/boss/eagle_fly.png"), "frame": Vector2(202, 182), "frames": 8, "scale": 0.32,
		"health": 40.0, "speed": 120.0, "projectile": "feather", "melee": false, "cooldown": 2.0, "faces_left": false, "flying": true},
	"cub": {"sheet": preload("res://assets/boss/morgan_bear_run.png"), "frame": Vector2(215, 196), "frames": 12, "scale": 0.32,
		"health": 55.0, "speed": 165.0, "projectile": "", "melee": true, "cooldown": 1.0, "faces_left": true},
	"wasp": {"sheet": preload("res://assets/boss/yellow_hornet_fly.png"), "frame": Vector2(194, 217), "frames": 16, "scale": 0.24,
		"health": 35.0, "speed": 150.0, "projectile": "sting", "melee": false, "cooldown": 1.4, "faces_left": true},
	"deckhand": {"texture": preload("res://assets/boss/deckhand.png"), "scale": 0.75,
		"health": 70.0, "speed": 95.0, "projectile": "bomb", "melee": false, "cooldown": 2.4, "faces_left": false},
}

static func make_sprite(cfg: Dictionary) -> Node2D:
	if cfg.has("texture"):
		var sp := Sprite2D.new()
		sp.texture = cfg["texture"]
		sp.scale = Vector2.ONE * cfg["scale"]
		sp.name = "Sprite2D"
		if cfg.has("tint"): sp.modulate = cfg["tint"]
		# little bob so single-frame art feels alive
		var t := sp.create_tween().set_loops()
		t.tween_property(sp, "position:y", -3.0, 0.3)
		t.tween_property(sp, "position:y", 0.0, 0.3)
		return sp
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", cfg.get("fps", 12))
	var fsize: Vector2 = cfg["frame"]
	for i in cfg["frames"]:
		var at := AtlasTexture.new()
		at.atlas = cfg["sheet"]
		at.region = Rect2(i * fsize.x, 0, fsize.x, fsize.y)
		frames.add_frame("walk", at)
	var anim := AnimatedSprite2D.new()
	anim.name = "Sprite2D"
	anim.sprite_frames = frames
	anim.scale = Vector2.ONE * cfg["scale"]
	anim.play("walk")
	if cfg.has("tint"): anim.modulate = cfg["tint"]
	return anim

# Playable area inside a room, in room-local pixels
const SPAWN_AREA := Rect2(160, 220, 880, 380)
# Called when the node enters the scene tree for the first time.
const DOOR_ARROW := preload("res://assets/rooms/door_arrow.png")
const BARRICADE := preload("res://assets/rooms/barricade.png")
var door_arrows: Array[Sprite2D] = []

func _add_door_markers() -> void:
	# Arrows on doors you can use (red = locked, green = open); barricades on fake doors
	var is_code_room := has_method("_init") and get("background") != null
	for pair in [["TopBox", Globals.N, PI], ["BottomBox", Globals.S, 0.0], ["LeftBox", Globals.W, PI / 2], ["RightBox", Globals.E, -PI / 2]]:
		var box: Area2D = get_node_or_null(pair[0])
		if box == null:
			continue
		var dir: int = pair[1]
		var out := Vector2.from_angle(pair[2] + PI / 2)  # direction the door leads
		if (value & dir) != 0:
			var a := Sprite2D.new()
			a.texture = DOOR_ARROW
			a.rotation = pair[2]
			a.position = box.position - out * 46
			a.z_index = 5
			a.modulate = Color(1, 0.3, 0.3)
			add_child(a)
			door_arrows.append(a)
			var t := a.create_tween().set_loops()
			t.tween_property(a, "position", a.position + out * 10, 0.5)
			t.tween_property(a, "position", a.position, 0.5)
		elif not is_code_room:
			var b := Sprite2D.new()
			b.texture = BARRICADE
			b.z_index = 4
			if dir == Globals.N:
				b.position = Vector2(box.position.x, box.position.y - 42)
				b.scale = Vector2(1.0, 1.5)
			elif dir == Globals.S:
				b.position = box.position + Vector2(0, -4)
			else:
				b.position = box.position
				b.rotation = PI / 2
			add_child(b)

func _ready() -> void:
	_add_door_markers()
	# Some rooms (Stage 2 and 3) were built without door signals; wire any missing ones here
	for pair in [["TopBox", Globals.N], ["BottomBox", Globals.S], ["LeftBox", Globals.W], ["RightBox", Globals.E]]:
		var box: Area2D = get_node_or_null(pair[0])
		if box == null:
			continue
		var dir: int = pair[1]
		if box.body_entered.get_connections().is_empty():
			box.body_entered.connect(func(b): handleDoorBodyEntered(dir, b))
		if box.body_exited.get_connections().is_empty():
			box.body_exited.connect(func(b): handleDoorBodyExited(b))

#func spawnMonsters(target):
	#if main != null and !cleared:
		#for i in range(10):
			#var instance: NPCCharacterBase = enemy.instantiate()
			#instance.set_target(target)
			#instance.global_position = Vector2(randi_range(150, 300),randi_range(150, 300)) + global_position
			#main.add_child.call_deferred(instance)
			#monsters.append(instance)
func destroyMonsters():
	for monster in monsters:
		if is_instance_valid(monster):
			monster.queue_free()
	monsters.clear()

func aliveMonsters() -> int:
	var n := 0
	for m in monsters:
		if is_instance_valid(m) and m.health > 0:
			n += 1
	return n

func _spawnPoint(target: Node2D) -> Vector2:
	var p := Vector2.ZERO
	var blockers: Array = get("obstacles") if get("obstacles") != null else []
	for i in 30:
		p = global_position + SPAWN_AREA.position + Vector2(randf() * SPAWN_AREA.size.x, randf() * SPAWN_AREA.size.y)
		var blocked := false
		for r in blockers:
			if r.grow(40).has_point(p - global_position):
				blocked = true
		if not blocked and (target == null or p.distance_to(target.global_position) > 300):
			break
	return p

func _spawnEnemy(target: Node2D) -> Node2D:
	var e = ENEMY_SCENE.instantiate()
	var cfg: Dictionary = MINIONS.get(Globals.current_stage().get("minion", ""), {})
	if not cfg.is_empty():
		var old = e.get_node("Sprite2D")
		e.remove_child(old)
		old.free()
		var spr := make_sprite(cfg)
		spr.position = Vector2(25, 25)
		e.add_child(spr)
		e.max_health = cfg["health"]
		e.chase_speed = cfg["speed"]
		e.melee = cfg["melee"]
		e.projectile_kind = cfg["projectile"]
		e.attack_cooldown = cfg["cooldown"]
		e.faces_left = cfg["faces_left"]
		e.flying = cfg.get("flying", false)
	e.position = _spawnPoint(target) - global_position  # local: set before add_child
	add_child(e)
	monsters.append(e)
	return e

func _spawnBoss() -> void:
	var cfg: Dictionary = BOSSES.get(Globals.current_stage()["boss"], BOSSES["pirate"])
	var boss = ENEMY_SCENE.instantiate()
	boss.is_boss = true
	boss.boss_style = cfg["style"]
	boss.boss_name = cfg["name"]
	boss.faces_left = cfg["faces_left"]
	boss.max_health = cfg["health"]
	boss.chase_speed = cfg["speed"]
	boss.attack_cooldown = cfg["cooldown"]
	boss.contact_damage = 20.0
	boss.flying = cfg.get("flying", false)
	if cfg.has("projectile"):
		boss.projectile_kind = cfg["projectile"]
	boss.position = Vector2(560, 300)
	# Swap the robot sprite for the mascot
	var old = boss.get_node("Sprite2D")
	boss.remove_child(old)
	old.free()
	var anim := make_sprite(cfg)
	anim.position = Vector2(25, 0)
	boss.add_child(anim)
	boss.taunts = cfg.get("taunts", [])
	var shape := RectangleShape2D.new()
	shape.size = Vector2(110, 120)
	var col: CollisionShape2D = boss.get_node("CollisionShape2D")
	col.shape = shape
	col.position = Vector2(25, 10)
	add_child(boss)
	monsters.append(boss)
	Globals.room_status.emit("BOSS: " + cfg["name"])


func spawnMonsters(target: Node2D) -> void:
	match kind:
		"normal":
			# A few more enemies per room as the stages go on
			for i in randi_range(3, 4 + Globals.stage / 3):
				_spawnEnemy(target)
		"boss":
			_spawnBoss()
			var crew := 3 if Globals.current_stage()["boss"] == "pirate" else 2
			for i in crew:
				_spawnEnemy(target)
		"reward":
			cleared = true
			if not _reward_given:
				_reward_given = true
				var pu := PowerUp.new()
				var pool := ["pencils", "hornet_bow", "plate"] + PowerUp.PASSIVES
				pool.erase(Globals.weapon_kind)
				var hc = target.get_node_or_null("HealthComponent") if target else null
				if hc and hc.health < hc.MAX_HEALTH * 0.5:
					pool = ["plate", "plate", "pride"]
				pu.kind = pool.pick_random()
				pu.position = Vector2(600, 400)
				add_child(pu)
				Globals.room_status.emit("A power-up! Walk up to it to see what it does")
		"spawn":
			cleared = true
			if Globals.stage >= 2 and not _reward_given:
				_reward_given = true
				_build_cstore()
		_:
			cleared = true

## The C-store (design doc): a shop and the Bison upgrade station, in the first room of every stage after the Yard
func _build_cstore() -> void:
	var counter := Sprite2D.new()
	counter.texture = preload("res://assets/items/cstore.png")
	counter.position = Vector2(600, 262)
	counter.z_index = 1
	add_child(counter)
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(260, 70)
	c.shape = r
	c.position = Vector2(600, 282)
	body.add_child(c)
	add_child(body)
	# Three random goods, priced
	var pool: Array = PowerUp.PASSIVES.duplicate() + ["plate"]
	pool.shuffle()
	var prices := {"plate": 4, "pride": 10, "hoodie": 9}
	for i in 3:
		var pu := PowerUp.new()
		pu.kind = pool[i]
		pu.price = prices.get(pool[i], 7)
		pu.position = Vector2(440 + i * 160, 380)
		add_child(pu)
	# Bison upgrade station: pick a path once, then train it up to level 3
	if Globals.has_bison:
		if Globals.bison_path == "":
			for spec in [["bison_fighter", 300], ["bison_healer", 900]]:
				var b := PowerUp.new()
				b.kind = spec[0]
				b.price = 6
				b.position = Vector2(spec[1], 520)
				b.add_to_group("bison_offer")
				add_child(b)
		elif Globals.bison_level < 3:
			var b := PowerUp.new()
			b.kind = "bison_train"
			b.price = 6 + 4 * Globals.bison_level
			b.position = Vector2(900, 520)
			add_child(b)
	Globals.room_status.emit("Welcome to the C-store! You have %d coins" % Globals.coins)

func getDirCoords(dir):
	match dir:
		Globals.N:
			return get_node("TopBox").global_position
		Globals.E:
			return get_node("RightBox").global_position
		Globals.S:
			return get_node("BottomBox").global_position
		Globals.W:
			return get_node("LeftBox").global_position

# Called every frame. 'delta' is the elapsed time since the previous frame.
var _reinforce_timer := 0.0
var _reward_given := false

func _process(delta: float) -> void:
	# The Hampton Pirate keeps calling in his crew while he's standing
	if active and kind == "boss" and not cleared and Globals.current_stage()["boss"] == "pirate":
		_reinforce_timer += delta
		if _reinforce_timer > 11.0:
			_reinforce_timer = 0.0
			var boss_up := false
			var crew := 0
			for m in monsters:
				if is_instance_valid(m) and m.health > 0:
					if m.is_boss: boss_up = true
					else: crew += 1
			if boss_up and crew < 4:
				var p = get_tree().get_first_node_in_group("player")
				for i in 2:
					_spawnEnemy(p)
				Globals.room_status.emit("The Hampton Pirate calls in his crew!")
	for a in door_arrows:
		a.modulate = Color(0.3, 1, 0.5) if cleared else Color(1, 0.3, 0.3)
	if active and not cleared and aliveMonsters() == 0:
		cleared = true
		monsters.clear()
		Globals.rooms_cleared += 1
		if kind == "normal" and randf() < 0.5:
			Coin.drop(self, Vector2(600, 420), 1 + int(randf() < 0.3))
		if kind != "boss":
			Sfx.play("clear")
			Globals.room_status.emit("Room clear! Walk to a door and press E")
	if entered and cleared and Input.is_action_pressed("interact"):
		entered = false
		Globals.change_rooms.emit(lastDir)

var active := false
var visited := false

func setInactive():
	active = false
	destroyMonsters()
	var cam = get_node("Camera2D")
	cam.enabled = false

func setActive(target):
	active = true
	visited = true
	if not cleared:
		spawnMonsters(target)
		if kind == "normal":
			Globals.room_status.emit("Clear the room to unlock the doors")
	elif kind != "boss":
		Globals.room_status.emit("Walk to a door and press E")
	var cam = get_node("Camera2D")
	cam.enabled = true
	cam.make_current()

func handleDoorBodyEntered(dir, body):
	#Globals.entered_door_area.emit(dir,body)
	if body is PlayerCharacterBase and (dir & value) != 0:
		entered = true
		lastDir = dir
		if not cleared:
			Globals.room_status.emit("Doors are locked until the room is clear")
		
func handleDoorBodyExited( body):
	if body is PlayerCharacterBase:
		entered = false

func _on_top_box_body_entered(body: Node2D) -> void:
	handleDoorBodyEntered(Globals.N, body)
func _on_bottom_box_body_entered(body: Node2D) -> void:
	handleDoorBodyEntered(Globals.S, body)
func _on_left_box_body_entered(body: Node2D) -> void:
	handleDoorBodyEntered(Globals.W, body)
func _on_left_box_2_body_entered(body: Node2D) -> void:
	handleDoorBodyEntered(Globals.E, body)
func _on_top_box_body_exited(body: Node2D) -> void:
	handleDoorBodyExited(body)
func _on_bottom_box_body_exited(body: Node2D) -> void:
	handleDoorBodyExited(body)
func _on_left_box_body_exited(body: Node2D) -> void:
	handleDoorBodyExited(body)
func _on_left_box_2_body_exited(body: Node2D) -> void:
	handleDoorBodyExited(body)

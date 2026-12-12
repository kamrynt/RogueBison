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
const BOSS_TEXTURE := preload("res://assets/boss/hampton_pirate_walk.png")
# Playable area inside a room, in room-local pixels
const SPAWN_AREA := Rect2(160, 220, 880, 380)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# spawns monsters
	pass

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
	for i in 20:
		p = global_position + SPAWN_AREA.position + Vector2(randf() * SPAWN_AREA.size.x, randf() * SPAWN_AREA.size.y)
		if target == null or p.distance_to(target.global_position) > 300:
			break
	return p

func _spawnEnemy(target: Node2D) -> Node2D:
	var e = ENEMY_SCENE.instantiate()
	e.global_position = _spawnPoint(target)
	add_child(e)
	monsters.append(e)
	return e

func _spawnBoss() -> void:
	var boss = ENEMY_SCENE.instantiate()
	boss.is_boss = true
	boss.max_health = 900.0
	boss.chase_speed = 70.0
	boss.attack_cooldown = 1.4
	boss.contact_damage = 20.0
	boss.global_position = global_position + Vector2(560, 300)
	# Swap the robot sprite for the Hampton Pirate
	var old = boss.get_node("Sprite2D")
	boss.remove_child(old)
	old.free()
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 12)
	for i in 15:
		var at := AtlasTexture.new()
		at.atlas = BOSS_TEXTURE
		at.region = Rect2(i * 229, 0, 229, 182)
		frames.add_frame("walk", at)
	var anim := AnimatedSprite2D.new()
	anim.name = "Sprite2D"
	anim.sprite_frames = frames
	anim.position = Vector2(25, 0)
	anim.scale = Vector2(0.9, 0.9)
	anim.play("walk")
	boss.add_child(anim)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(110, 120)
	var col: CollisionShape2D = boss.get_node("CollisionShape2D")
	col.shape = shape
	col.position = Vector2(25, 10)
	add_child(boss)
	monsters.append(boss)
	Globals.room_status.emit("BOSS: The Hampton Pirate")

func spawnMonsters(target: Node2D) -> void:
	match kind:
		"normal":
			for i in randi_range(3, 5):
				_spawnEnemy(target)
		"boss":
			_spawnBoss()
			for i in 2:
				_spawnEnemy(target)
		_:
			cleared = true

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
func _process(delta: float) -> void:
	if active and not cleared and aliveMonsters() == 0:
		cleared = true
		monsters.clear()
		Sfx.play("clear")
		Globals.room_status.emit("Room clear! Walk to a door and press Enter")
	if entered and cleared and Input.is_action_pressed("ui_accept"):
		entered = false
		Globals.change_rooms.emit(lastDir)

var active := false

func setInactive():
	active = false
	destroyMonsters()
	var cam = get_node("Camera2D")
	cam.enabled = false

func setActive(target):
	active = true
	if not cleared:
		spawnMonsters(target)
		if kind == "normal":
			Globals.room_status.emit("Clear the room to unlock the doors")
	elif kind != "boss":
		Globals.room_status.emit("Walk to a door and press Enter")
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

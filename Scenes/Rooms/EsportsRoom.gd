extends Room
## Art room (Yard, Arena, Field, Esports, Auditorium): built in code from a pre-drawn background.

@export var background: Texture2D
## Height of the back wall in pixels (floor starts below it)
@export var wall_top := 132.0
## Extra solid furniture (room-local rects), e.g. auditorium seating
@export var obstacles: Array[Rect2] = []
const DOOR_GLOW := Color(0.25, 0.9, 1.0, 0.85)

func _init() -> void:
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position = Vector2(600, 360)
	cam.enabled = false
	add_child(cam)
	# Door trigger areas, same names and spots as the hand-built rooms
	for spec in [["TopBox", Vector2(600, 152)], ["BottomBox", Vector2(600, 676)], ["LeftBox", Vector2(48, 380)], ["RightBox", Vector2(1152, 380)]]:
		var a := Area2D.new()
		a.name = spec[0]
		a.position = spec[1]
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(90, 50)
		c.shape = r
		a.add_child(c)
		add_child(a)

func _ready() -> void:
	# Outer walls and furniture (physics layer 3 = world)
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	walls.collision_layer = 4
	walls.collision_mask = 0
	for rect in [Rect2(0, 0, 1200, wall_top), Rect2(0, 700, 1200, 40), Rect2(-20, 0, 44, 720), Rect2(1176, 0, 44, 720)] + obstacles:
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = rect.size
		c.shape = r
		c.position = rect.position + rect.size / 2
		walls.add_child(c)
	add_child(walls)
	$TopBox.position.y = wall_top + 20
	var bg := Sprite2D.new()
	bg.texture = background
	bg.centered = false
	bg.z_index = -10
	add_child(bg)
	# Show a glowing doorway only where this room actually has a door
	for spec in [[Globals.N, Rect2(565, wall_top - 48, 70, 48)], [Globals.S, Rect2(565, 696, 70, 12)], [Globals.W, Rect2(12, 345, 12, 70)], [Globals.E, Rect2(1176, 345, 12, 70)]]:
		if (value & spec[0]) == 0:
			continue
		var door := ColorRect.new()
		door.color = DOOR_GLOW
		door.position = spec[1].position
		door.size = spec[1].size
		door.z_index = -9
		add_child(door)
		var t := door.create_tween().set_loops()
		t.tween_property(door, "modulate:a", 0.45, 0.8)
		t.tween_property(door, "modulate:a", 1.0, 0.8)
	super._ready()

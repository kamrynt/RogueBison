extends Area2D
class_name Coin
## A coin that pops out of a defeated enemy or a cleared room. Touch it to collect it.

const TEX := preload("res://assets/items/coin.png")
var value := 1
var _vel := Vector2.ZERO
var _age := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	z_index = 3
	var c := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 18
	c.shape = shape
	add_child(c)
	var s := Sprite2D.new()
	s.texture = TEX
	s.scale = Vector2(1.6, 1.6)
	add_child(s)
	_vel = Vector2.from_angle(randf() * TAU) * randf_range(80, 170)
	body_entered.connect(_on_body)

func _physics_process(delta: float) -> void:
	_age += delta
	position += _vel * delta
	_vel = _vel.move_toward(Vector2.ZERO, 400 * delta)
	# Gentle magnet once Peri is close
	var p = get_tree().get_first_node_in_group("player")
	if p and _age > 0.4:
		var to: Vector2 = p.global_position + Vector2(-10, -25) - global_position
		if to.length() < 110:
			global_position += to.normalized() * 260 * delta

func _on_body(b: Node) -> void:
	if _age < 0.25 or not b.is_in_group("player"):
		return
	get_node("/root/Globals").add_coins(value)
	get_node("/root/Sfx").play("coin")
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(self, "position:y", position.y - 24, 0.18)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	t.tween_callback(queue_free)

static func drop(parent: Node, local_pos: Vector2, n: int) -> void:
	for i in n:
		var c := Coin.new()
		c.position = local_pos
		parent.call_deferred("add_child", c)

extends Area2D
## Enemy projectile.

@export var speed := 260.0
@export var direction: Vector2 = Vector2.ZERO
@export var damage := 10.0
@export var shooter_type := "enemy"  # or "player"
var kind := "orb"  # "orb", "feather", "sting", "bomb"
const FEATHER := preload("res://assets/fx/feather.png")
const BOMB := preload("res://assets/fx/bomb.png")
var _age := 0.0

func _ready() -> void:
	var spr: Sprite2D = get_node_or_null("Sprite2D")
	match kind:
		"feather":
			if spr:
				spr.texture = FEATHER
				spr.scale = Vector2(0.8, 0.8)
			rotation = direction.angle() + 0.65  # vane tip leads
			speed = 300.0
			damage = 6.0  # birds throw three at a time
		"spear":
			if spr:
				spr.scale = Vector2(3.0, 0.6)
				spr.modulate = Color(1.0, 0.8, 0.3)
			rotation = direction.angle()
			speed = 340.0
		"sting":
			if spr: spr.modulate = Color(1, 0.9, 0.2)
			speed = 380.0
		"bomb":
			if spr:
				spr.texture = BOMB
				spr.scale = Vector2(0.4, 0.4)
			speed = 200.0
	collision_layer = 0
	collision_mask = (1 | 4) if shooter_type == "enemy" else (2 | 4)
	if kind == "feather":
		collision_mask = 1  # feathers fly over desks
		z_index = 6
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	get_tree().create_timer(4.0).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	_age += delta
	if kind == "bomb":
		# Bombs roll to a stop, blink, then blow up around where they land
		var spd: float = max(speed * (1.0 - _age / 0.9), 0.0)
		position += direction.normalized() * spd * delta
		var spr: Sprite2D = get_node_or_null("Sprite2D")
		if spr and _age > 0.9:
			spr.modulate = Color(3, 1, 1) if int(_age * 10) % 2 == 0 else Color.WHITE
		if _age > 1.5:
			_explode()
		return
	position += direction.normalized() * speed * delta

func _explode() -> void:
	set_physics_process(false)
	var p = get_tree().get_first_node_in_group("player")
	if p and p.global_position.distance_to(global_position) < 85.0 and p.has_method("apply_damage"):
		p.apply_damage(damage * 1.5)
	Sfx.play("enemy_die")
	var boom := CPUParticles2D.new()
	boom.one_shot = true
	boom.emitting = true
	boom.amount = 28
	boom.lifetime = 0.45
	boom.explosiveness = 1.0
	boom.spread = 180.0
	boom.initial_velocity_min = 120.0
	boom.initial_velocity_max = 260.0
	boom.gravity = Vector2.ZERO
	boom.scale_amount_min = 3.0
	boom.scale_amount_max = 7.0
	boom.color = Color(1, 0.55, 0.15)
	boom.global_position = global_position + Vector2(16, 16)
	get_parent().add_child(boom)
	get_tree().create_timer(0.8).timeout.connect(boom.queue_free)
	queue_free()

func _on_body_entered(body: Node) -> void:
	var target_group := "player" if shooter_type == "enemy" else "enemies"
	if kind == "bomb":
		if body.is_in_group(target_group):
			_explode()
		return
	if body.is_in_group(target_group):
		if body.has_method("apply_damage"):
			body.apply_damage(damage)
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()

extends Area2D
## Enemy projectile.

@export var speed := 260.0
@export var direction: Vector2 = Vector2.ZERO
@export var damage := 10.0
@export var shooter_type := "enemy"  # or "player"

func _ready() -> void:
	collision_layer = 0
	collision_mask = (1 | 4) if shooter_type == "enemy" else (2 | 4)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	get_tree().create_timer(4.0).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	position += direction.normalized() * speed * delta

func _on_body_entered(body: Node) -> void:
	var target_group := "player" if shooter_type == "enemy" else "enemies"
	if body.is_in_group(target_group):
		if body.has_method("apply_damage"):
			body.apply_damage(damage)
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()

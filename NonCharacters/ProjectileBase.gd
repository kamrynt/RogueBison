extends Area2D
## Player projectile. AttackComponent sets dir / spawnPos / spawnRot / damage.

@export var speed := 520.0
@export var direction: Vector2 = Vector2.ZERO
@export var damage := 20.0
@export var shooter_type := "player"  # or "enemy"
@export var lifetime := 1.1

var dir: float = 0.0
var spawnPos = null
var spawnRot: float = 0.0
var enabled := true

func _ready() -> void:
	if spawnPos != null:
		global_position = spawnPos
		direction = Vector2.from_angle(dir)
	# Layers: 1 player, 2 enemy, 3 world
	collision_layer = 0
	collision_mask = (2 | 4) if shooter_type == "player" else (1 | 4)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	if enabled:
		position += direction.normalized() * speed * delta

func _on_body_entered(body: Node) -> void:
	var target_group := "enemies" if shooter_type == "player" else "player"
	if body.is_in_group(target_group):
		if body.has_method("apply_damage"):
			body.apply_damage(damage)
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()

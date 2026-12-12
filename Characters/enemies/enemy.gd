extends CharacterBody2D

signal died(enemy)

@export var speed := 50.0
@export var chase_speed := 140.0
@export var vision_range := 320.0
@export var attack_cooldown := 1.6
@export var projectile_speed := 260.0
@export var max_health := 60.0
@export var contact_damage := 10.0
@export var is_boss := false
@export var boss_style := "spread"  # "spread" (pirate), "charge" (bear), "ring" (eagle)
@export var boss_name := "Boss"
@export var faces_left := true
var charge_time := 0.0
var charge_dir := Vector2.ZERO

var health: float
var player: Node2D
var can_attack := false

@onready var projectile_scene := preload("res://NonCharacters/projectile.tscn")
@onready var attack_timer := Timer.new()
var sprite: Node2D

func _ready() -> void:
	sprite = get_node_or_null("Sprite2D")
	health = max_health
	set_random_direction()
	player = get_tree().get_root().get_node_or_null("Main2D/Character")
	add_to_group("enemies")

	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = true
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_child(attack_timer)
	# Short grace period after spawning so the player isn't hit instantly
	attack_timer.start(randf_range(0.8, 1.6))

	# Fade in
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)

func _physics_process(delta: float) -> void:
	if not (player and is_instance_valid(player)):
		return
	var distance = global_position.distance_to(player.global_position)

	if distance <= vision_range or is_boss:
		var to_player = (player.global_position - $CollisionShape2D.global_position).normalized()
		# Keep a little distance instead of standing on top of the player
		var keep_away := 70.0 if not is_boss else 140.0
		velocity = to_player * chase_speed if distance > keep_away else -to_player * speed
		if charge_time > 0.0:
			charge_time -= delta
			velocity = charge_dir * 520.0
		elif is_boss and boss_style == "ring":
			# Circle the player instead of walking straight at them
			velocity = to_player.orthogonal() * chase_speed + to_player * (chase_speed * 0.5 if distance > 260 else -chase_speed * 0.5)
		if can_attack:
			if not is_boss:
				shoot_projectile(to_player)
			elif boss_style == "charge":
				boss_charge(to_player)
			elif boss_style == "ring":
				shoot_ring()
			elif boss_style == "hornet":
				hornet_attack(to_player)
			else:
				shoot_spread(to_player)
	else:
		velocity = velocity.normalized() * speed

	if sprite is AnimatedSprite2D and abs(velocity.x) > 1.0:
		sprite.flip_h = (velocity.x > 0) == faces_left

	var collision = move_and_collide(velocity * delta)
	# Stay inside the room (some rooms have no wall collision)
	var room = get_parent()
	if room is Node2D:
		var area := Rect2(room.global_position + Vector2(70, 140), Vector2(1020, 480))
		global_position = global_position.clamp(area.position, area.end)
	if collision:
		var other = collision.get_collider()
		if other and other.is_in_group("player") and other.has_method("apply_damage"):
			other.apply_damage(contact_damage)
		elif distance > vision_range:
			set_random_direction()

func set_random_direction() -> void:
	var angle = randf_range(0, TAU)
	velocity = Vector2(cos(angle), sin(angle))

func _fire(direction: Vector2) -> void:
	var bullet = projectile_scene.instantiate()
	bullet.global_position = $CollisionShape2D.global_position - Vector2(17, 17)
	bullet.direction = direction
	bullet.speed = projectile_speed
	bullet.shooter_type = "enemy"
	get_parent().add_child(bullet)

func shoot_projectile(direction: Vector2) -> void:
	can_attack = false
	attack_timer.start(attack_cooldown)
	_fire(direction)

func shoot_spread(direction: Vector2) -> void:
	can_attack = false
	# Phase 2 below half health: faster, wider volleys
	var enraged := health < max_health * 0.5
	attack_timer.start(attack_cooldown * (0.6 if enraged else 1.0))
	var count := 7 if enraged else 5
	var spread := 0.9 if enraged else 0.6
	for i in count:
		var t := float(i) / float(count - 1) - 0.5
		_fire(direction.rotated(t * spread))

func boss_charge(direction: Vector2) -> void:
	# Bear: wind up, then charge across the room, then a short shot burst
	can_attack = false
	var enraged := health < max_health * 0.5
	attack_timer.start(attack_cooldown * (0.65 if enraged else 1.0))
	if sprite:
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(1.6, 0.6, 0.6), 0.25)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or health <= 0:
		return
	charge_dir = direction
	charge_time = 0.7
	for i in (5 if enraged else 3):
		_fire(direction.rotated(randf_range(-0.5, 0.5)))

var hornet_turn := 0
func hornet_attack(direction: Vector2) -> void:
	# Yellow Hornet: alternates a stinger burst with a dive, faster when hurt
	hornet_turn += 1
	if hornet_turn % 3 == 0:
		boss_charge(direction)
		return
	can_attack = false
	var enraged := health < max_health * 0.5
	attack_timer.start(attack_cooldown * (0.6 if enraged else 1.0))
	for i in (5 if enraged else 3):
		if not is_inside_tree() or health <= 0:
			return
		var to_p = (player.global_position - $CollisionShape2D.global_position).normalized() if is_instance_valid(player) else direction
		_fire(to_p)
		await get_tree().create_timer(0.12).timeout

func shoot_ring() -> void:
	# Eagle: rings of feathers, denser below half health
	can_attack = false
	var enraged := health < max_health * 0.5
	attack_timer.start(attack_cooldown * (0.7 if enraged else 1.0))
	var count := 16 if enraged else 10
	var offset := randf() * TAU
	for i in count:
		_fire(Vector2.from_angle(offset + TAU * i / count))

func _on_attack_timer_timeout() -> void:
	can_attack = true

func apply_damage(amount: float) -> void:
	if health <= 0:
		return
	health -= amount
	Sfx.play("hit")
	_spark()
	if sprite:
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(3, 3, 3), 0.05)
		t.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	if health <= 0:
		_die()

func _die() -> void:
	if is_boss:
		# Bosses kneel and wait for Peri's choice (see game_scene: finish off or spare)
		set_physics_process(false)
		attack_timer.stop()
		$CollisionShape2D.set_deferred("disabled", true)
		if sprite:
			sprite.modulate = Color(0.6, 0.6, 0.7)
			if sprite is AnimatedSprite2D:
				sprite.speed_scale = 0.3
		Sfx.play("hit")
		Globals.boss_defeated.emit(self)
		return
	_vanish("enemy_die")

func finish_off() -> void:
	_vanish("boss_die")

func spare() -> void:
	died.emit(self)
	var t := create_tween()
	t.tween_property(self, "position", position + Vector2(0, -80), 0.8)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.8)
	t.tween_callback(queue_free)

func _vanish(sound: String) -> void:
	Sfx.play(sound)
	died.emit(self)
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(self, "scale", scale * 1.4, 0.15)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	t.tween_callback(queue_free)

func _on_wander_timer_timeout() -> void:
	if player and is_instance_valid(player) and global_position.distance_to(player.global_position) > vision_range:
		set_random_direction()


func _spark() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 180.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = Color(1, 0.85, 0.3)
	p.position = $CollisionShape2D.position
	add_child(p)
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)

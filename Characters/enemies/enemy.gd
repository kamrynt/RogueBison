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
@export var melee := false
@export var projectile_kind := "orb"  # "orb", "feather", "sting", "bomb"
@export var boss_style := "spread"  # "spread" (pirate), "charge" (bear), "ring" (eagle)
@export var boss_name := "Boss"
@export var faces_left := true
## Birds fly over desks and turn to face Peri (their sprite is drawn from above, beak up)
@export var flying := false
## Boss lines shown in a speech bubble: [fight start, phase 2, phase 3]
var taunts: Array = []
## Bosses have 3 phases (design doc R-2.8): 100-66%, 66-33%, below 33%
var phase := 1
var knock := Vector2.ZERO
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
	if flying:
		collision_mask &= ~4  # fly over furniture; the room bounds still keep them inside

	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = true
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_child(attack_timer)
	# Short grace period after spawning so the player isn't hit instantly
	attack_timer.start(randf_range(0.8, 1.6))

	# Fade in
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	if is_boss and not taunts.is_empty():
		get_tree().create_timer(0.9).timeout.connect(func(): if is_inside_tree(): say(taunts[0]))

var detour_time := 0.0
var detour_dir := Vector2.ZERO
var last_pos := Vector2.ZERO
var stuck_time := 0.0
var strafe_sign := 1.0

func _center() -> Vector2:
	return $CollisionShape2D.global_position

func _physics_process(delta: float) -> void:
	if not (player and is_instance_valid(player)):
		return
	var to_player: Vector2 = (player.global_position - _center())
	var distance := to_player.length()
	to_player = to_player.normalized()

	# Everyone in the room engages Peri (rooms are one screen), keeping some spacing
	var keep_away := (60.0 if melee else 170.0) if not is_boss else 150.0
	if distance > keep_away:
		velocity = to_player * chase_speed
	else:
		# strafe around Peri instead of parking in one spot
		velocity = to_player.orthogonal() * strafe_sign * chase_speed * 0.6 - to_player * speed * 0.3
	if randf() < 0.005:
		strafe_sign = -strafe_sign

	if charge_time > 0.0:
		charge_time -= delta
		velocity = charge_dir * 520.0
	elif is_boss and boss_style == "ring":
		velocity = to_player.orthogonal() * chase_speed + to_player * (chase_speed * 0.5 if distance > 260 else -chase_speed * 0.5)

	# Detour around furniture when stuck
	if detour_time > 0.0:
		detour_time -= delta
		velocity = detour_dir * max(chase_speed, 100.0)

	if can_attack and charge_time <= 0.0:
		if not is_boss:
			if not melee:
				shoot_projectile(to_player)
		elif boss_style == "charge":
			boss_charge(to_player)
		elif boss_style == "ring":
			shoot_ring()
		elif boss_style == "hornet":
			hornet_attack(to_player)
		elif boss_style == "stampede":
			stampede(to_player)
		elif boss_style == "bulldog":
			bulldog_attack(to_player)
		elif boss_style == "spartan":
			spartan_attack(to_player)
		else:
			shoot_spread(to_player)

	if flying and sprite:
		sprite.rotation = lerp_angle(sprite.rotation, to_player.angle() + PI / 2, min(1.0, 10.0 * delta))
	elif sprite is AnimatedSprite2D and abs(velocity.x) > 1.0:
		sprite.flip_h = (velocity.x > 0) == faces_left
	elif sprite is Sprite2D and abs(velocity.x) > 1.0:
		sprite.flip_h = (velocity.x > 0) == faces_left

	if knock.length() > 5.0:
		velocity += knock
		knock = knock.move_toward(Vector2.ZERO, 2400.0 * delta)
	move_and_slide()
	for i in get_slide_collision_count():
		var other = get_slide_collision(i).get_collider()
		if other and other.is_in_group("player") and other.has_method("apply_damage"):
			other.apply_damage(contact_damage)

	# Stay inside the room, and bounce back in from the edges
	var room = get_parent()
	if room is Node2D:
		var area := Rect2(room.global_position + Vector2(70, 150), Vector2(1020, 470))
		var clamped := global_position.clamp(area.position, area.end)
		if clamped != global_position:
			global_position = clamped
			_start_detour((area.get_center() - global_position).normalized())

	# Stuck check: barely moved while trying to move
	if velocity.length() > 20.0 and global_position.distance_to(last_pos) < 0.5:
		stuck_time += delta
		if stuck_time > 0.25:
			_start_detour(to_player.orthogonal() * (1.0 if randf() < 0.5 else -1.0))
	else:
		stuck_time = 0.0
	last_pos = global_position

func _start_detour(dir: Vector2) -> void:
	detour_dir = dir.rotated(randf_range(-0.4, 0.4))
	detour_time = randf_range(0.4, 0.8)
	stuck_time = 0.0
	charge_time = 0.0

func set_random_direction() -> void:
	var angle = randf_range(0, TAU)
	velocity = Vector2(cos(angle), sin(angle))

func _fire(direction: Vector2) -> void:
	var bullet = projectile_scene.instantiate()
	bullet.kind = projectile_kind
	bullet.global_position = $CollisionShape2D.global_position - Vector2(17, 17)
	bullet.direction = direction
	bullet.speed = projectile_speed
	bullet.shooter_type = "enemy"
	get_parent().add_child(bullet)

func shoot_projectile(direction: Vector2) -> void:
	can_attack = false
	attack_timer.start(attack_cooldown)
	if projectile_kind == "feather":
		# Birds flick a fan of three feathers at Peri
		if sprite:
			var t := create_tween()
			t.tween_property(sprite, "scale", sprite.scale * 1.15, 0.08)
			t.tween_property(sprite, "scale", sprite.scale, 0.12)
		for a in [-0.22, 0.0, 0.22]:
			_fire(direction.rotated(a))
	else:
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
	if is_instance_valid(player):
		var away: Vector2 = (_center() - player.global_position).normalized()
		knock = away * (90.0 if is_boss else 320.0)
	if is_boss and health > 0:
		var want := 1 if health > max_health * 0.66 else (2 if health > max_health * 0.33 else 3)
		if want > phase:
			_phase_up(want)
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
		Globals.add_xp(6)
		Globals.add_coins(5 + Globals.count("lanyard") * 2)  # paid straight out, the stage ends right after
		Globals.boss_defeated.emit(self)
		return
	Globals.kills += 1
	Globals.add_xp(1)
	var chance := 0.35 + 0.15 * Globals.count("lanyard")
	if randf() < chance:
		Coin.drop(get_parent(), position + $CollisionShape2D.position, 1)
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

func _phase_up(p: int) -> void:
	# Clear cue for every phase change: roar, flash, shake, faster attacks, a taunt
	phase = p
	attack_cooldown *= 0.8
	chase_speed *= 1.15
	Sfx.play("boss_die")
	var game = get_tree().current_scene
	if game and game.has_method("shake"):
		game.shake(10.0)
	if sprite:
		var t := create_tween()
		for i in 3:
			t.tween_property(sprite, "modulate", Color(2.2, 1.2, 0.4), 0.1)
			t.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	Globals.room_status.emit("%s enters phase %d!" % [boss_name, p])
	if taunts.size() >= p:
		say(taunts[p - 1])
	if boss_style == "bulldog" and get_parent().has_method("_spawnEnemy"):
		for i in 2:
			get_parent()._spawnEnemy(player)

func say(text: String) -> void:
	var old = get_node_or_null("Taunt")
	if old: old.queue_free()
	var l := Label.new()
	l.name = "Taunt"
	l.text = text
	l.add_theme_font_override("font", preload("res://assets/fonts/game_font.tres"))
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(420, 30)
	l.position = Vector2(-185, -120)
	l.z_index = 20
	add_child(l)
	var t := l.create_tween()
	t.tween_interval(2.4)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)

func _telegraph(time: float) -> void:
	# Wind-up glow so Peri can see the attack coming
	if sprite:
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(1.8, 0.7, 0.5), time * 0.8)
		t.tween_property(sprite, "modulate", Color.WHITE, time * 0.2)
	await get_tree().create_timer(time).timeout

func stampede(direction: Vector2) -> void:
	# Bison: lowers its head, charges, and from phase 2 stomps a shockwave when it lands
	can_attack = false
	attack_timer.start(attack_cooldown)
	await _telegraph(0.55)
	if not is_inside_tree() or health <= 0:
		return
	var dir: Vector2 = (player.global_position - _center()).normalized() if is_instance_valid(player) else direction
	for n in (2 if phase >= 3 else 1):
		charge_dir = dir
		charge_time = 0.75
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree() or health <= 0:
			return
		if phase >= 2:
			_ring(8 if phase == 2 else 12)
		if is_instance_valid(player):
			dir = (player.global_position - _center()).normalized()

func bulldog_attack(direction: Vector2) -> void:
	# Bulldog: quick lunge, then a bark shockwave; calls pups in phases 2 and 3
	can_attack = false
	attack_timer.start(attack_cooldown)
	await _telegraph(0.35)
	if not is_inside_tree() or health <= 0:
		return
	charge_dir = (player.global_position - _center()).normalized() if is_instance_valid(player) else direction
	charge_time = 0.4
	await get_tree().create_timer(0.45).timeout
	if not is_inside_tree() or health <= 0:
		return
	_ring(6 + phase * 2)

var spartan_turn := 0
func spartan_attack(direction: Vector2) -> void:
	# Spartan: spear throws, a shield charge from phase 2, a spear volley in phase 3
	can_attack = false
	attack_timer.start(attack_cooldown)
	spartan_turn += 1
	var kind := projectile_kind
	projectile_kind = "spear"
	if phase >= 2 and spartan_turn % 3 == 0:
		await _telegraph(0.45)
		if not is_inside_tree() or health <= 0:
			return
		charge_dir = (player.global_position - _center()).normalized() if is_instance_valid(player) else direction
		charge_time = 0.6
	elif phase >= 3 and spartan_turn % 3 == 1:
		await _telegraph(0.4)
		if not is_inside_tree() or health <= 0:
			return
		_ring(10)
	else:
		await _telegraph(0.3)
		if not is_inside_tree() or health <= 0:
			return
		var to_p: Vector2 = (player.global_position - _center()).normalized() if is_instance_valid(player) else direction
		for a in ([-0.25, 0.0, 0.25] if phase >= 2 else [-0.12, 0.12]):
			_fire(to_p.rotated(a))
	projectile_kind = kind

func _ring(count: int) -> void:
	var offset := randf() * TAU
	for i in count:
		_fire(Vector2.from_angle(offset + TAU * i / count))

func _on_wander_timer_timeout() -> void:
	pass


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

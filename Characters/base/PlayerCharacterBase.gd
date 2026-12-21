extends CharacterBody2D
class_name PlayerCharacterBase

@export var healthNode: HealthComponent
@export var movementNode: UserMovementComponent
@export var attackNode: AttackComponent
@export var weapon: ItemBase
@export var consumable: ItemBase
@export var activeSkill: ItemBase
@export var passiveSkill: ItemBase

const STARTING_WEAPON := "res://NonCharacters/Items/tempweapon/tempweapon.tscn"
@export var invulnerable_time := 0.8
var invuln := 0.0
var dead := false

func _ready() -> void:
	add_to_group("player")
	# Start with a basic ranged attack so the player can fight right away
	if weapon == null:
		weapon = load(STARTING_WEAPON).instantiate()
		weapon.damage = 20.0
		weapon.cooldown = 0.3
	# Power-ups carry over between stages
	healthNode.MAX_HEALTH = 100.0 + 20.0 * Globals.bonus_hearts
	healthNode.health = healthNode.MAX_HEALTH
	if Globals.weapon_kind != "":
		_set_weapon(Globals.weapon_kind)

const HORNET_ARROW := preload("res://assets/hud/hornetprojectile.png")
var projectile_texture: Texture2D = null

func _set_weapon(kind: String) -> void:
	match kind:
		"pencils":
			weapon.damage = 14.0
			weapon.cooldown = 0.12
			projectile_texture = null
		"hornet_bow":
			weapon.damage = 40.0
			weapon.cooldown = 0.38
			projectile_texture = HORNET_ARROW

func apply_powerup(kind: String) -> void:
	match kind:
		"pencils", "hornet_bow":
			Globals.weapon_kind = kind
			_set_weapon(kind)
		"plate":
			healthNode.health = healthNode.MAX_HEALTH
		"pride":
			Globals.bonus_hearts += 1
			healthNode.MAX_HEALTH += 20.0
			healthNode.health = healthNode.MAX_HEALTH

func _physics_process(delta):
	invuln -= delta

func apply_damage(amount: float) -> void:
	if dead or invuln > 0.0:
		return
	invuln = invulnerable_time
	# Isaac-style: every hit costs exactly half a heart (10) or a full heart (20)
	amount = 10.0 if amount < 15.0 else 20.0
	healthNode.handleDamage(amount)
	Sfx.play("hurt")
	var game = get_tree().current_scene
	if game and game.has_method("shake"):
		game.shake(7.0)
	var sprite := get_node_or_null("AnimatedSprite2D")
	if sprite:
		var t := create_tween()
		for i in 3:
			t.tween_property(sprite, "modulate", Color(1, 0.3, 0.3, 0.6), 0.07)
			t.tween_property(sprite, "modulate", Color.WHITE, 0.07)
	if healthNode.health <= 0:
		dead = true
		Globals.player_died.emit()

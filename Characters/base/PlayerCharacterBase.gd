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

func _physics_process(delta):
	invuln -= delta

func apply_damage(amount: float) -> void:
	if dead or invuln > 0.0:
		return
	invuln = invulnerable_time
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

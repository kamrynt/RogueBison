extends Node2D

@onready var main = get_tree().get_root().get_node("Main2D")
@onready var wave_timer: Timer = $WaveTimer
var companion_scene = preload("res://Characters/base/Companion.tscn")
var companion_instance: Node = null
@onready var player = %Character  # Or use $Character if not using unique names
@onready var companion_ui = $SummonUI

var mapGenerator = preload("res://Scenes/Rooms/StageManager.gd").new()
var roomChangeMinDelay := 0.5
var roomChangeTimer := 0.0

# === ENEMY SPAWNING ===
var enemy_scene = preload("res://Characters/enemies/enemy.tscn")
var spawn_count := 0
var total_enemies := 20
var waves := [5, 4, 3, 3, 3, 2]
var current_wave := 0

func _ready() -> void:
	var generated_scene = mapGenerator.generate(Globals.current_stage()["folder"])
	var current_scene = get_tree().current_scene
	if current_scene:
		current_scene.add_child(generated_scene)
		current_scene.move_child(generated_scene, 0)
	else:
		print("No current scene found.")

	Globals.room_status.emit("Stage %d: %s. Find the boss room" % [Globals.stage, Globals.current_stage()["title"]])
	mapGenerator.spawnRoom.setActive(%Character)
	# The shoe shelf prop only belongs in the first classroom
	if Globals.current_stage()["folder"] != "Classrooms" and has_node("Bookshelf"):
		$Bookshelf.queue_free()
	# Carry Peri's health over from the previous stage
	if Globals.carry_health > 0.0:
		player.get_node("HealthComponent").health = Globals.carry_health
	# Snapshot for "Retry stage" (design doc: restart at the start of the level)
	Globals.stage_start = {"stage": Globals.stage, "health": Globals.carry_health, "weapon": Globals.weapon_kind,
		"hearts": Globals.bonus_hearts, "spared": Globals.spared, "finished": Globals.finished, "bison": Globals.has_bison,
		"coins": Globals.coins, "passives": Globals.passives.duplicate(), "xp": Globals.xp, "level": Globals.level,
		"skills": Globals.skills.duplicate(), "bison_path": Globals.bison_path, "bison_level": Globals.bison_level}

	Globals.change_rooms.connect(Callable(self, "handleRoomChange"))
	# Enemies now spawn per room (see Room.gd) instead of on a global wave timer
	wave_timer.stop()
	companion_ui.mode_selected.connect(_on_companion_mode_selected)

	Globals.player_died.connect(_on_player_died)
	Globals.boss_defeated.connect(_on_boss_defeated)
	Music.play_game()
	if Globals.stage == 1:
		_show_overlay("THE YARD",
			"Before anyone takes the trophy back, the Bison wants to see what you've got.\n\n"
			+ "WASD  move      ARROW KEYS  shoot      E  doors and items      ESC  pause\n\n"
			+ "Clear each room to open its doors. Beat the Bison and it joins you (Q to call it).",
			[["Start", _close_overlay]])
	else:
		_show_overlay("STAGE %d" % Globals.stage, Globals.current_stage()["title"], [["Go", _close_overlay]])
	
	
func handleRoomChange(dir):
	if roomChangeTimer > 0.0:
		return
	roomChangeTimer = roomChangeMinDelay

	var adjRoom = mapGenerator.getAdjacentRoom(dir)
	if adjRoom is Room:
		_fade()
		mapGenerator.currentRoom.setInactive()
		mapGenerator.currentRoom = adjRoom
		# Move the player first so enemies don't spawn on top of them
		var pos = adjRoom.getDirCoords(Globals.OPPOSITE[dir])
		%Character.global_position = pos
		adjRoom.setActive(%Character)
		print(adjRoom)
		
	if companion_instance and is_instance_valid(companion_instance):
		companion_instance.queue_free()

	companion_instance = null



const SKILLS := {
	"speed": ["Quick Hands", "Shoot 8% faster"],
	"health": ["Big Heart", "+1 heart"],
	"bond": ["Bison Bond", "Bison comes back 1.5 s sooner and hits 15% harder"],
}

func _process(delta: float) -> void:
	roomChangeTimer -= delta
	if Input.is_action_just_pressed("ui_cancel") and overlay == null:
		_show_overlay("PAUSED", _run_summary(), [["Resume", _close_overlay], ["Restart", _restart], ["Main menu", _to_menu]])
	if Globals.pending_levels > 0 and overlay == null and not player.dead:
		_show_level_up()
	
	summon_cooldown -= delta
	# Healer path: the Bison comes on its own when Peri is low (design doc R-1.5)
	if Globals.bison_path == "healer" and summon_cooldown <= 0.0 and not (companion_instance and is_instance_valid(companion_instance)):
		var hc = player.get_node("HealthComponent")
		if hc.health > 0 and hc.health <= hc.MAX_HEALTH * 0.35:
			Globals.room_status.emit("Your Bison rushes in to heal you!")
			_on_companion_mode_selected("healer")
	if Input.is_action_just_pressed("summon_companion"):
		if not Globals.has_bison:
			Globals.room_status.emit("The Bison hasn't joined you yet. Beat it on the Yard!")
		elif Globals.bison_path != "" and summon_cooldown <= 0.0 and not (companion_instance and is_instance_valid(companion_instance)):
			# A trained Bison skips the menu and does its specialty
			_on_companion_mode_selected("attacker" if Globals.bison_path == "fighter" else "healer")
		elif summon_cooldown > 0.0 or (companion_instance and is_instance_valid(companion_instance)):
			Globals.room_status.emit("Your Bison is resting (%ds)" % ceil(max(summon_cooldown, 1)))
		else:
			companion_ui.toggle_panel()


func _on_WaveTimer_timeout() -> void:
	if current_wave >= waves.size():
		wave_timer.stop()
		return

	var count = waves[current_wave]
	for i in range(count):
		if spawn_count >= total_enemies:
			break

		var enemy = enemy_scene.instantiate()

		# Spawn near top-left of the current room
		var spawn_x = randf_range(40, 100)
		var spawn_y = randf_range(40, 100)
		var spawn_pos = mapGenerator.currentRoom.global_position + Vector2(spawn_x, spawn_y)

		enemy.global_position = spawn_pos
		mapGenerator.currentRoom.add_child(enemy)
		spawn_count += 1

	current_wave += 1
	wave_timer.wait_time = 30
	wave_timer.start()
var summon_cooldown := 0.0
const SUMMON_COOLDOWN := 10.0

func _on_companion_mode_selected(mode: String):
	if companion_instance and is_instance_valid(companion_instance):
		return
	# Bison Bond skill and healer training shorten the cooldown
	summon_cooldown = max(4.0, SUMMON_COOLDOWN - 1.5 * Globals.skills["bond"] - (2.0 * Globals.bison_level if Globals.bison_path == "healer" else 0.0))
	Sfx.play("summon")

	companion_instance = companion_scene.instantiate()
	companion_instance.player = player.get_path()
	companion_instance.global_position = player.global_position + Vector2(40, 0)

	if mode == "attacker":
		print("🗡️ Summoning attacker")
		companion_instance.mode = "attacker"
		# No need to enable healer
	elif mode == "healer":
		print("💖 Summoning healer")
		companion_instance.mode = "healer"
		var healer = companion_instance.get_node_or_null("HealerBehavior")
		if healer:
			healer.set_process(true)
	# Upgrades from the C-store and the Bison Bond skill
	var lvl: int = Globals.bison_level
	var power: float = 1.0 + 0.15 * Globals.skills["bond"] + (0.5 * lvl if Globals.bison_path == "fighter" else 0.0)
	companion_instance.horn_damage *= power
	companion_instance.kick_damage *= power
	if Globals.bison_path == "fighter":
		companion_instance.speed *= 1.0 + 0.2 * lvl
		companion_instance.attack_cooldown *= pow(0.8, lvl)
	add_child(companion_instance)
	# The Bison's look changes with its path (design doc R-1.7)
	var spr = companion_instance.get_node_or_null("BisonSprite2")
	if spr and Globals.bison_path != "":
		spr.modulate = Color(1.35, 0.75, 0.7) if Globals.bison_path == "fighter" else Color(0.8, 1.35, 0.9)
		spr.scale *= 1.0 + 0.1 * lvl
	if mode == "healer" and Globals.bison_path == "healer" and lvl >= 2:
		player.invuln = 1.5 + 0.5 * lvl  # healer shield
	


# === OVERLAYS (intro, pause, game over, victory) ===
const FONT := preload("res://assets/fonts/game_font.tres")
const NAVY := Color(0, 0.227, 0.388)
const RED := Color(0.898, 0.098, 0.216)
var overlay: CanvasLayer = null
func _physics_process(delta: float) -> void:
	Globals.run_time += delta

func _show_overlay(title: String, body: String, buttons: Array) -> void:
	_close_overlay()
	get_tree().paused = true
	overlay = CanvasLayer.new()
	overlay.layer = 50
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0, 0.08, 0.16, 0.85)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(1000, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", FONT)
	t.add_theme_font_size_override("font_size", 64)
	t.add_theme_color_override("font_color", RED)
	t.add_theme_color_override("font_outline_color", Color.WHITE)
	t.add_theme_constant_override("outline_size", 10)
	box.add_child(t)
	if body != "":
		var b := Label.new()
		b.text = body
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", 22)
		box.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var first: Button = null
	for spec in buttons:
		var btn := Button.new()
		btn.text = "  %s  " % spec[0]
		btn.add_theme_font_override("font", FONT)
		btn.add_theme_font_size_override("font_size", 28)
		var sb := StyleBoxFlat.new()
		sb.bg_color = NAVY
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(10)
		var sbh := sb.duplicate()
		sbh.bg_color = RED
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sbh)
		btn.add_theme_stylebox_override("focus", sbh)
		btn.add_theme_stylebox_override("pressed", sbh)
		btn.pressed.connect(spec[1])
		row.add_child(btn)
		if first == null:
			first = btn
	add_child(overlay)
	if first:
		first.call_deferred("grab_focus")

func _close_overlay() -> void:
	if overlay and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	get_tree().paused = false

func _restart() -> void:
	_close_overlay()
	Globals.reset_run()
	get_tree().reload_current_scene()

func _next_stage() -> void:
	_close_overlay()
	Globals.carry_health = min(player.get_node("HealthComponent").health + 40.0, player.get_node("HealthComponent").MAX_HEALTH)
	Globals.stage += 1
	get_tree().reload_current_scene()

func _to_menu() -> void:
	_close_overlay()
	Globals.reset_run()
	Music.play_menu()
	get_tree().change_scene_to_file("res://Scenes/MenuScene.tscn")

func _on_player_died() -> void:
	Sfx.play("game_over")
	Globals.deaths += 1
	await get_tree().create_timer(0.6).timeout
	_show_overlay("KNOCKED OUT", "The mascots win this round. Peri will be back.\n\n" + _stats_text(),
		[["Retry stage", _retry_stage], ["Restart run", _restart], ["Main menu", _to_menu]])

func _show_level_up() -> void:
	# Player leveling (design doc R-7): pick where to put the new point
	var buttons := []
	for k in SKILLS:
		if Globals.skills[k] < Globals.SKILL_MAX and not (k == "bond" and not Globals.has_bison):
			buttons.append(["%s %d/%d" % [SKILLS[k][0], Globals.skills[k] + 1, Globals.SKILL_MAX], _pick_skill.bind(k)])
	if buttons.is_empty():
		Globals.pending_levels = 0
		return
	var lines := []
	for k in SKILLS:
		lines.append("%s: %s" % [SKILLS[k][0], SKILLS[k][1]])
	Sfx.play("levelup")
	_show_overlay("LEVEL %d!" % (Globals.level - Globals.pending_levels + 1), "Pick a skill to improve.\n\n" + "\n".join(lines), buttons)

func _pick_skill(k: String) -> void:
	Globals.pending_levels -= 1
	Globals.skills[k] += 1
	player.apply_stats()
	if k == "health":
		var hc = player.get_node("HealthComponent")
		hc.health = min(hc.health + 20.0, hc.MAX_HEALTH)
	Globals.room_status.emit("%s is now %d/%d" % [SKILLS[k][0], Globals.skills[k], Globals.SKILL_MAX])
	_close_overlay()

func _run_summary() -> String:
	var items := []
	for it in ["jacket", "hoodie", "speaker", "coffee", "lanyard"]:
		if Globals.count(it) > 0:
			items.append("%s x%d" % [PowerUp.KINDS[it]["name"], Globals.count(it)])
	var skills := []
	for k in SKILLS:
		skills.append("%s %d/%d" % [SKILLS[k][0], Globals.skills[k], Globals.SKILL_MAX])
	var bison := "not met yet" if not Globals.has_bison else ("untrained" if Globals.bison_path == "" else "%s level %d" % [Globals.bison_path, Globals.bison_level])
	return "Level %d · %d coins\nSkills: %s\nItems: %s\nBison: %s" % [Globals.level, Globals.coins, ", ".join(skills),
		"none yet" if items.is_empty() else ", ".join(items), bison]

func _retry_stage() -> void:
	# Back to the start of this stage with the health and items Peri had then
	_close_overlay()
	var st: Dictionary = Globals.stage_start
	if not st.is_empty():
		Globals.stage = st["stage"]
		Globals.carry_health = st["health"]
		Globals.weapon_kind = st["weapon"]
		Globals.bonus_hearts = st["hearts"]
		Globals.spared = st["spared"]
		Globals.finished = st["finished"]
		Globals.has_bison = st["bison"]
		Globals.coins = st["coins"]
		Globals.passives = st["passives"].duplicate()
		Globals.xp = st["xp"]
		Globals.level = st["level"]
		Globals.skills = st["skills"].duplicate()
		Globals.bison_path = st["bison_path"]
		Globals.bison_level = st["bison_level"]
	get_tree().reload_current_scene()

func _stats_text() -> String:
	# End-of-run stats (design doc R-8): completion %, kills, deaths, rooms explored
	var pct := int(round(100.0 * float(Globals.stage - 1) / Globals.STAGES.size()))
	var mins := int(Globals.run_time) / 60
	var secs := int(Globals.run_time) % 60
	return "Completion %d%%   Kills %d   Rooms cleared %d   Deaths %d   Time %d:%02d" % [pct, Globals.kills, Globals.rooms_cleared, Globals.deaths, mins, secs]

func _on_boss_defeated(boss) -> void:
	# Clear out any minions, then let the player decide the boss's fate
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != boss and is_instance_valid(e) and e.has_method("apply_damage"):
			e.apply_damage(100000)
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(boss):
		return
	if boss.boss_style == "stampede":
		# Design doc: once beaten, the Bison joins Peri as her companion
		Globals.has_bison = true
		boss.say("You've got heart, freshman. I'm with you.")
		await get_tree().create_timer(1.6).timeout
		if is_instance_valid(boss): boss.spare()
		Sfx.play("summon")
		_show_overlay("THE BISON JOINS YOU", "Press Q in a fight to call it as a fighter or a healer.\n\nNext up: %s" % Globals.STAGES[Globals.stage]["title"],
			[["Continue", _next_stage], ["Main menu", _to_menu]])
		return
	_show_overlay(boss.boss_name.to_upper(), "Do you want to finish off the boss or spare them?",
		[["Finish off", func(): _resolve_boss(boss, false)], ["Spare", func(): _resolve_boss(boss, true)]])

func _resolve_boss(boss, spared: bool) -> void:
	_close_overlay()
	var hc = player.get_node("HealthComponent")
	if spared:
		Globals.spared += 1
		hc.health = min(hc.health + 30.0, hc.MAX_HEALTH)
		Globals.room_status.emit("You spared %s. Peri feels lighter (+30 HP)" % boss.boss_name)
		if is_instance_valid(boss): boss.spare()
	else:
		Globals.finished += 1
		Globals.room_status.emit("%s is finished." % boss.boss_name)
		if is_instance_valid(boss): boss.finish_off()
	await get_tree().create_timer(1.4).timeout
	Sfx.play("victory")
	if Globals.stage < Globals.STAGES.size():
		var next: String = Globals.STAGES[Globals.stage]["title"]
		_show_overlay("STAGE CLEAR!", "Next up: %s\n\nPeri recovers 40 HP." % next,
			[["Continue", _next_stage], ["Main menu", _to_menu]])
		return
	var rivals: int = Globals.STAGES.size() - 1  # the Bison is a friend, not a rival
	var ending: String
	if Globals.spared == rivals:
		ending = "UNITY ENDING\nYou spared every rival. They return the MEAC trophy together, and the whole conference shows up for Homecoming."
	elif Globals.finished == rivals:
		ending = "CHAMPION ENDING\nNo mercy, no rivals left standing. The trophy is back at Howard, but the Yard is quiet."
	else:
		ending = "LEGACY ENDING\nSome rivals you spared, some you didn't. The trophy is home, and Peri has left her mark."
	Globals.stage += 1  # count the final stage as complete for the stats
	_show_overlay("VICTORY!", "%s\n\nSpared %d · Finished %d\n%s\nThat's The Real HU." % [ending, Globals.spared, Globals.finished, _stats_text()],
		[["Play again", _restart], ["Main menu", _to_menu]])


# === POLISH: room fade and screen shake ===
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect

func _fade() -> void:
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 40
		_fade_rect = ColorRect.new()
		_fade_rect.color = Color(0, 0.03, 0.08)
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(_fade_rect)
		add_child(_fade_layer)
	_fade_rect.modulate.a = 1.0
	create_tween().tween_property(_fade_rect, "modulate:a", 0.0, 0.35)

func shake(strength := 8.0) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var t := create_tween()
	for i in 6:
		t.tween_property(cam, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, 0.03)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)

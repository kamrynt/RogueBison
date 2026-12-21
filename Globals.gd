extends Node

signal change_rooms(dir)
signal hoverItem(item)
signal player_died
signal boss_defeated(boss)
signal room_status(text)

# === RUN STATE (survives scene reloads between stages) ===
const STAGES := [
	# Order set by Kam (2026-12-20); bosses follow the design doc's line-up
	{"folder": "Yard", "title": "The Yard", "boss": "bison", "minion": "pigeon"},
	{"folder": "Library", "title": "Founders Library", "boss": "eagle", "minion": "crow"},
	{"folder": "Classrooms", "title": "Campus Classrooms", "boss": "bear", "minion": "cub"},
	{"folder": "Arena", "title": "Burr Gymnasium", "boss": "bulldog", "minion": "pup"},
	{"folder": "Cafeteria", "title": "Blackburn Cafeteria", "boss": "hornet", "minion": "wasp"},
	{"folder": "Field", "title": "Greene Stadium", "boss": "spartan", "minion": "hoplite"},
	{"folder": "Final", "title": "Cramton Auditorium", "boss": "pirate", "minion": "deckhand"},
]
var stage := 1
var run_time := 0.0
var carry_health := -1.0
var spared := 0
var weapon_kind := ""
var bonus_hearts := 0
var finished := 0
## The Bison joins Peri once she beats it in The Yard
var has_bison := false
## Economy and progression (design doc: C-store shop, Bison upgrades, player leveling)
signal coins_changed
signal level_up
var coins := 0
var passives: Array = []          # stackable items bought or found this run
var xp := 0
var level := 1
var skills := {"speed": 0, "health": 0, "bond": 0}
const SKILL_MAX := 5
var bison_path := ""              # "", "fighter" or "healer"
var bison_level := 0              # 0-3, raised at the C-store
var pending_levels := 0           # level-ups waiting for a skill pick

func add_coins(n: int) -> void:
	coins += n
	coins_changed.emit()

func xp_needed() -> int:
	return 6 + level * 4

func add_xp(n: int) -> void:
	xp += n
	if xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		pending_levels += 1
		level_up.emit()

func count(item: String) -> int:
	return passives.count(item)

## Run stats for the end-of-run card
var kills := 0
var rooms_cleared := 0
var deaths := 0
## Health and items at the start of the current stage, for "Retry stage"
var stage_start := {}

## Testing shortcut for the web build: index.html?stage=4&boss=1 starts on stage 4,
## and boss=1 puts the boss in the first room.
var start_stage := 1
var debug_boss := false

func _ready() -> void:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if typeof(q) == TYPE_STRING and q.length() > 1:
			for pair in q.substr(1).split("&"):
				var kv = pair.split("=")
				if kv.size() == 2 and kv[0] == "stage":
					start_stage = clampi(int(kv[1]), 1, STAGES.size())
				elif kv.size() == 2 and kv[0] == "boss":
					debug_boss = kv[1] == "1"
	stage = start_stage

func reset_run() -> void:
	stage = start_stage
	run_time = 0.0
	carry_health = -1.0
	spared = 0
	weapon_kind = ""
	bonus_hearts = 0
	has_bison = false
	coins = 0
	passives = []
	xp = 0
	level = 1
	skills = {"speed": 0, "health": 0, "bond": 0}
	bison_path = ""
	bison_level = 0
	pending_levels = 0
	kills = 0
	rooms_cleared = 0
	deaths = 0
	stage_start = {}
	finished = 0

func current_stage() -> Dictionary:
	return STAGES[clamp(stage, 1, STAGES.size()) - 1]

func _init() -> void:
	# New layout every run (was a fixed seed, so every run had the same map)
	randomize()


const N = 1
const S = 2
const E = 4
const W = 8
const IN = 0x10
const DX = {E: 1, W: -1, N: 0, S: 0}
const DY = {E: 0, W: 0, N: -1, S: 1}
const OPPOSITE = {E: W, W: E, N: S, S: N}
const DIRECTIONS = [N,E,S,W]
#ProjectSettings.get_setting("display/window/size/viewport_width")
#ProjectSettings.get_setting("display/window/size/viewport_height")
const TILE_SIZE = 48
const ROOM_W_TILES = 20
const ROOM_H_TILES = 15
const ROOM_W = ROOM_W_TILES * TILE_SIZE
const ROOM_H = ROOM_H_TILES * TILE_SIZE

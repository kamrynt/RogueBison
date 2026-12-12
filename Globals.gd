extends Node

signal change_rooms(dir)
signal hoverItem(item)
signal player_died
signal boss_defeated(boss)
signal room_status(text)

# === RUN STATE (survives scene reloads between stages) ===
const STAGES := [
	{"folder": "Stage1", "title": "Campus Classrooms", "boss": "eagle", "minion": "crow"},
	{"folder": "Stage2", "title": "Blackburn Cafeteria", "boss": "bear", "minion": "cub"},
	{"folder": "Stage4", "title": "Esports Lounge", "boss": "hornet", "minion": "wasp"},
	{"folder": "Final", "title": "Cramton Auditorium", "boss": "pirate", "minion": "deckhand"},
]
var stage := 1
var run_time := 0.0
var carry_health := -1.0
var spared := 0
var weapon_kind := ""
var bonus_hearts := 0
var finished := 0

func reset_run() -> void:
	stage = 1
	run_time = 0.0
	carry_health = -1.0
	spared = 0
	weapon_kind = ""
	bonus_hearts = 0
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

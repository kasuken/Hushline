extends RefCounted

const Patrol := preload("res://scripts/patrol.gd")
const Sound := preload("res://scripts/sound.gd")
const SIZE := Vector2(3840, 2400)
const RANGE := 540.0
const FOV := 0.7
const NEAR_SIGHT := 106.0
const SHOT_NOISE := 690.0
const MAG := 24
const RELOAD := 1.25
const LINK := 1.0
const EXFIL_RADIUS := 85.0
const EXFIL_DURATION := 5.0
const DOOR_WARNING := 2.0
const WAVE_INTERVAL := 15.0
const DOOR_NOISE := 470.0
const DOOR_REACH := 48.0
const DOOR_SLIDE := 0.22
const NAMES := ["BLACK DOCK", "SWITCHYARD", "CORE NINE"]
const COLORS := [Color("8cdbdf"), Color("ff9863"), Color("b8a0ff")]
const BRIEFS := [
	"Slip through the shipping lanes of a coastal freight terminal.",
	"Cross the open tracks of a heavily guarded rail depot.",
	"Breach the tight corridors of a nuclear cooling facility."
]

# Each coordinate is in 40-pixel navigation cells. Blocks are structural walls and
# containers, props are furniture cover, rooms are interior floors for the art, and
# doorways are sliding doors the player can open. Doors are perimeter security doors
# that open for Lockdown reinforcements.
const MAPS := [
	{
		"start": [5, 54], "relays": [[10, 10], [48, 19], [77, 47]],
		"doors": [[1, 24], [50, 59]],
		"guards": [
			[14, 17], [27, 4], [8, 31], [41, 22], [58, 14], [44, 38], [60, 52], [74, 9],
			[89, 28], [76, 44]
		],
		"kits": [[20, 32], [59, 23], [91, 44], [66, 56]],
		"rooms": [
			[34, 4, 28, 22], [68, 38, 18, 14], [88, 40, 7, 8]
		],
		"doorways": [
			[38, 25, 2, 1], [54, 25, 2, 1], [34, 13, 1, 2], [61, 15, 1, 2], [80, 38, 2, 1], [68, 43, 1, 2],
			[88, 43, 1, 2]
		],
		"blocks": [
			[4, 5, 9, 3], [16, 3, 3, 8], [4, 13, 3, 8], [10, 13, 9, 3], [23, 6, 3, 9], [10, 20, 3, 8],
			[16, 21, 9, 3], [16, 28, 3, 8], [22, 28, 8, 3], [4, 36, 9, 3], [22, 36, 3, 8], [10, 42, 8, 3],
			[28, 40, 3, 8], [34, 4, 28, 1], [34, 25, 4, 1], [40, 25, 14, 1], [56, 25, 6, 1], [34, 5, 1, 8],
			[34, 15, 1, 10], [61, 5, 1, 10], [61, 17, 1, 8], [34, 31, 10, 3], [47, 30, 3, 9], [34, 39, 3, 9],
			[40, 46, 10, 3], [53, 38, 9, 3], [55, 44, 3, 8], [27, 52, 8, 3], [12, 48, 8, 3], [21, 53, 3, 5],
			[37, 55, 7, 3], [57, 55, 3, 3], [68, 38, 12, 1], [82, 38, 4, 1], [68, 51, 18, 1], [68, 39, 1, 4],
			[68, 45, 1, 6], [85, 39, 1, 12], [88, 40, 7, 1], [88, 47, 7, 1], [88, 41, 1, 2], [88, 45, 1, 2],
			[94, 41, 1, 6], [66, 4, 9, 3], [80, 3, 3, 8], [88, 7, 3, 9], [66, 11, 3, 9], [72, 15, 10, 3],
			[86, 20, 8, 3], [70, 23, 3, 8], [78, 25, 9, 3], [62, 30, 8, 3]
		],
		"props": [
			[7, 9, 2, 1], [7, 10, 1, 1], [13, 9, 1, 2], [20, 15, 2, 2], [7, 23, 2, 2], [13, 25, 2, 1],
			[26, 18, 2, 1], [27, 19, 1, 2], [8, 46, 1, 2], [9, 47, 1, 1], [19, 39, 2, 2], [25, 45, 1, 3],
			[29, 24, 2, 2], [13, 33, 2, 1], [13, 34, 1, 1], [37, 7, 7, 1], [47, 7, 7, 1], [37, 11, 7, 1],
			[47, 11, 7, 1], [56, 7, 1, 6], [37, 15, 2, 2], [37, 20, 3, 1], [37, 21, 1, 2], [44, 16, 1, 2],
			[44, 21, 2, 1], [52, 16, 2, 1], [53, 17, 1, 1], [51, 21, 2, 2], [57, 17, 2, 1], [57, 18, 1, 1],
			[38, 36, 2, 1], [38, 37, 1, 1], [52, 33, 2, 2], [43, 42, 2, 2], [32, 50, 1, 1], [49, 53, 2, 1],
			[59, 33, 1, 2], [61, 45, 2, 1], [61, 46, 1, 1], [45, 55, 3, 1], [71, 41, 4, 1], [71, 42, 1, 2],
			[79, 41, 1, 3], [80, 43, 2, 1], [72, 47, 2, 2], [82, 47, 2, 1], [83, 48, 1, 2], [76, 6, 2, 2],
			[84, 12, 2, 1], [84, 13, 1, 1], [74, 21, 2, 1], [62, 22, 2, 2], [91, 30, 1, 2], [88, 36, 1, 1],
			[86, 50, 1, 1], [91, 54, 1, 1], [82, 31, 2, 1], [82, 32, 1, 1], [64, 47, 1, 2], [74, 54, 3, 1],
			[30, 9, 2, 2], [27, 13, 1, 1], [40, 27, 2, 1], [16, 46, 2, 1], [9, 51, 1, 1], [90, 41, 1, 2],
			[92, 46, 2, 1]
		]
	},
	{
		"start": [5, 30], "relays": [[26, 48], [50, 15], [86, 30]],
		"doors": [[17, 1], [32, 59], [95, 46]],
		"guards": [
			[12, 14], [30, 8], [44, 13], [56, 13], [74, 8], [22, 27], [36, 27], [62, 30],
			[90, 25], [14, 46], [41, 50], [68, 47], [86, 50]
		],
		"kits": [[16, 14], [38, 27], [70, 14], [56, 50]],
		"rooms": [
			[6, 10, 14, 8], [40, 9, 20, 11], [70, 10, 9, 7], [28, 24, 18, 11], [78, 22, 15, 16], [36, 44, 14, 8],
			[62, 43, 12, 8]
		],
		"doorways": [
			[9, 17, 2, 1], [19, 13, 1, 2], [43, 9, 2, 1], [48, 19, 2, 1], [40, 15, 1, 2], [73, 16, 2, 1],
			[70, 13, 1, 2], [36, 24, 2, 1], [28, 29, 1, 2], [45, 30, 1, 2], [88, 22, 2, 1], [84, 37, 2, 1],
			[78, 27, 1, 2], [39, 44, 2, 1], [36, 48, 1, 2], [69, 43, 2, 1], [62, 46, 1, 2]
		],
		"blocks": [
			[6, 4, 12, 2], [24, 4, 10, 2], [40, 4, 14, 2], [62, 4, 12, 2], [80, 4, 10, 2], [14, 20, 12, 2],
			[52, 20, 10, 2], [66, 20, 10, 2], [6, 39, 12, 2], [24, 39, 10, 2], [56, 39, 12, 2], [74, 39, 10, 2],
			[8, 54, 12, 2], [40, 54, 12, 2], [60, 54, 14, 2], [80, 54, 10, 2], [6, 10, 14, 1], [6, 17, 3, 1],
			[11, 17, 9, 1], [6, 11, 1, 6], [19, 11, 1, 2], [19, 15, 1, 2], [40, 9, 3, 1], [45, 9, 15, 1],
			[40, 19, 8, 1], [50, 19, 10, 1], [40, 10, 1, 5], [40, 17, 1, 2], [59, 10, 1, 9], [70, 10, 9, 1],
			[70, 16, 3, 1], [75, 16, 4, 1], [70, 11, 1, 2], [70, 15, 1, 1], [78, 11, 1, 5], [28, 24, 8, 1],
			[38, 24, 8, 1], [28, 34, 18, 1], [28, 25, 1, 4], [28, 31, 1, 3], [45, 25, 1, 5], [45, 32, 1, 2],
			[31, 28, 11, 2], [51, 26, 3, 3], [57, 26, 3, 3], [51, 32, 3, 3], [78, 22, 10, 1], [90, 22, 3, 1],
			[78, 37, 6, 1], [86, 37, 7, 1], [78, 23, 1, 4], [78, 29, 1, 8], [92, 23, 1, 14], [36, 44, 3, 1],
			[41, 44, 9, 1], [36, 51, 14, 1], [36, 45, 1, 3], [36, 50, 1, 1], [49, 45, 1, 6], [62, 43, 7, 1],
			[71, 43, 3, 1], [62, 50, 12, 1], [62, 44, 1, 2], [62, 48, 1, 2], [73, 44, 1, 6]
		],
		"props": [
			[7, 11, 1, 3], [11, 11, 4, 1], [16, 15, 2, 1], [17, 14, 1, 1], [42, 11, 6, 1], [52, 11, 1, 4],
			[53, 11, 4, 1], [42, 16, 1, 2], [43, 17, 2, 1], [47, 14, 1, 1], [56, 16, 2, 1], [57, 15, 1, 1],
			[71, 11, 3, 1], [76, 13, 1, 2], [29, 25, 1, 2], [43, 25, 2, 1], [33, 31, 1, 2], [38, 32, 3, 1],
			[80, 24, 4, 1], [80, 25, 1, 1], [91, 24, 1, 4], [81, 32, 1, 3], [82, 34, 2, 1], [89, 33, 3, 1],
			[89, 31, 1, 2], [84, 28, 1, 1], [38, 46, 2, 2], [43, 46, 1, 3], [46, 49, 2, 1], [47, 46, 1, 1],
			[63, 44, 2, 1], [70, 47, 2, 1], [71, 46, 1, 1], [24, 13, 2, 2], [30, 15, 1, 1], [34, 11, 2, 1],
			[35, 12, 1, 1], [64, 12, 2, 1], [86, 11, 2, 2], [90, 17, 1, 2], [8, 25, 2, 1], [9, 26, 1, 1],
			[20, 31, 2, 1], [20, 32, 1, 1], [49, 23, 1, 1], [64, 32, 2, 2], [71, 27, 1, 2], [72, 34, 2, 1],
			[13, 34, 2, 2], [19, 44, 2, 1], [19, 45, 1, 1], [30, 46, 1, 2], [24, 51, 2, 1], [53, 45, 1, 2],
			[57, 47, 2, 2], [78, 46, 2, 1], [78, 47, 1, 1], [88, 44, 2, 2], [28, 56, 2, 1], [55, 57, 1, 1],
			[92, 52, 1, 2], [3, 47, 1, 2]
		]
	},
	{
		"start": [48, 54], "relays": [[11, 29], [48, 8], [85, 29]],
		"doors": [[1, 18], [95, 40], [30, 59], [66, 59]],
		"guards": [
			[10, 9], [28, 9], [20, 17], [14, 47], [27, 49], [27, 26], [42, 24], [55, 33],
			[86, 12], [68, 9], [76, 17], [82, 47], [69, 49], [70, 32], [44, 11], [35, 42]
		],
		"kits": [[10, 52], [86, 8], [28, 31], [66, 50]],
		"rooms": [
			[3, 3, 16, 13], [77, 3, 16, 13], [3, 20, 16, 18], [77, 20, 16, 18], [3, 42, 16, 15], [77, 42, 16, 15],
			[23, 3, 11, 13], [62, 3, 11, 13], [22, 44, 12, 12], [62, 44, 12, 12], [38, 3, 20, 12], [36, 19, 24, 21]
		],
		"doorways": [
			[9, 15, 2, 1], [85, 15, 2, 1], [9, 20, 2, 1], [12, 37, 2, 1], [18, 28, 1, 2], [85, 20, 2, 1],
			[82, 37, 2, 1], [77, 28, 1, 2], [9, 42, 2, 1], [18, 48, 1, 2], [85, 42, 2, 1], [77, 48, 1, 2],
			[23, 7, 1, 2], [72, 7, 1, 2], [27, 44, 2, 1], [33, 50, 1, 2], [67, 44, 2, 1], [62, 50, 1, 2],
			[42, 14, 2, 1], [52, 14, 2, 1], [47, 19, 2, 1], [47, 39, 2, 1], [36, 29, 1, 2], [59, 29, 1, 2]
		],
		"blocks": [
			[3, 3, 16, 1], [3, 15, 6, 1], [11, 15, 8, 1], [3, 4, 1, 11], [18, 4, 1, 4], [18, 10, 1, 5],
			[77, 3, 16, 1], [77, 15, 8, 1], [87, 15, 6, 1], [77, 4, 1, 4], [77, 10, 1, 5], [92, 4, 1, 11],
			[3, 20, 6, 1], [11, 20, 8, 1], [3, 37, 9, 1], [14, 37, 5, 1], [3, 21, 1, 16], [18, 21, 1, 7],
			[18, 30, 1, 7], [77, 20, 8, 1], [87, 20, 6, 1], [77, 37, 5, 1], [84, 37, 9, 1], [77, 21, 1, 7],
			[77, 30, 1, 7], [92, 21, 1, 16], [3, 42, 6, 1], [11, 42, 8, 1], [3, 56, 16, 1], [3, 43, 1, 13],
			[18, 43, 1, 5], [18, 50, 1, 6], [77, 42, 8, 1], [87, 42, 6, 1], [77, 56, 16, 1], [77, 43, 1, 5],
			[77, 50, 1, 6], [92, 43, 1, 13], [23, 3, 11, 1], [23, 15, 4, 1], [29, 15, 5, 1], [23, 4, 1, 3],
			[23, 9, 1, 6], [33, 4, 1, 11], [62, 3, 11, 1], [62, 15, 5, 1], [69, 15, 4, 1], [62, 4, 1, 11],
			[72, 4, 1, 3], [72, 9, 1, 6], [22, 44, 5, 1], [29, 44, 5, 1], [22, 55, 12, 1], [22, 45, 1, 10],
			[33, 45, 1, 5], [33, 52, 1, 3], [62, 44, 5, 1], [69, 44, 5, 1], [62, 55, 12, 1], [62, 45, 1, 5],
			[62, 52, 1, 3], [73, 45, 1, 10], [24, 21, 2, 6], [70, 21, 2, 6], [30, 21, 2, 6], [64, 21, 2, 6],
			[24, 33, 2, 6], [70, 33, 2, 6], [30, 33, 2, 6], [64, 33, 2, 6], [38, 3, 20, 1], [38, 14, 4, 1],
			[44, 14, 8, 1], [54, 14, 4, 1], [38, 4, 1, 10], [57, 4, 1, 10], [36, 19, 11, 1], [49, 19, 11, 1],
			[36, 39, 11, 1], [49, 39, 11, 1], [36, 20, 1, 9], [36, 31, 1, 8], [59, 20, 1, 9], [59, 31, 1, 8],
			[45, 27, 6, 6], [37, 45, 6, 2], [53, 45, 6, 2], [37, 51, 2, 5], [57, 51, 2, 5]
		],
		"props": [
			[6, 6, 8, 1], [82, 6, 8, 1], [6, 10, 3, 1], [87, 10, 3, 1], [11, 10, 3, 1], [82, 10, 3, 1],
			[16, 12, 1, 2], [79, 12, 1, 2], [5, 22, 2, 2], [89, 22, 2, 2], [5, 33, 2, 2], [89, 33, 2, 2],
			[14, 23, 2, 1], [80, 23, 2, 1], [15, 24, 1, 1], [80, 24, 1, 1], [8, 34, 3, 1], [85, 34, 3, 1],
			[15, 32, 1, 2], [80, 32, 1, 2], [5, 44, 2, 2], [89, 44, 2, 2], [12, 45, 1, 3], [83, 45, 1, 3],
			[6, 50, 3, 1], [87, 50, 3, 1], [6, 51, 1, 1], [89, 51, 1, 1], [14, 52, 2, 2], [80, 52, 2, 2],
			[25, 5, 1, 3], [70, 5, 1, 3], [29, 6, 3, 1], [64, 6, 3, 1], [30, 7, 1, 2], [65, 7, 1, 2],
			[26, 12, 3, 1], [67, 12, 3, 1], [24, 46, 1, 3], [71, 46, 1, 3], [28, 47, 3, 1], [65, 47, 3, 1],
			[24, 52, 3, 1], [69, 52, 3, 1], [31, 52, 1, 2], [64, 52, 1, 2], [20, 11, 1, 2], [75, 11, 1, 2],
			[21, 25, 1, 1], [74, 25, 1, 1], [20, 40, 2, 1], [74, 40, 2, 1], [28, 17, 2, 1], [66, 17, 2, 1],
			[34, 30, 1, 1], [61, 30, 1, 1], [40, 5, 4, 1], [52, 5, 4, 1], [40, 6, 1, 2], [55, 6, 1, 2],
			[45, 10, 1, 2], [50, 10, 1, 2], [39, 22, 3, 1], [54, 22, 3, 1], [39, 23, 1, 1], [56, 23, 1, 1],
			[39, 36, 3, 1], [54, 36, 3, 1], [39, 35, 1, 1], [56, 35, 1, 1], [42, 29, 1, 2], [53, 29, 1, 2],
			[41, 49, 1, 1], [54, 49, 1, 1]
		]
	}
]

var patrol := Patrol.new()
var sound: Sound
var id: int
var walls: Array[Rect2] = []
var props: Array[Rect2] = []
var rooms: Array[Rect2] = []
# Everything that currently stops movement, sight and bullets, including closed doorways.
var blockers: Array[Rect2] = []
var doorways: Array[Dictionary] = []
var near_door := -1
var echoes: Array[Dictionary] = []
var relays: Array[Vector2] = []
var doors: Array[Vector2] = []
var armed_doors: Array[Vector2] = []
var lockdown: bool:
	get: return relays.is_empty()
var lockdown_time := 0.0
var wave_in := DOOR_WARNING
var waves := 0
var kits: Array[Vector2] = []
var start: Vector2
var player: Vector2
var angle: float
var hp := 100
var ammo := MAG
var reload_time := 0.0
var fire_time := 0.0
var hurt := 0.0
var hit := 0.0
var damage_angle := 0.0
var stride := 0.0
var step_time := 0.0
var radio_cooldown := 0.0
var quiet := false
var walking := false
var use_held := false
var active := -1
var progress := 0.0
var elapsed := 0.0
var kills := 0
var exfil_left := EXFIL_DURATION
var escaped: bool:
	get: return is_zero_approx(exfil_left)
var flashes: Array[Dictionary] = []
var message := ""
var message_time := 0.0


func _init(index: int, audio: Sound) -> void:
	id = index
	sound = audio
	var layout: Dictionary = MAPS[id]
	var cols := int(SIZE.x / 40)
	var rows := int(SIZE.y / 40)
	var border := [[0, 0, cols, 1], [0, rows - 1, cols, 1], [0, 1, 1, rows - 2], [cols - 1, 1, 1, rows - 2]]
	for r in border + layout.blocks:
		walls.append(_cells(r))
	for r in layout.props:
		props.append(_cells(r))
	for r in layout.rooms:
		rooms.append(_cells(r))
	for r in layout.doorways:
		# A thin sliding leaf centred in the wall line, spanning the whole opening.
		var cell := _cells(r)
		var leaf := Rect2(cell.position.x, cell.get_center().y - 8, cell.size.x, 16)
		if cell.size.y > cell.size.x:
			leaf = Rect2(cell.get_center().x - 8, cell.position.y, 16, cell.size.y)
		doorways.append({"rect": leaf, "open": false, "slide": 0.0})
	player = _point(layout.start)
	start = player
	var spawns: Array[Vector2] = []
	for p in layout.guards:
		spawns.append(_point(p))
	for p in layout.relays:
		relays.append(_point(p))
	for p in layout.doors:
		doors.append(_point(p))
	for p in layout.kits:
		kits.append(_point(p))
	var solids := walls.duplicate()
	solids.append_array(props)
	patrol.setup(Rect2(Vector2.ZERO, SIZE), solids, spawns, doorways)
	_refresh_blockers()


func _point(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) * 40


func _cells(r: Array) -> Rect2:
	return Rect2(r[0] * 40, r[1] * 40, r[2] * 40, r[3] * 40)


func _refresh_blockers() -> void:
	blockers = walls.duplicate()
	blockers.append_array(props)
	for door in doorways:
		if not door.open:
			blockers.append(door.rect)


func step(dt: float, direction: Vector2, aim: Vector2, sneak: bool, fire: bool, use: bool) -> void:
	elapsed += dt
	angle = aim.angle()
	quiet = sneak
	walking = not direction.is_zero_approx()
	fire_time = maxf(0, fire_time - dt)
	message_time -= dt
	hurt = maxf(0, hurt - dt)
	hit = maxf(0, hit - dt)
	for i in range(flashes.size() - 1, -1, -1):
		flashes[i].life -= dt
		if flashes[i].life <= 0:
			flashes.remove_at(i)
	for i in range(echoes.size() - 1, -1, -1):
		echoes[i].life -= dt
		if echoes[i].life <= 0:
			echoes.remove_at(i)
	for door in doorways:
		door.slide = move_toward(door.slide, 1.0 if door.open else 0.0, dt / DOOR_SLIDE)
	if walking:
		var motion := direction.normalized() * (112.0 if quiet else 230.0) * dt
		_move(Vector2(motion.x, 0))
		_move(Vector2(0, motion.y))
		stride += motion.length() / 20.0
		step_time -= dt
		if step_time <= 0:
			step_time = 0.5 if quiet else 0.29
			if not quiet:
				sound.play("step")
	for kit in kits:
		if hp < 100 and kit.distance_to(player) < 41:
			hp = mini(100, hp + 40)
			kits.erase(kit)
			sound.play("pickup")
			_note("HEALTH RESTORED")
			break
	if reload_time > 0:
		reload_time = maxf(0, reload_time - dt)
		if reload_time == 0:
			ammo = MAG
	var noise := 205.0 if walking and not quiet else 0.0
	if fire and reload_time == 0 and fire_time == 0:
		_shoot()
		noise = SHOT_NOISE
	if lockdown:
		if player.distance_to(start) < EXFIL_RADIUS:
			exfil_left = maxf(0.0, exfil_left - dt)
			if escaped:
				return
		else:
			exfil_left = EXFIL_DURATION
		_advance_lockdown(dt)
	else:
		_interact(dt, use)
	_use_doors(use)
	for origin in patrol.step(dt, player, noise, lockdown):
		_incoming(origin)
	if not patrol.opened.is_empty():
		_refresh_blockers()
		for spot in patrol.opened:
			if player.distance_to(spot) < DOOR_NOISE:
				sound.play("door", (spot.x - player.x) / 500.0)
				echoes.append({"pos": spot, "radius": 64.0, "life": 0.6, "ours": false})
	radio_cooldown -= dt
	if radio_cooldown <= 0.0 and not patrol.radio_call.is_empty():
		sound.radio(patrol.radio_call)
		if patrol.radio_call == "radio_contact":
			radio_cooldown = 2.0
	for g in patrol.guards:
		if g.hp > 0 and g.step_age == 0.0 and hears_guard(g):
			sound.play("step", (g.footfall.x - player.x) / 300.0)


func hears_guard(g: Dictionary) -> bool:
	return g.step_age < 0.42 and player.distance_to(g.footfall) < 315 and not can_see(g.pos)


func _move(motion: Vector2) -> void:
	var next := player + motion
	for box in blockers:
		if box.grow(17).has_point(next):
			return
	player = next


# Tapping E beside a doorway slides it open or shut. Either way the noise carries,
# and guards within earshot come to check the door.
func _use_doors(use: bool) -> void:
	near_door = -1
	var best := DOOR_REACH
	for i in doorways.size():
		var rect: Rect2 = doorways[i].rect
		var gap := (player.clamp(rect.position, rect.end) - player).length()
		if gap < best:
			best = gap
			near_door = i
	var tapped := use and not use_held
	use_held = use
	if not tapped or active != -1 or near_door == -1:
		return
	var door := doorways[near_door]
	if door.open and doorway_blocked(door):
		return
	patrol.set_door(door, not door.open)
	_refresh_blockers()
	var center: Vector2 = door.rect.get_center()
	sound.play("door")
	echoes.append({"pos": center, "radius": DOOR_NOISE, "life": 0.9, "ours": true})
	patrol.alarm(center, DOOR_NOISE)


func doorway_blocked(door: Dictionary) -> bool:
	var space: Rect2 = door.rect.grow(Patrol.RADIUS + 1)
	return space.has_point(player) or patrol.guards.any(
			func(g: Dictionary) -> bool: return g.hp > 0 and space.has_point(g.pos))


func _interact(dt: float, use: bool) -> void:
	var nearby := -1
	for i in relays.size():
		if player.distance_to(relays[i]) < 75:
			nearby = i
	if nearby != active or not use:
		progress = 0
	active = nearby
	if active != -1 and use:
		progress += dt
		if progress >= LINK:
			relays.remove_at(active)
			progress = 0
			active = -1
			sound.play("relay")
			if lockdown:
				message_time = 0.0
				sound.set_lockdown(true)
				_arm_doors()
			else:
				_note("RELAY OFFLINE")


func inward(door: Vector2) -> Vector2:
	var margin := Vector2(80, 80)
	return door.direction_to(door.clamp(margin, SIZE - margin))


func _arm_doors() -> void:
	# Retire fallen guards between waves to keep pathfinding and drawing bounded.
	for i in range(patrol.guards.size() - 1, -1, -1):
		if patrol.guards[i].hp <= 0:
			patrol.guards.remove_at(i)
	armed_doors.clear()
	var cap: int = MAPS[id].guards.size() + 2 * doors.size()
	for i in mini(doors.size(), cap - patrol.guards.size()):
		armed_doors.append(doors[(waves + i) % doors.size()])


func _advance_lockdown(dt: float) -> void:
	lockdown_time += dt
	var previous := wave_in
	wave_in -= dt
	if previous > DOOR_WARNING and wave_in <= DOOR_WARNING:
		_arm_doors()
	if wave_in > 0.00001:
		return
	var spawned := 0
	for door in armed_doors:
		var normal := inward(door)
		var pos := door + normal * 22
		if player.distance_to(pos) < 180 or patrol.guards.any(
				func(g: Dictionary) -> bool: return g.hp > 0 and pos.distance_to(g.pos) < 50):
			continue
		patrol.spawn(pos, normal.angle(), spawned <= waves, 0.8)
		spawned += 1
	if spawned > 0:
		sound.play("breach")
	waves += 1
	wave_in += WAVE_INTERVAL


func _note(text: String) -> void:
	message = text
	message_time = 1.6


func reload() -> void:
	if ammo < MAG and reload_time == 0:
		sound.play("reload")
		reload_time = RELOAD


# Slab intersection against axis-aligned cover, shared by lights and bullets.
# Callers casting many rays from one spot can pass a pre-culled list of boxes.
func cast_ray(origin: Vector2, dir: Vector2, distance: float, boxes: Array[Rect2] = []) -> float:
	var ix := 1.0 / dir.x if absf(dir.x) > 0.00001 else 1000000.0
	var iy := 1.0 / dir.y if absf(dir.y) > 0.00001 else 1000000.0
	for wall in blockers if boxes.is_empty() else boxes:
		var a := (wall.position.x - origin.x) * ix
		var b := (wall.end.x - origin.x) * ix
		var near := minf(a, b)
		if near > distance or maxf(a, b) < 0:
			continue
		var c := (wall.position.y - origin.y) * iy
		var d := (wall.end.y - origin.y) * iy
		near = maxf(near, minf(c, d))
		if near > 0 and near <= minf(maxf(a, b), maxf(c, d)):
			distance = minf(distance, near)
	return distance


func blockers_near(p: Vector2, radius: float) -> Array[Rect2]:
	var area := Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2)
	var near: Array[Rect2] = []
	for box in blockers:
		if box.intersects(area, true):
			near.append(box)
	return near


func can_see(point: Vector2) -> bool:
	var offset := point - player
	var dist := offset.length()
	if dist > RANGE or (dist > NEAR_SIGHT and absf(angle_difference(angle, offset.angle())) > FOV):
		return false
	return cast_ray(player, offset.normalized(), dist) >= dist


func _shoot() -> void:
	ammo -= 1
	fire_time = 0.115
	sound.play("shot")
	var dir := Vector2.from_angle(angle + randf_range(-0.012, 0.012))
	var distance := cast_ray(player, dir, RANGE)
	var target := -1
	for i in patrol.guards.size():
		var g := patrol.guards[i]
		if g.hp <= 0:
			continue
		var delta: Vector2 = g.pos - player
		var along := delta.dot(dir)
		var off := delta.cross(dir)
		if along >= 0 and along <= distance and absf(off) < 21 and can_see(g.pos):
			target = i
			distance = along
	if target >= 0:
		var guard := patrol.guards[target]
		guard.hp -= 34
		hit = 0.14
		sound.play("hit")
		if guard.hp <= 0:
			kills += 1
	_trace(player, dir, distance, false)
	if ammo <= 0:
		reload()


func _incoming(origin: Vector2) -> void:
	var dir := origin.direction_to(player).rotated(randf_range(-0.085, 0.085))
	var distance := cast_ray(origin, dir, maxf(580, patrol.sight))
	var offset := player - origin
	sound.play("enemy", offset.x / 500.0)
	if absf(offset.cross(dir)) < 18 and offset.length() <= distance:
		distance = offset.length()
		hp = maxi(0, hp - 13 - id)
		damage_angle = (-offset).angle()
		hurt = 0.44
		sound.play("hurt")
	_trace(origin, dir, distance, true)


func _trace(origin: Vector2, dir: Vector2, distance: float, enemy: bool) -> void:
	flashes.append({"from": origin + dir * minf(31, distance), "to": origin + dir * distance,
			"enemy": enemy, "life": 0.105})

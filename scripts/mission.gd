extends RefCounted

const Patrol := preload("res://scripts/patrol.gd")
const Sound := preload("res://scripts/sound.gd")
const SIZE := Vector2(2560, 1600)
const RANGE := 640.0
const FOV := 0.94
const NEAR_SIGHT := 106.0
const MAG := 24
const RELOAD := 1.25
const LINK := 1.0
const EXFIL_RADIUS := 85.0
const EXFIL_DURATION := 5.0
const DOOR_WARNING := 2.0
const WAVE_INTERVAL := 15.0
const NAMES := ["BLACK DOCK", "SWITCHYARD", "CORE NINE"]
const COLORS := [Color("8cdbdf"), Color("ff9863"), Color("b8a0ff")]
const BRIEFS := [
	"Slip through the shipping lanes of a coastal freight terminal.",
	"Cross the open tracks of a heavily guarded rail depot.",
	"Breach the tight corridors of a nuclear cooling facility."
]

# Each coordinate is in 40-pixel navigation cells.
const MAPS := [
	{
		"start": [5, 34], "relays": [[8, 7], [34, 20], [56, 32]],
		"doors": [[1, 16], [23, 39]],
		"guards": [[6, 15], [21, 6], [24, 26], [42, 13], [54, 24], [48, 35]],
		"kits": [[19, 18], [54, 6], [34, 34]],
		"blocks": [
			[4, 20, 8, 3], [10, 28, 3, 8], [5, 11, 7, 2], [13, 4, 3, 10],
			[16, 20, 3, 9], [18, 32, 9, 3], [21, 10, 9, 3], [23, 16, 3, 7],
			[29, 4, 8, 3], [32, 11, 3, 5], [30, 24, 9, 3], [37, 16, 3, 6],
			[41, 5, 3, 6], [47, 10, 10, 3], [57, 15, 3, 6], [45, 17, 7, 3],
			[44, 24, 3, 10], [51, 27, 9, 2], [30, 30, 3, 3], [50, 33, 2, 3]
		]
	},
	{
		"start": [5, 20], "relays": [[19, 33], [34, 6], [58, 20]],
		"doors": [[11, 1], [21, 39], [63, 20]],
		"guards": [[9, 7], [10, 32], [24, 27], [28, 11], [39, 19], [52, 7], [54, 30], [45, 35]],
		"kits": [[19, 8], [32, 22], [56, 35]],
		"blocks": [
			[4, 11, 8, 3], [4, 26, 8, 3], [10, 17, 4, 5], [15, 3, 2, 7],
			[18, 13, 13, 3], [16, 23, 11, 3], [13, 32, 2, 5], [22, 5, 4, 4],
			[25, 18, 3, 2], [27, 30, 3, 7], [34, 10, 3, 8], [33, 25, 3, 8],
			[38, 21, 7, 2], [40, 4, 3, 7], [42, 13, 13, 3], [43, 26, 13, 3],
			[38, 32, 4, 3], [49, 18, 3, 5], [56, 4, 4, 5], [49, 33, 3, 4],
			[59, 11, 2, 4], [59, 25, 2, 5]
		]
	},
	{
		"start": [32, 35], "relays": [[6, 19], [32, 6], [58, 20]],
		"doors": [[1, 15], [25, 39], [63, 28], [39, 39]],
		"guards": [[8, 32], [15, 16], [9, 7], [24, 6], [32, 17], [43, 7], [56, 14], [48, 26], [55, 33], [24, 23]],
		"kits": [[17, 5], [32, 23], [52, 34]],
		"blocks": [
			[26, 29, 12, 2], [21, 32, 2, 7], [41, 32, 2, 7], [11, 29, 7, 4],
			[46, 29, 5, 4], [1, 24, 9, 2], [54, 24, 9, 2], [14, 21, 6, 3],
			[44, 21, 6, 3], [10, 11, 2, 9], [52, 11, 2, 9], [4, 10, 6, 2],
			[54, 10, 6, 2], [18, 9, 2, 9], [44, 9, 2, 9], [19, 9, 8, 2],
			[37, 9, 7, 2], [26, 1, 2, 5], [36, 1, 2, 5], [29, 12, 6, 2],
			[25, 16, 3, 9], [36, 16, 3, 9], [14, 13, 2, 2], [48, 13, 2, 2],
			[17, 26, 5, 2], [42, 26, 5, 2]
		]
	}
]

var patrol := Patrol.new()
var sound: Sound
var id: int
var walls: Array[Rect2] = []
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
	for r in [[0, 0, 64, 1], [0, 39, 64, 1], [0, 1, 1, 38], [63, 1, 1, 38]] + layout.blocks:
		walls.append(Rect2(r[0] * 40, r[1] * 40, r[2] * 40, r[3] * 40))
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
	patrol.setup(Rect2(Vector2.ZERO, SIZE), walls, spawns)


func _point(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) * 40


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
		noise = RANGE + 50.0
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
	for origin in patrol.step(dt, player, noise, lockdown):
		_incoming(origin)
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
	for wall in walls:
		if wall.grow(17).has_point(next):
			return
	player = next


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
func cast_ray(origin: Vector2, dir: Vector2, distance: float) -> float:
	var ix := 1.0 / dir.x if absf(dir.x) > 0.00001 else 1000000.0
	var iy := 1.0 / dir.y if absf(dir.y) > 0.00001 else 1000000.0
	for wall in walls:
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

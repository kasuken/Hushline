extends Node2D

const Mission := preload("res://scripts/mission.gd")
const Arena := preload("res://scripts/arena.gd")
const LIME := Arena.LIME
const RED := Color("ff5c56")
const BEACON := Color("ff1e33")
const SHADOW := Color("030912b5")
const GOLD := Color("ffce61")
const INK := Color("071017")
const LABEL := Arena.LABEL

var m: Mission
var halo: GradientTexture2D
var reduced_motion := false


func alarm_light() -> float:
	if not m.lockdown:
		return 0.0
	return 0.7 if reduced_motion else 0.7 + 0.3 * cos(m.lockdown_time * PI)


func shake() -> Vector2:
	if reduced_motion or not m.lockdown:
		return Vector2.ZERO
	var t := m.lockdown_time
	var strength := 9.0 * maxf(0, 1 - t / 0.5)
	if m.waves > 0 and not m.armed_doors.is_empty():
		strength += 3.0 * maxf(0, 1 - (Mission.WAVE_INTERVAL - m.wave_in) / 0.25)
	return Vector2(cos(t * 73), sin(t * 91)) * strength


func _init(mission: Mission) -> void:
	m = mission
	halo = Arena.make_halo()
	for part in Arena.Layer.values():
		for area in Arena.areas(part):
			var arena := Arena.new(m, halo, part, area)
			arena.show_behind_parent = true
			add_child(arena)


func _glow(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)


func _draw() -> void:
	var pulse := sin(m.elapsed * 4) * 0.5 + 0.5
	for kit in m.kits:
		_glow(kit, 47, Color("44ffc570"))
		draw_rect(Rect2(kit - Vector2(16, 13), Vector2(32, 26)), INK)
		draw_rect(Rect2(kit - Vector2(14, 11), Vector2(28, 22)), Color("1d836c"))
		draw_rect(Rect2(kit - Vector2(8, 2), Vector2(16, 4)), Color.WHITE)
		draw_rect(Rect2(kit - Vector2(2, 8), Vector2(4, 16)), Color.WHITE)
	# The rear halo and forward cone cover complementary sectors, so neither darkens the other.
	_light(m.player, m.angle + PI, PI - Mission.FOV, Mission.NEAR_SIGHT, Color("89d4cf30"), true)
	_light(m.player, m.angle, Mission.FOV, Mission.RANGE, Color("b9fdeb69"), true)
	if m.lockdown:
		_beacons()
	for door in m.doors:
		_security_door(door)
	for i in m.doorways.size():
		_doorway(i)
	for echo in m.echoes:
		_echo(echo)
	for g in m.patrol.guards:
		if g.hp > 0 and m.can_see(g.pos):
			_light(g.pos, g.angle, m.patrol.HALF_CONE, m.patrol.sight, Color(RED, 0.24))
	for relay in m.relays:
		_glow(relay, 98, Color(GOLD, 0.18 + pulse * 0.15))
		draw_arc(relay, 70, 0, TAU, 56, Color(GOLD, 0.25 + pulse * 0.44), 2)
		draw_rect(Rect2(relay - Vector2(21, 15), Vector2(42, 35)), INK)
		draw_rect(Rect2(relay - Vector2(18, 13), Vector2(36, 26)), Color("715124"))
		for x in [-10, 0, 10]:
			draw_rect(Rect2(relay + Vector2(x - 2, -8), Vector2(5, 15)), GOLD)
		_marker(relay - Vector2(0, 46 + pulse * 4), GOLD)
	if m.lockdown:
		_glow(m.start, 126, Color(LIME, 0.38))
		draw_arc(m.start, Mission.EXFIL_RADIUS, 0, TAU, 64, LIME, 3)
		if m.exfil_left < Mission.EXFIL_DURATION:
			var fraction := 1.0 - m.exfil_left / Mission.EXFIL_DURATION
			draw_arc(m.start, Mission.EXFIL_RADIUS, -PI / 2, TAU * fraction - PI / 2, 96, LIME, 9)
		else:
			_marker(m.start, LIME)
	for g in m.patrol.guards:
		if g.hp <= 0:
			draw_circle(g.pos, 21, Color("07090f80"))
			for a in [-0.78, 0.78]:
				var d := Vector2.from_angle(a) * 9
				draw_line(g.pos - d, g.pos + d, Color("916459"), 3)
		elif m.can_see(g.pos):
			_operator(g.pos, g.angle, false, g.heavy)
			if g.state != "patrol":
				var alert: bool = g.state == "alert"
				draw_string(LABEL, g.pos + Vector2(-12, -31), "!" if alert else "?",
						HORIZONTAL_ALIGNMENT_CENTER, 24, 28, RED if alert else GOLD)
			if g.hp < g.max_hp or g.heavy:
				var width := 46.0 if g.heavy else 32.0
				var bar := Rect2(g.pos + Vector2(-width / 2, 29), Vector2(width, 4))
				draw_rect(bar.grow(1), INK)
				bar.size.x *= g.hp / g.max_hp
				draw_rect(bar, RED)
		elif m.hears_guard(g):
			var age: float = g.step_age / 0.42
			draw_arc(g.footfall, 9 + 37 * age, 0, TAU, 36, Color(RED, 0.75 * (1 - age)), 2)
			draw_arc(g.footfall, 4 + 23 * age, 0, TAU, 28, Color(RED, 0.45 * (1 - age)), 1.5)
	if m.walking and not m.quiet:
		draw_arc(m.player, 27 + (0.29 - m.step_time) * 125, 0, TAU, 48, Color(LIME, m.step_time * 0.6), 1.5)
	var dir := Vector2.from_angle(m.angle)
	draw_line(m.player, m.player + dir * m.cast_ray(m.player, dir, 570), Color(LIME, 0.3), 1.3)
	_operator(m.player, m.angle, true)
	for flash in m.flashes:
		var col := RED if flash.enemy else GOLD
		var amount: float = flash.life / 0.105
		draw_line(flash.from, flash.to, Color(col, amount * 0.28), 6)
		draw_line(flash.from, flash.to, Color(col.lightened(0.55), amount), 2)
		_glow(flash.from, 85 * amount, Color(col, 0.94))
		draw_circle(flash.from, 8 * amount, Color.WHITE)
		for j in 6:
			var v := Vector2.from_angle(j * 2.4) * (j + 2)
			draw_line(flash.to + v * (1 - amount) * 4, flash.to + v * (5 - 4 * amount), Color(col, amount), 2)


func _beacons() -> void:
	var power := alarm_light()
	for i in range(4, m.walls.size()):
		var wall := m.walls[i]
		var vertical := wall.size.y > wall.size.x
		if minf(wall.size.x, wall.size.y) <= 40 and maxf(wall.size.x, wall.size.y) < 320:
			continue
		var lamp := wall.get_center()
		if vertical:
			lamp.x = wall.end.x - 3
		else:
			lamp.y = wall.position.y + 3
		var facing := Vector2.RIGHT if vertical else Vector2.UP
		_glow(lamp, 156, Color(BEACON, 0.38 * power))
		var spin := 0.0 if reduced_motion else sin(m.lockdown_time * PI + i) * 1.15
		var beam := facing.rotated(spin)
		draw_polygon(PackedVector2Array([lamp, lamp + beam.rotated(-0.33) * 215, lamp + beam.rotated(0.33) * 215]),
				PackedColorArray([Color(BEACON, power * 0.26), Color(BEACON, 0), Color(BEACON, 0)]))
		var span := facing.orthogonal() * 18
		draw_line(lamp - span, lamp + span, BEACON, 7)
		draw_line(lamp - span, lamp + span, RED.lightened(0.5), 3)


func _security_door(door: Vector2) -> void:
	draw_set_transform(door, m.inward(door).angle() - PI / 2)
	var armed := door in m.armed_doors
	var warning := armed and m.wave_in <= Mission.DOOR_WARNING
	var since := Mission.WAVE_INTERVAL - m.wave_in
	var open := armed and since < 1.0
	var gap := 0.0
	if open:
		gap = 40 if reduced_motion else 40 * clampf(minf(since, 1 - since) / 0.2, 0, 1)
	var lamp := Color("72929e")
	if warning or open:
		var power := 1.0 if reduced_motion else 0.7 + 0.3 * cos(m.wave_in * TAU)
		lamp = RED.lerp(Color.WHITE, power - 0.4)
		_glow(Vector2.ZERO, 165, Color(BEACON, power))
		for y in [16, 32, 48]:
			draw_polyline(PackedVector2Array([Vector2(-19, y), Vector2(0, y + 9), Vector2(19, y)]), lamp, 4)
	draw_rect(Rect2(-78, -40, 156, 42), INK)
	for side in [-1, 1]:
		var x: float = side * (21 + gap)
		draw_rect(Rect2(x - 20, -36, 40, 34), Color("394853"))
		draw_rect(Rect2(x - 16, -33, 32, 23), Color("222e37"))
		draw_line(Vector2(x - 11, -22), Vector2(x + 11, -22), lamp, 4)
		draw_rect(Rect2(side * 66 - 11, -40, 22, 42), Color("53616a"))
		draw_rect(Rect2(side * 66 - 8, -33, 16, 26), INK)
		draw_rect(Rect2(side * 66 - 5, -30, 10, 20), lamp)
	draw_set_transform(Vector2.ZERO)


# Interior sliding doors: two leaves meet in the middle and retract into the frame.
func _doorway(i: int) -> void:
	var door: Dictionary = m.doorways[i]
	var rect: Rect2 = door.rect
	var half := maxf(rect.size.x, rect.size.y) / 2
	var slide: float = (1.0 if door.open else 0.0) if reduced_motion else door.slide
	slide = slide * slide * (3 - 2 * slide)
	var lamp := LIME if door.open else Color("ff9a3c")
	draw_set_transform(rect.get_center(), PI / 2 if rect.size.y > rect.size.x else 0.0)
	draw_rect(Rect2(-half, -5, half * 2, 10), Color("05090d"))
	var leaf := (half - 2) * (1 - slide)
	for side in [-1, 1]:
		if leaf > 1:
			var panel := Rect2(-half if side == -1 else half - leaf, -8, leaf, 16)
			draw_rect(panel, INK)
			draw_rect(panel.grow(-2), Color("4f606a"))
			draw_rect(Rect2(panel.position + Vector2(2, 2), Vector2(panel.size.x - 4, 3)), Color("7d919b"))
			var edge: float = panel.end.x - 6 if side == -1 else panel.position.x + 2
			draw_rect(Rect2(edge, -5, 4, 10), lamp)
		draw_rect(Rect2(side * half - 5, -13, 10, 26), INK)
		draw_rect(Rect2(side * half - 2, -9, 4, 18), lamp)
	if m.near_door == i:
		draw_rect(Rect2(-half - 9, -17, half * 2 + 18, 34), Color(LIME, 0.85), false, 2)
	draw_set_transform(Vector2.ZERO)


# Door noise: a lime ring for the player's own racket, a red ping when a guard opens one.
func _echo(echo: Dictionary) -> void:
	var ours: bool = echo.ours
	var span := 0.9 if ours else 0.6
	var age: float = 1.0 - echo.life / span
	var radius: float = echo.radius if reduced_motion else echo.radius * (1 - pow(1 - age, 3))
	var fade: float = echo.life / span
	var col := LIME if ours else RED
	draw_arc(echo.pos, radius, 0, TAU, 96, Color(col, 0.55 * fade), 2.5)
	draw_arc(echo.pos, radius * 0.72, 0, TAU, 72, Color(col, 0.3 * fade), 1.5)


func _marker(p: Vector2, col: Color) -> void:
	draw_set_transform(p, PI / 4)
	draw_rect(Rect2(-11, -11, 22, 22), INK)
	draw_rect(Rect2(-11, -11, 22, 22), col, false, 2)
	draw_rect(Rect2(-4, -4, 8, 8), col)
	draw_set_transform(Vector2.ZERO)


func _operator(p: Vector2, angle: float, hero: bool, heavy := false) -> void:
	var accent := LIME if hero else RED
	var armor := Color("547274") if hero else Color("835059")
	draw_circle(p + Vector2(3, 5), 25, Color("03060d88"))
	draw_set_transform(p, angle)
	if heavy:
		armor = Color("bc2635")
		accent = GOLD
		draw_rect(Rect2(-19, -21, 27, 42), INK)
		draw_rect(Rect2(-17, -19, 23, 38), armor)
		for side in [-1, 1]:
			draw_rect(Rect2(-12, side * 21 - 5, 24, 10), INK)
			draw_rect(Rect2(-10, side * 21 - 3, 20, 6), RED)
	if hero:
		draw_arc(Vector2.ZERO, 27, 0.6, TAU - 0.6, 44, Color(LIME, 0.84), 1.8)
		draw_rect(Rect2(-19, -11, 11, 22), INK)
	for side in [-1, 1]:
		var foot: float = sin(m.stride) * side * 9 if hero and m.walking else side * 5.0
		draw_rect(Rect2(-9 + foot, side * 9 - 4, 17, 8), INK)
		var joint := Vector2(-2, side * 13)
		var hand := Vector2(23 if side == -1 else 13, side * 4)
		draw_line(joint, hand, INK, 12)
		draw_line(joint, hand, armor, 8)
		draw_circle(joint, 10, INK)
		draw_circle(joint, 8, armor)
		draw_rect(Rect2(joint - Vector2(3, 5), Vector2(4, 10)), accent)
	draw_rect(Rect2(4, -4, 31, 9), INK)
	draw_rect(Rect2(18, -2, 14, 3), Color("8396a0"))
	draw_rect(Rect2(32, -3, 4, 6), accent)
	draw_circle(Vector2.ZERO, 15, INK)
	draw_circle(Vector2(-1, 0), 12, armor)
	draw_circle(Vector2(-3, 0), 9, armor.lightened(0.16))
	draw_rect(Rect2(4, -11, 8, 22), INK)
	draw_rect(Rect2(7, -8, 4, 16), accent)
	draw_set_transform(Vector2.ZERO)


# Add rays on both sides of each corner so thin shadows stay attached to cover.
func _light(p: Vector2, angle: float, half: float, radius: float, color: Color, shade_outside := false) -> void:
	var boxes := m.blockers_near(p, radius)
	var rays := PackedFloat32Array()
	for i in 65:
		rays.append(lerpf(-half, half, i / 64.0))
	for box in boxes:
		for corner in [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]:
			if p.distance_squared_to(corner) > radius * radius:
				continue
			var a := angle_difference(angle, p.angle_to_point(corner))
			if absf(a) < half:
				rays.append(maxf(-half, a - 0.0001))
				rays.append(minf(half, a + 0.0001))
	rays.sort()
	var vertices := PackedVector2Array([p])
	var colors := PackedColorArray([color])
	var indices := PackedInt32Array()
	var stride := 4 if shade_outside else 1
	for a in rays:
		var d := Vector2.from_angle(angle + a)
		var dist := m.cast_ray(p, d, radius, boxes)
		var i := vertices.size()
		var edge := minf(dist, radius * 0.83) if shade_outside else dist
		vertices.append(p + d * edge)
		colors.append(Color(color, color.a * (1 - 0.86 * dist / radius)))
		if shade_outside:
			# Fade through transparent ink to avoid a bright rim where the shadow begins.
			vertices.append(p + d * (edge + 2))
			colors.append(Color(SHADOW, 0))
			vertices.append(p + d * (dist + 6))
			vertices.append(p + d * Mission.SIZE.x)
			colors.append(SHADOW)
			colors.append(SHADOW)
		if i == 1:
			continue
		indices.append_array(PackedInt32Array([0, i - stride, i]))
		for j in range(i, i + stride - 1):
			var prev := j - stride
			indices.append_array(PackedInt32Array([prev, prev + 1, j, j, prev + 1, j + 1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, vertices, colors)

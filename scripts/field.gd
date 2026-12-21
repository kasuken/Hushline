extends Node2D

const Mission := preload("res://scripts/mission.gd")
const Arena := preload("res://scripts/arena.gd")
const LIME := Arena.LIME
const RED := Color("ff5c56")
const GOLD := Color("ffce61")
const INK := Color("071017")
const LABEL := Arena.LABEL

var m: Mission
var halo: GradientTexture2D


func _init(mission: Mission) -> void:
	m = mission
	var arena := Arena.new(m)
	arena.show_behind_parent = true
	add_child(arena)
	halo = arena.halo


func _glow(p: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(halo, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)


func _draw() -> void:
	var pulse := sin(m.elapsed * 4) * 0.5 + 0.5
	_light(m.player, m.angle, PI, 106, Color("89d4cf30"))
	_light(m.player, m.angle, Mission.FOV, Mission.RANGE, Color("b9fdeb69"))
	for g in m.patrol.guards:
		if g.hp > 0 and m.can_see(g.pos):
			_light(g.pos, g.angle, m.patrol.HALF_CONE, m.patrol.SIGHT, Color(RED, 0.24))
	for kit in m.kits:
		_glow(kit, 47, Color("44ffc570"))
		draw_rect(Rect2(kit - Vector2(16, 13), Vector2(32, 26)), INK)
		draw_rect(Rect2(kit - Vector2(14, 11), Vector2(28, 22)), Color("1d836c"))
		draw_rect(Rect2(kit - Vector2(8, 2), Vector2(16, 4)), Color.WHITE)
		draw_rect(Rect2(kit - Vector2(2, 8), Vector2(4, 16)), Color.WHITE)
	for relay in m.relays:
		_glow(relay, 98, Color(GOLD, 0.18 + pulse * 0.15))
		draw_arc(relay, 70, 0, TAU, 56, Color(GOLD, 0.25 + pulse * 0.44), 2)
		draw_rect(Rect2(relay - Vector2(21, 15), Vector2(42, 35)), INK)
		draw_rect(Rect2(relay - Vector2(18, 13), Vector2(36, 26)), Color("715124"))
		for x in [-10, 0, 10]:
			draw_rect(Rect2(relay + Vector2(x - 2, -8), Vector2(5, 15)), GOLD)
		_marker(relay - Vector2(0, 46 + pulse * 4), GOLD)
	if m.relays.is_empty():
		_glow(m.start, 126, Color(LIME, 0.38))
		draw_arc(m.start, 80, 0, TAU, 64, LIME, 3)
		_marker(m.start, LIME)
	for g in m.patrol.guards:
		if g.hp <= 0:
			draw_circle(g.pos, 21, Color("07090f80"))
			for a in [-0.78, 0.78]:
				var d := Vector2.from_angle(a) * 9
				draw_line(g.pos - d, g.pos + d, Color("916459"), 3)
		elif m.can_see(g.pos):
			_operator(g.pos, g.angle, false)
			if g.state != "patrol":
				var alert: bool = g.state == "alert"
				draw_string(LABEL, g.pos + Vector2(-12, -31), "!" if alert else "?",
						HORIZONTAL_ALIGNMENT_CENTER, 24, 28, RED if alert else GOLD)
			if g.hp < 65:
				draw_rect(Rect2(g.pos + Vector2(-16, 28), Vector2(32, 4)), INK)
				draw_rect(Rect2(g.pos + Vector2(-16, 28), Vector2(32 * g.hp / 65.0, 4)), RED)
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


func _marker(p: Vector2, col: Color) -> void:
	draw_set_transform(p, PI / 4)
	draw_rect(Rect2(-11, -11, 22, 22), INK)
	draw_rect(Rect2(-11, -11, 22, 22), col, false, 2)
	draw_rect(Rect2(-4, -4, 8, 8), col)
	draw_set_transform(Vector2.ZERO)


func _operator(p: Vector2, angle: float, hero: bool) -> void:
	var accent := LIME if hero else RED
	var armor := Color("547274") if hero else Color("835059")
	draw_circle(p + Vector2(3, 5), 25, Color("03060d88"))
	draw_set_transform(p, angle)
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
func _light(p: Vector2, angle: float, half: float, radius: float, color: Color) -> void:
	var rays := PackedFloat32Array()
	for i in 65:
		rays.append(lerpf(-half, half, i / 64.0))
	for box in m.walls:
		for corner in [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]:
			if p.distance_squared_to(corner) > radius * radius:
				continue
			var a := angle_difference(angle, p.angle_to_point(corner))
			if absf(a) < half:
				rays.append(a - 0.0001)
				rays.append(a + 0.0001)
	rays.sort()
	var vertices := PackedVector2Array([p])
	var colors := PackedColorArray([color])
	var indices := PackedInt32Array()
	for a in rays:
		var d := Vector2.from_angle(angle + a)
		var dist := m.cast_ray(p, d, radius)
		var i := vertices.size()
		vertices.append(p + d * dist)
		colors.append(Color(color, color.a * (1 - 0.86 * dist / radius)))
		if i > 1:
			indices.append_array(PackedInt32Array([0, i - 1, i]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, vertices, colors)

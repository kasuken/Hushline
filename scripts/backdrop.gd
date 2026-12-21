extends Node2D

const Mission := preload("res://scripts/mission.gd")
const GHOST := preload("res://art/ghost.svg")
const DARK := Color("090f15")

var index := 0
var rng := RandomNumberGenerator.new()


static func card(i: int) -> Rect2:
	return Rect2(76 + i * 436, 605, 416, 150)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1440, 810), DARK)
	draw_set_transform(Vector2(0, 44))
	_sky(index)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(GHOST, Rect2(697, 68, 689, 574), false)
	for x in 220:
		var alpha := 1.0 - smoothstep(96, 218, x)
		draw_rect(Rect2(x * 4, 0, 4, 585), Color(DARK, alpha * 0.98))
	for y in 105:
		draw_rect(Rect2(0, 465 + y, 1440, 1), Color(DARK, smoothstep(0, 103, y)))
	draw_rect(Rect2(0, 570, 1440, 240), DARK)
	for i in 3:
		var rect := card(i)
		draw_set_transform(rect.position, 0, rect.size / Vector2(1440, 540))
		_sky(i, true)
		draw_set_transform(Vector2.ZERO)
		for y in 75:
			draw_rect(Rect2(rect.position.x, rect.position.y + y * 2, rect.size.x, 2),
					Color(DARK, 0.06 + 0.93 * smoothstep(12, 74, y)))


func _sky(id: int, preview := false) -> void:
	rng.seed = 954 + id
	var tint: Color = Mission.COLORS[id]
	var night := DARK.lerp(tint, 0.12)
	for i in 135:
		var c := night.lerp(tint, 0.78 * smoothstep(0, 100, i))
		draw_rect(Rect2(0, i * 4, 1440, 4), c)
	var sun := Vector2(989, 208)
	for r in range(17 if preview else 0, 32):
		draw_circle(sun, 290 - r * 5, Color(tint, 0.013))
	draw_circle(sun, 133, tint.lightened(0.45))
	for i in 96:
		var x := rng.randf_range(0, 1310)
		var y := rng.randf_range(48, 365)
		draw_rect(Rect2(x, y, minf(1440 - x, rng.randf_range(15, 336)), rng.randf_range(1, 10)), Color(night, 0.12))
	for layer in 3:
		var shade := night.lerp(tint, 0.37 - layer * 0.17)
		var x := 0
		while x < 1440:
			var w := mini(1440 - x, rng.randi_range(25, 91))
			var y := rng.randi_range(220, 350) + layer * 61
			draw_rect(Rect2(x, y, w, 540 - y), shade)
			if w > 25:
				draw_rect(Rect2(x + 4, y - 9, w / 2.0, 10), shade)
				draw_rect(Rect2(x + 12, y - 37, 2, 34), shade)
				for j in 12:
					var window := Vector2(x + rng.randi_range(2, w - 8), y + 8 * rng.randi_range(1, 8))
					draw_rect(Rect2(window, Vector2(5, 3)), Color(tint, 0.55))
			x += w
	if id == 0:
		_crane(Vector2(592, 375), 0.79)
		_crane(Vector2(1284, 431), 1.17)
		_crane(Vector2(361, 438), 1.13)
	elif id == 1:
		for x in [204, 488, 752, 1032, 1314]:
			draw_rect(Rect2(x, 157, 13, 335), DARK)
			draw_line(Vector2(x - 75, 183), Vector2(x + 75, 183), DARK, 9)
			draw_line(Vector2(x, 244), Vector2(x + 65, 183), DARK, 5)
			if x < 1314:
				for y in [166, 216]:
					for j in 18:
						var a := j / 18.0
						var b := (j + 1) / 18.0
						draw_line(Vector2(x + a * 280, y + sin(a * PI) * 29),
								Vector2(x + b * 280, y + sin(b * PI) * 29), DARK, 3)
		for x in [60, 405, 750, 1095]:
			draw_rect(Rect2(x, 332, 336, 120), DARK)
			for k in 8:
				draw_rect(Rect2(x + 14 + k * 40, 351, 27, 28), tint.darkened(0.48))
	else:
		for x in [385, 680, 1277]:
			var y := 98 if x == 680 else 157
			for j in 90:
				var w := 55 + pow((j - 29) / 60.0, 2) * 56
				draw_rect(Rect2(x - w, y + j * 3, w * 2, 4), DARK)
				draw_rect(Rect2(x - w, y + j * 3, w * 0.42, 4), night)
			draw_rect(Rect2(x - 74, y - 10, 148, 12), DARK)
			draw_circle(Vector2(x - 61, y - 12), 4, Color("ff6352"))
	for i in 42:
		var p := Vector2(rng.randi_range(0, 1360), rng.randi_range(411, 504))
		draw_rect(Rect2(p, Vector2(80, 540 - p.y)), DARK)
		if i % 3 == 0:
			draw_rect(Rect2(p + Vector2(8, 6), Vector2(21, 4)), tint)


func _crane(p: Vector2, s: float) -> void:
	for pair in [[-41, 0, -18, -189], [41, 0, 18, -189], [-18, -200, 0, -269],
			[18, -200, 0, -269], [-220, -192, 84, -192], [-220, -208, 84, -208],
			[-34, -53, 25, -133], [34, -53, -25, -133], [-21, -152, 21, -152]]:
		draw_line(p + Vector2(pair[0], pair[1]) * s, p + Vector2(pair[2], pair[3]) * s, DARK, 7 * s)
	for x in [-219, -104, 84]:
		draw_line(p + Vector2(0, -268) * s, p + Vector2(x, -209) * s, DARK, 2 * s)
	for j in 25:
		var q := Vector2(-219 + j * 12, -193 if j % 2 == 0 else -207)
		draw_line(p + q * s, p + Vector2(q.x + 12, -400 - q.y) * s, DARK, 3 * s)
	draw_rect(Rect2(p + Vector2(-39, -193) * s, Vector2(71, 32) * s), DARK)
	draw_rect(Rect2(p + Vector2(58, -208) * s, Vector2(28, 42) * s), DARK)
	for dx in [-166, -158]:
		draw_line(p + Vector2(dx, -190) * s, p + Vector2(dx, -91) * s, DARK, 2 * s)
	draw_rect(Rect2(p + Vector2(-193, -91) * s, Vector2(60, 26) * s), DARK)
	draw_circle(p - Vector2(0, 271 * s), 3.5 * s, Color("ff5c4d"))
